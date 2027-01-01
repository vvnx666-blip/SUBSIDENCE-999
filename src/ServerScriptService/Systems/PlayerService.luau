local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Rules = require(ReplicatedStorage.Shared.Rules)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local Security = require(script.Parent.Parent.Core.Security)
local GameState = require(script.Parent.Parent.Core.GameStateService)

local PlayerService = {}

local sprinting: { [Player]: boolean } = {}

function PlayerService.setupPlayer(player: Player)
	player:SetAttribute("Ready", false)
	player:SetAttribute("ClassId", ClassConfig.Default)
	player:SetAttribute("Downed", false)
	player:SetAttribute("Carrying", "")
	player:SetAttribute("CarriedWeight", 0)
	player:SetAttribute("Flashlight", false)
	player:SetAttribute("IFrames", false)
end

local function attachFlashlight(character: Model)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	if head:FindFirstChild("RigFlash") then
		return
	end
	local light = Instance.new("SpotLight")
	light.Name = "RigFlash"
	light.Face = Enum.NormalId.Front
	light.Angle = 55
	light.Range = 38
	light.Brightness = 1.6
	light.Color = Color3.fromRGB(230, 226, 200)
	light.Shadows = true
	light.Enabled = false
	light.Parent = head
end

function PlayerService.onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.MaxHealth = Constants.MaxHealth
	humanoid.Health = Constants.MaxHealth
	humanoid.WalkSpeed = Constants.WalkSpeed
	humanoid.JumpPower = 42
	humanoid.BreakJointsOnDeath = false
	player:SetAttribute("Downed", false)
	attachFlashlight(character)
	humanoid.Died:Connect(function()
		-- Raids use downed state instead of instant removal.
	end)
end

function PlayerService.setSprint(player: Player, on: boolean)
	sprinting[player] = on
	PlayerService.refreshSpeed(player)
end

function PlayerService.refreshSpeed(player: Player)
	local humanoid = Security.humanoid(player)
	if not humanoid then
		return
	end
	if player:GetAttribute("Downed") == true then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		return
	end
	local classInfo = ClassConfig.get(tostring(player:GetAttribute("ClassId") or ClassConfig.Default))
	local base = if sprinting[player] then Constants.SprintSpeed else Constants.WalkSpeed
	local carried = tonumber(player:GetAttribute("CarriedWeight")) or 0
	humanoid.WalkSpeed = Rules.carrySpeed(base, carried, classInfo.haulBonus or 0)
	humanoid.JumpPower = 42
end

function PlayerService.setFlashlight(player: Player, on: boolean)
	player:SetAttribute("Flashlight", on)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local light = head and head:FindFirstChild("RigFlash")
	if light and light:IsA("SpotLight") then
		light.Enabled = on
	end
end

function PlayerService.down(player: Player)
	if player:GetAttribute("Downed") == true then
		return
	end
	player:SetAttribute("Downed", true)
	local humanoid = Security.humanoid(player)
	if humanoid then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.PlatformStand = true
		humanoid.Health = 1
	end
	GameState.set("Message", player.DisplayName .. " is down. Move close and use the interact control.")
	task.delay(Constants.DownedSeconds, function()
		if player:GetAttribute("Downed") == true then
			player:SetAttribute("Eliminated", true)
			GameState.set("Message", player.DisplayName .. " did not survive this floor.")
		end
	end)
end

function PlayerService.revive(medic: Player, target: Player): boolean
	if target:GetAttribute("Downed") ~= true then
		return false
	end
	if not Security.near(medic, (Security.root(target) and Security.root(target).Position) or Vector3.zero, Constants.ReviveRange) then
		return false
	end
	target:SetAttribute("Downed", false)
	local humanoid = Security.humanoid(target)
	if humanoid then
		humanoid.PlatformStand = false
		humanoid.Health = Constants.ReviveHealth
	end
	PlayerService.refreshSpeed(target)
	GameState.set("Message", medic.DisplayName .. " revived " .. target.DisplayName)
	return true
end

function PlayerService.hurt(player: Player, amount: number, stagger: boolean)
	if player:GetAttribute("IFrames") == true or player:GetAttribute("Downed") == true then
		return
	end
	local humanoid = Security.humanoid(player)
	if not humanoid then
		return
	end
	humanoid.Health = math.max(1, humanoid.Health - amount)
	if stagger then
		player:SetAttribute("IFrames", true)
		task.delay(Constants.FirstHitIFrames, function()
			player:SetAttribute("IFrames", false)
		end)
	end
	if humanoid.Health <= 1.05 then
		PlayerService.down(player)
	end
end

function PlayerService.living(): { Player }
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("Eliminated") ~= true then
			table.insert(list, player)
		end
	end
	return list
end

function PlayerService.resetRoundFlags()
	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("Ready", false)
		player:SetAttribute("Downed", false)
		player:SetAttribute("Eliminated", false)
		player:SetAttribute("Carrying", "")
		player:SetAttribute("CarriedWeight", 0)
		sprinting[player] = false
		local humanoid = Security.humanoid(player)
		if humanoid then
			humanoid.PlatformStand = false
			humanoid.Health = Constants.MaxHealth
		end
		PlayerService.refreshSpeed(player)
	end
end

function PlayerService.tickSpeeds()
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerService.refreshSpeed(player)
	end
end

return PlayerService
