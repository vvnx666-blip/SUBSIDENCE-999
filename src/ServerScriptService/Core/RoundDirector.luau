local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Rules = require(ReplicatedStorage.Shared.Rules)
local RoundConfig = require(ReplicatedStorage.Configs.RoundConfig)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local GameState = require(script.Parent.GameStateService)
local Security = require(script.Parent.Security)
local WorldService = require(script.Parent.Parent.Systems.WorldService)
local ElevatorSystem = require(script.Parent.Parent.Systems.ElevatorSystem)
local FloorGenSystem = require(script.Parent.Parent.Systems.FloorGenSystem)
local LootSystem = require(script.Parent.Parent.Systems.LootSystem)
local RaidSystem = require(script.Parent.Parent.Systems.RaidSystem)
local ThreatSystem = require(script.Parent.Parent.Systems.ThreatSystem)
local PlayerService = require(script.Parent.Parent.Systems.PlayerService)
local KarmaSystem = require(script.Parent.Parent.Systems.KarmaSystem)
local MatchService = require(script.Parent.Parent.Systems.MatchService)
local ProfileService = require(script.Parent.ProfileService)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)

local RoundDirector = {}

local busy = false
local continueVotes: { [number]: boolean } = {}

local function notify(text: string)
	GameState.set("Message", text)
	Net.event("Notify"):FireAllClients(text)
end

local function crew(): { Player }
	local members = MatchService.members()
	if #members > 0 then
		return members
	end
	return Players:GetPlayers()
end

local function anyoneAlive(): boolean
	for _, player in ipairs(crew()) do
		if player:GetAttribute("Eliminated") ~= true then
			local humanoid = Security.humanoid(player)
			if humanoid and (humanoid.Health > 0 or player:GetAttribute("Downed") == true) then
				return true
			end
		end
	end
	return false
end

local function teleportToLobby()
	for _, player in ipairs(Players:GetPlayers()) do
		local root = Security.root(player)
		if root then
			root.CFrame = CFrame.new(0, 4, -34)
		end
	end
end

local function finish(outcome: string, message: string)
	RaidSystem.stopDebris()
	ThreatSystem.clear()
	LootSystem.clear()
	ElevatorSystem.closeDoors(false)
	GameState.set("Outcome", outcome)
	local floor = tonumber(GameState.getAttr("Floor")) or 0
	local cable = tonumber(GameState.getAttr("Cable")) or 0
	local loot = ElevatorSystem.lootValue()
	local survivors = 0
	for _, player in ipairs(crew()) do
		if player:GetAttribute("Eliminated") ~= true then
			survivors += 1
		end
	end
	local score = 0
	if outcome == "Extracted" or outcome == "Victory" then
		score = Rules.scoreForExtract(loot, floor, cable, survivors)
	end
	GameState.set("Score", score)
	GameState.set("LootValue", loot)
	local payout = EconomyConfig.payout(outcome, score)
	local savedAny = false
	local failedAny = false
	for _, player in ipairs(crew()) do
		if ProfileService.award(player, payout) then
			savedAny = true
		else
			failedAny = true
		end
	end
	local note = message
	if failedAny and not savedAny then
		note ..= " 积分没有写入存档。"
	elseif failedAny then
		note ..= " 有人的积分没有写入存档。"
	elseif savedAny then
		note ..= string.format(" 每人获得 %d 积分。", payout)
	end
	GameState.setPhase("Results", note)
	busy = false
end

local function runFloor()
	local floor = (tonumber(GameState.getAttr("Floor")) or 0) + 1
	GameState.set("Floor", floor)
	GameState.setPhase("Descent", "电梯下潜中。抓紧扶手。")
	ElevatorSystem.closeDoors(false)
	ElevatorSystem.spendDescentPower()
	task.wait(Constants.DescentSeconds)

	if (tonumber(GameState.getAttr("Cable")) or 0) <= 0 then
		finish("Failed", "缆绳断裂。本次下潜失败。")
		return
	end

	FloorGenSystem.build(floor)
	LootSystem.spawnFromFloor()
	LootSystem.bindGlass()
	ThreatSystem.spawnDormant()
	local exits = (tonumber(GameState.getAttr("ExitsLeft")) or 1) - 1
	GameState.set("ExitsLeft", math.max(0, exits))
	ElevatorSystem.openDoors(false)
	RaidSystem.begin()

	while true do
		local result = RaidSystem.tick()
		if result == "Timeout" then
			-- Anyone still outside is lost.
			for _, player in ipairs(crew()) do
				local root = Security.root(player)
				if root and not ElevatorSystem.isInside(root.Position) then
					player:SetAttribute("Eliminated", true)
					PlayerService.down(player)
					KarmaSystem.add(player, "Humanity", -10)
				end
			end
			if ElevatorSystem.allLivingInside(crew()) and anyoneAlive() then
				break
			end
			finish("Failed", "倒计时归零，舱门切断。有人没能回来。")
			FloorGenSystem.clear()
			return
		end

		if not anyoneAlive() then
			finish("Failed", "全队失联。大楼继续沉降。")
			FloorGenSystem.clear()
			return
		end

		-- Extract when every living player is inside and someone pulls, handled by lever.
		if GameState.getAttr("ExtractRequested") == true then
			GameState.set("ExtractRequested", false)
			local livingCrew = {}
			for _, player in ipairs(crew()) do
				if player:GetAttribute("Eliminated") ~= true then
					table.insert(livingCrew, player)
				end
			end
			if ElevatorSystem.allLivingInside(livingCrew) then
				break
			else
				notify("还有人在楼层里。全员回到电梯才能拉闸。")
			end
		end
		task.wait(0.2)
	end

	ElevatorSystem.closeDoors(false)
	ThreatSystem.clear()
	RaidSystem.stopDebris()
	FloorGenSystem.clear()
	WorldService.setSealVisible(true)
	LootSystem.clear()

	local nextFloor = (tonumber(GameState.getAttr("Floor")) or 0)
	local exitsLeft = tonumber(GameState.getAttr("ExitsLeft")) or 0
	if nextFloor >= RoundConfig.MaxFloor or exitsLeft <= 0 then
		finish("Victory", "本航段撤离完成。物资已结算。")
		return
	end

	-- Interfloor
	GameState.setPhase("Interfloor", "层间整备。选择继续下潜，或结束本次航段。")
	table.clear(continueVotes)
	local classPatch = 0
	for _, player in ipairs(crew()) do
		local info = ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler"))
		classPatch = math.max(classPatch, info.cablePatch or 0)
	end
	if classPatch > 0 then
		ElevatorSystem.patchCable(classPatch)
	end
	local deadline = os.clock() + Constants.InterfloorSeconds
	while os.clock() < deadline do
		GameState.set("Timer", math.max(0, math.ceil(deadline - os.clock())))
		local votes = 0
		local needed = 0
		for _, player in ipairs(crew()) do
			if player:GetAttribute("Eliminated") ~= true then
				needed += 1
				if continueVotes[player.UserId] then
					votes += 1
				end
			end
		end
		GameState.set("ContinueVotes", votes)
		if needed > 0 and votes >= needed then
			break
		end
		if GameState.getAttr("EndRunRequested") == true then
			GameState.set("EndRunRequested", false)
			finish("Extracted", "你们结束了这次下潜。")
			return
		end
		task.wait(0.2)
	end
	runFloor()
end

function RoundDirector.startMatch(players: { Player })
	if busy or GameState.phase() ~= "Lobby" then
		return
	end
	if #players < 1 then
		return
	end
	busy = true
	MatchService.beginMatch(players)
	GameState.set("Floor", 0)
	GameState.set("ExitsLeft", RoundConfig.exitsForMode())
	GameState.set("Power", Constants.StartPower)
	GameState.set("Cable", Constants.StartCable)
	GameState.set("Score", 0)
	GameState.set("Outcome", "None")
	ElevatorSystem.clearCargo()
	task.spawn(runFloor)
end

function RoundDirector.onReady(player: Player)
	if GameState.phase() ~= "Lobby" then
		return
	end
	notify("走进大厅光圈创建或加入房间，由房主开始下潜。")
end

function RoundDirector.onInteract(player: Player)
	if not Security.rateLimit(player, "interact", 0.25) then
		return
	end
	local phase = GameState.phase()
	local root = Security.root(player)
	if not root then
		return
	end

	if phase == "Lobby" then
		-- Class pads
		local lobby = WorldService.folder() and WorldService.folder():FindFirstChild("Lobby")
		if lobby then
			for _, pad in ipairs(lobby:GetChildren()) do
				if pad:IsA("BasePart") and pad:GetAttribute("ClassId") and Security.near(player, pad.Position, 6) then
					local id = tostring(pad:GetAttribute("ClassId"))
					if not ProfileService.owns(player, id) then
						notify(ClassConfig.get(id).nameZh .. " 需要 " .. tostring(EconomyConfig.priceOf(id)) .. " 积分。打开职业商店购买。")
						return
					end
					player:SetAttribute("ClassId", id)
					notify(player.DisplayName .. " 选择了 " .. ClassConfig.get(id).nameZh)
					return
				end
			end
		end
		RoundDirector.onReady(player)
		return
	end

	if player:GetAttribute("Downed") == true then
		return
	end

	-- Revive
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other:GetAttribute("Downed") == true then
			local otherRoot = Security.root(other)
			if otherRoot and Security.near(player, otherRoot.Position, Constants.ReviveRange) then
				local info = ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler"))
				task.delay(Constants.ReviveSeconds * (info.reviveFactor or 1), function()
					if Security.near(player, otherRoot.Position, Constants.ReviveRange + 2) then
						if PlayerService.revive(player, other) then
							KarmaSystem.add(player, "Humanity", 8)
						end
					end
				end)
				notify("正在拉起队友…")
				return
			end
		end
	end

	if LootSystem.tryStow(player) then
		return
	end

	local lever = ElevatorSystem.lever()
	if lever and Security.near(player, lever.Position, 8) then
		if phase == "RaidOpen" or phase == "CollapseWarning" then
			GameState.set("ExtractRequested", true)
			return
		end
	end

	if phase == "RaidOpen" or phase == "CollapseWarning" then
		if RaidSystem.breakColumn(player) then
			return
		end
		local loot = LootSystem.nearest(player, Constants.PickupRange)
		if loot then
			LootSystem.pickup(player, loot)
		end
	end
end

function RoundDirector.onContinue(player: Player, keepGoing: boolean)
	if GameState.phase() ~= "Interfloor" or not MatchService.isMember(player) then
		return
	end
	if keepGoing then
		continueVotes[player.UserId] = true
	else
		GameState.set("EndRunRequested", true)
	end
end

function RoundDirector.onReturnLobby()
	if GameState.phase() ~= "Results" then
		return
	end
	FloorGenSystem.clear()
	ThreatSystem.clear()
	LootSystem.clear()
	ElevatorSystem.clearCargo()
	ElevatorSystem.openDoors(true)
	WorldService.setSealVisible(true)
	for _, player in ipairs(Players:GetPlayers()) do
		player:LoadCharacter()
	end
	PlayerService.resetRoundFlags()
	GameState.init()
	MatchService.finishMatch()
	task.defer(teleportToLobby)
	busy = false
end

function RoundDirector.bind()
	Net.event("ReadyToggle").OnServerEvent:Connect(function(player)
		RoundDirector.onReady(player)
	end)
	Net.event("SelectClass").OnServerEvent:Connect(function(player, classId)
		if typeof(classId) == "string" and ClassConfig.Classes[classId] and GameState.phase() == "Lobby" then
			if ProfileService.owns(player, classId) then
				player:SetAttribute("ClassId", classId)
			else
				notify("还没有这个职业。")
			end
		end
	end)
	Net.event("BuyClass").OnServerEvent:Connect(function(player, classId)
		if typeof(classId) ~= "string" or not Security.rateLimit(player, "buy", 0.6) then
			return
		end
		if GameState.phase() ~= "Lobby" then
			return
		end
		local ok, message = ProfileService.purchase(player, classId)
		notify(message)
		if ok then
			player:SetAttribute("ClassId", classId)
		end
	end)
	MatchService.bind(function(players)
		RoundDirector.startMatch(players)
	end)
	Net.event("Interact").OnServerEvent:Connect(function(player)
		RoundDirector.onInteract(player)
	end)
	Net.event("Drop").OnServerEvent:Connect(function(player)
		if Security.rateLimit(player, "drop", 0.3) then
			LootSystem.drop(player)
		end
	end)
	Net.event("SetSprint").OnServerEvent:Connect(function(player, on)
		if typeof(on) == "boolean" then
			PlayerService.setSprint(player, on)
		end
	end)
	Net.event("SetFlashlight").OnServerEvent:Connect(function(player, on)
		if typeof(on) == "boolean" then
			PlayerService.setFlashlight(player, on)
		end
	end)
	Net.event("ChooseContinue").OnServerEvent:Connect(function(player, keepGoing)
		if typeof(keepGoing) == "boolean" then
			RoundDirector.onContinue(player, keepGoing)
		end
	end)
	Net.event("ReturnLobby").OnServerEvent:Connect(function(player)
		if Security.rateLimit(player, "lobby", 1) then
			RoundDirector.onReturnLobby()
		end
	end)
end

return RoundDirector
