-- Lobby light circles. One room per circle. One live raid per server, because there is one elevator.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local GameState = require(script.Parent.Parent.Core.GameStateService)
local Security = require(script.Parent.Parent.Core.Security)
local WorldKit = require(script.Parent.WorldKit)

local MatchService = {}

type Room = {
	id: number,
	host: number,
	capacity: number,
	members: { number },
	state: string,
	countdown: number,
	token: number,
}

local CIRCLES = {
	{ id = 1, x = -16, z = -24 },
	{ id = 2, x = -6, z = -24 },
	{ id = 3, x = 6, z = -24 },
	{ id = 4, x = 16, z = -24 },
}

local rooms: { [number]: Room } = {}
local pads: { [number]: BasePart } = {}
local matchMembers: { [number]: boolean } = {}
local matchActive = false
local barrier: BasePart? = nil
local startHandler: (({ Player }) -> ())? = nil
local rejoinBlocked: { [number]: boolean } = {}

local function playerById(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function roomOf(player: Player): Room?
	local id = player:GetAttribute("RoomId")
	if typeof(id) == "number" then
		return rooms[id]
	end
	return nil
end

local function publishRoom(room: Room?)
	if not room then
		return
	end
	local names = {}
	for _, userId in ipairs(room.members) do
		local player = playerById(userId)
		if player then
			table.insert(names, player.DisplayName)
			player:SetAttribute("RoomId", room.id)
			player:SetAttribute("RoomHost", room.host == userId)
			player:SetAttribute("RoomCapacity", room.capacity)
			player:SetAttribute("RoomCount", #room.members)
			player:SetAttribute("RoomState", room.state)
			player:SetAttribute("RoomCountdown", room.countdown)
			player:SetAttribute("RoomNames", table.concat(names, ", "))
		end
	end
	-- Second pass so every member sees the full name list.
	local joined = table.concat(names, ", ")
	for _, userId in ipairs(room.members) do
		local player = playerById(userId)
		if player then
			player:SetAttribute("RoomNames", joined)
			player:SetAttribute("RoomCount", #room.members)
		end
	end
	local pad = pads[room.id]
	if pad then
		local gui = pad:FindFirstChild("Label")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if label then
			if room.state == "Countdown" and room.countdown > 0 then
				label.Text = string.format("Room %d\n%d", room.id, room.countdown)
			else
				label.Text = string.format("Room %d\n%d/%d", room.id, #room.members, room.capacity)
			end
			label.AutoLocalize = true
		end
	end
end

local function clearPlayerRoom(player: Player)
	player:SetAttribute("RoomId", 0)
	player:SetAttribute("RoomHost", false)
	player:SetAttribute("RoomCapacity", 0)
	player:SetAttribute("RoomCount", 0)
	player:SetAttribute("RoomState", "")
	player:SetAttribute("RoomCountdown", 0)
	player:SetAttribute("RoomNames", "")
end

local function setPadIdle(id: number)
	local pad = pads[id]
	if not pad then
		return
	end
	local gui = pad:FindFirstChild("Label")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = "Enter a room gate"
		label.AutoLocalize = true
	end
end

local function disband(room: Room)
	room.token += 1
	room.countdown = 0
	for _, userId in ipairs(room.members) do
		local player = playerById(userId)
		if player then
			clearPlayerRoom(player)
		end
	end
	rooms[room.id] = nil
	setPadIdle(room.id)
end

local function removeMember(room: Room, userId: number)
	local nextMembers = {}
	for _, id in ipairs(room.members) do
		if id ~= userId then
			table.insert(nextMembers, id)
		end
	end
	room.members = nextMembers
	local player = playerById(userId)
	if player then
		clearPlayerRoom(player)
	end
	if #room.members == 0 then
		disband(room)
		return
	end
	if room.host == userId then
		room.host = room.members[1]
	end
	publishRoom(room)
end

local function setCharacterGroup(player: Player, group: string)
	local character = player.Character
	if not character then
		return
	end
	for _, inst in ipairs(character:GetDescendants()) do
		if inst:IsA("BasePart") then
			inst.CollisionGroup = group
		end
	end
end

function MatchService.isActive(): boolean
	return matchActive
end

function MatchService.isMember(player: Player): boolean
	return matchMembers[player.UserId] == true
end

function MatchService.members(): { Player }
	local list = {}
	for userId in pairs(matchMembers) do
		local player = playerById(userId)
		if player then
			table.insert(list, player)
		end
	end
	return list
end

function MatchService.syncPlayer(player: Player)
	for _, room in pairs(rooms) do
		for _, userId in ipairs(room.members) do
			if userId == player.UserId then
				publishRoom(room)
				return
			end
		end
	end
end

function MatchService.applyCharacter(player: Player)
	if matchActive and matchMembers[player.UserId] then
		setCharacterGroup(player, "MatchCrew")
	elseif matchActive then
		setCharacterGroup(player, "LobbyWait")
	else
		setCharacterGroup(player, "Default")
	end
end

function MatchService.guard()
	if not matchActive then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if not matchMembers[player.UserId] then
			local root = Security.root(player)
			if root and root.Position.Z > -15.5 then
				root.CFrame = CFrame.new(0, 4, -34)
			end
		end
	end
end

local function setBarrier(on: boolean)
	if barrier then
		barrier.CanCollide = on
		barrier.Transparency = if on then 0.55 else 1
	end
	for _, player in ipairs(Players:GetPlayers()) do
		MatchService.applyCharacter(player)
	end
end

function MatchService.finishMatch()
	matchActive = false
	table.clear(matchMembers)
	setBarrier(false)
	for _, room in pairs(rooms) do
		if room.state == "Live" then
			disband(room)
		end
	end
end

function MatchService.beginMatch(players: { Player })
	matchActive = true
	table.clear(matchMembers)
	for _, player in ipairs(players) do
		matchMembers[player.UserId] = true
		local root = Security.root(player)
		if root then
			root.CFrame = CFrame.new((math.random() - 0.5) * 4, 3.2, -8)
		end
		player:SetAttribute("RoomState", "Live")
	end
	setBarrier(true)
end

local function onAnyGate(position: Vector3): boolean
	for _, circle in ipairs(CIRCLES) do
		if math.abs(position.X - circle.x) <= 2.4 and math.abs(position.Z - circle.z) <= 1.8 then
			return true
		end
	end
	return false
end

local function tryJoin(player: Player, circleId: number)
	if matchActive then
		return
	end
	if GameState.phase() ~= "Lobby" then
		return
	end
	if rejoinBlocked[player.UserId] then
		return
	end
	local current = roomOf(player)
	if current then
		return
	end
	local room = rooms[circleId]
	if not room then
		room = {
			id = circleId,
			host = player.UserId,
			capacity = 2,
			members = { player.UserId },
			state = "Open",
			countdown = 0,
			token = 0,
		}
		rooms[circleId] = room
		publishRoom(room)
		Net.event("Notify"):FireClient(player, "Room created. Set the player count. Other players join through the same gate. Walking out does not leave. Use Leave.")
		return
	end
	if room.state ~= "Open" then
		return
	end
	if #room.members >= room.capacity then
		Net.event("Notify"):FireClient(player, "This room is full.")
		return
	end
	table.insert(room.members, player.UserId)
	publishRoom(room)
	Net.event("Notify"):FireClient(player, "Joined room " .. tostring(circleId))
end

function MatchService.leave(player: Player)
	local room = roomOf(player)
	if not room or (room.state ~= "Open" and room.state ~= "Countdown") then
		return
	end
	if room.state == "Countdown" and #room.members <= 1 then
		room.state = "Open"
		room.countdown = 0
		room.token += 1
	end
	removeMember(room, player.UserId)
	rejoinBlocked[player.UserId] = true
	Net.event("Notify"):FireClient(player, "You left the room. Step off the circle before entering again.")
end

function MatchService.setCapacity(player: Player, capacity: number)
	local room = roomOf(player)
	if not room or room.state ~= "Open" or room.host ~= player.UserId then
		return
	end
	if capacity < 1 or capacity > 4 then
		return
	end
	if capacity < #room.members then
		Net.event("Notify"):FireClient(player, "Player count cannot be lower than the players already in the room.")
		return
	end
	room.capacity = capacity
	publishRoom(room)
end

function MatchService.requestStart(player: Player)
	local room = roomOf(player)
	if not room or room.state ~= "Open" or room.host ~= player.UserId then
		return
	end
	if matchActive or GameState.phase() ~= "Lobby" then
		Net.event("Notify"):FireClient(player, "The elevator is already running another descent.")
		return
	end
	if #room.members < 1 then
		return
	end
	room.state = "Countdown"
	room.countdown = 30
	room.token += 1
	local token = room.token
	publishRoom(room)
	for _, userId in ipairs(room.members) do
		local member = playerById(userId)
		if member then
			Net.event("Notify"):FireClient(member, "The room is ready. Descent starts in 30 seconds.")
		end
	end
	task.spawn(function()
		for remaining = 30, 1, -1 do
			if rooms[room.id] ~= room or room.state ~= "Countdown" or room.token ~= token then
				return
			end
			room.countdown = remaining
			publishRoom(room)
			task.wait(1)
		end
		if rooms[room.id] ~= room or room.state ~= "Countdown" or room.token ~= token then
			return
		end
		if matchActive or GameState.phase() ~= "Lobby" then
			room.state = "Open"
			room.countdown = 0
			publishRoom(room)
			return
		end
		room.state = "Live"
		room.countdown = 0
		publishRoom(room)
		local crew = {}
		for _, userId in ipairs(room.members) do
			local member = playerById(userId)
			if member then
				table.insert(crew, member)
			end
		end
		if #crew > 0 and startHandler then
			startHandler(crew)
		end
		if not matchActive and rooms[room.id] == room then
			room.state = "Open"
			room.countdown = 0
			publishRoom(room)
		end
	end)
end

function MatchService.build(parent: Instance)
	pcall(function()
		PhysicsService:RegisterCollisionGroup("MatchCrew")
		PhysicsService:RegisterCollisionGroup("LobbyWait")
		PhysicsService:RegisterCollisionGroup("MatchBarrier")
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable("MatchCrew", "MatchBarrier", false)
		PhysicsService:CollisionGroupSetCollidable("LobbyWait", "MatchBarrier", true)
		PhysicsService:CollisionGroupSetCollidable("Default", "MatchBarrier", true)
	end)

	barrier = WorldKit.part(parent, "MatchBarrier", Vector3.new(16, 12, 0.6), CFrame.new(0, 6, -15.2), Color3.fromRGB(40, 28, 22), Enum.Material.Glass, {
		Transparency = 1,
		CanCollide = false,
	})
	barrier.CollisionGroup = "MatchBarrier"

	for _, circle in ipairs(CIRCLES) do
		local pale = Color3.fromRGB(246, 236, 214)
		local origin = CFrame.new(circle.x, 0, circle.z)
		WorldKit.part(parent, "GatePostL" .. circle.id, Vector3.new(0.38, 5.4, 0.38), origin * CFrame.new(-2.15, 2.7, 0), Color3.fromRGB(92, 84, 72), Enum.Material.Metal)
		WorldKit.part(parent, "GatePostR" .. circle.id, Vector3.new(0.38, 5.4, 0.38), origin * CFrame.new(2.15, 2.7, 0), Color3.fromRGB(92, 84, 72), Enum.Material.Metal)
		WorldKit.part(parent, "GateLintel" .. circle.id, Vector3.new(4.7, 0.34, 0.42), origin * CFrame.new(0, 5.35, 0), Color3.fromRGB(108, 98, 82), Enum.Material.Metal)
		local pad = WorldKit.part(parent, "MatchGate" .. circle.id, Vector3.new(4.2, 0.16, 2.6), origin * CFrame.new(0, 0.12, 0), pale, Enum.Material.SmoothPlastic, {
			CanCollide = false,
			Transparency = 0.28,
		})
		pad:SetAttribute("MatchCircle", circle.id)
		local labelGui = WorldKit.billboard(pad, "Room gate", Color3.fromRGB(244, 234, 210), Vector2.new(3.4, 0.8))
		labelGui.StudsOffset = Vector3.new(0, 5.6, 0)
		labelGui.MaxDistance = 14
		labelGui:SetAttribute("UsePrompt", true)
		labelGui.AlwaysOnTop = false
		local light = WorldKit.pointLight(pad, pale, 0.18, 6)
		light.Shadows = false
		pads[circle.id] = pad
	end
end

function MatchService.bind(onStart: ({ Player }) -> ())
	startHandler = onStart
	Net.event("RoomLeave").OnServerEvent:Connect(function(player)
		if Security.rateLimit(player, "room", 0.3) then
			MatchService.leave(player)
		end
	end)
	Net.event("RoomCapacity").OnServerEvent:Connect(function(player, capacity)
		if typeof(capacity) == "number" and Security.rateLimit(player, "roomcap", 0.2) then
			MatchService.setCapacity(player, math.floor(capacity))
		end
	end)
	Net.event("RoomStart").OnServerEvent:Connect(function(player)
		if Security.rateLimit(player, "roomstart", 0.6) then
			MatchService.requestStart(player)
		end
	end)

	RunService.Heartbeat:Connect(function()
		MatchService.guard()
		if matchActive or GameState.phase() ~= "Lobby" then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local root = Security.root(player)
			if root then
				if rejoinBlocked[player.UserId] and not onAnyGate(root.Position) then
					rejoinBlocked[player.UserId] = nil
				end
				local held = roomOf(player)
				if held then
					publishRoom(held)
				end
				-- Walking off a gate does not leave the room. Leave is the Leave button.
				for _, circle in ipairs(CIRCLES) do
					if math.abs(root.Position.X - circle.x) <= 1.9 and math.abs(root.Position.Z - circle.z) <= 1.35 then
						tryJoin(player, circle.id)
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local room = roomOf(player)
		if room and (room.state == "Open" or room.state == "Countdown") then
			if room.state == "Countdown" and #room.members <= 1 then
				room.state = "Open"
				room.countdown = 0
				room.token += 1
			end
			removeMember(room, player.UserId)
		end
		matchMembers[player.UserId] = nil
		rejoinBlocked[player.UserId] = nil
	end)
end

return MatchService
