local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local GameState = require(script.Parent.Core.GameStateService)
local Security = require(script.Parent.Core.Security)
local RoundDirector = require(script.Parent.Core.RoundDirector)
local WorldService = require(script.Parent.Systems.WorldService)
local ElevatorSystem = require(script.Parent.Systems.ElevatorSystem)
local PlayerService = require(script.Parent.Systems.PlayerService)
local KarmaSystem = require(script.Parent.Systems.KarmaSystem)
local LootSystem = require(script.Parent.Systems.LootSystem)
local ProfileService = require(script.Parent.Core.ProfileService)
local MatchService = require(script.Parent.Systems.MatchService)
local Locale = require(ReplicatedStorage.Shared.Locale)

Locale.installTable()
Net.serverInit()
GameState.init()
ProfileService.bind()
local built, buildErr = pcall(function()
	WorldService.buildLobby()
end)
if not built then
	warn("[SUBSIDENCE 999] world build failed: ", buildErr)
	local rescue = Instance.new("Part")
	rescue.Name = "RescueFloor"
	rescue.Anchored = true
	rescue.Size = Vector3.new(40, 1, 40)
	rescue.Position = Vector3.new(0, -0.5, -34)
	rescue.Material = Enum.Material.Concrete
	rescue.Parent = workspace
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, -34)
	spawn.Parent = workspace
end
RoundDirector.bind()

local function hook(player: Player)
	PlayerService.setupPlayer(player)
	KarmaSystem.ensure(player)
	player.CharacterAdded:Connect(function(character)
		PlayerService.onCharacter(player, character)
		MatchService.applyCharacter(player)
		MatchService.syncPlayer(player)
	end)
	if player.Character then
		PlayerService.onCharacter(player, player.Character)
		MatchService.applyCharacter(player)
		MatchService.syncPlayer(player)
	end
end

Players.PlayerAdded:Connect(hook)
for _, player in ipairs(Players:GetPlayers()) do
	hook(player)
end

Players.PlayerRemoving:Connect(function(player)
	LootSystem.forgetPlayer(player)
	Security.clear(player)
end)

local flickerAcc = 0
RunService.Heartbeat:Connect(function(dt)
	local phase = GameState.phase()
	local descending = phase == "Descent"
	ElevatorSystem.tick(dt, descending)
	PlayerService.tickSpeeds()
	WorldService.floatLobby()
	flickerAcc += dt
	if flickerAcc > 0.18 then
		flickerAcc = 0
		WorldService.flickerStep()
	end
end)

print("[SUBSIDENCE 999] server ready")
