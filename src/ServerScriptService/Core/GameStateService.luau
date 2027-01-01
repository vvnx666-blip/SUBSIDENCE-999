local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local RoundConfig = require(ReplicatedStorage.Configs.RoundConfig)

local GameStateService = {}

local folder: Folder

local function ensure(): Folder
	if folder and folder.Parent then
		return folder
	end
	local existing = ReplicatedStorage:FindFirstChild("RunState")
	if existing and existing:IsA("Folder") then
		folder = existing
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "RunState"
	folder.Parent = ReplicatedStorage
	return folder
end

function GameStateService.init()
	local state = ensure()
	state:SetAttribute("Phase", "Lobby")
	state:SetAttribute("Outcome", "None")
	state:SetAttribute("Floor", 0)
	state:SetAttribute("Biome", "AbandonedOffice")
	state:SetAttribute("Power", Constants.StartPower)
	state:SetAttribute("Load", 0)
	state:SetAttribute("MaxLoad", Constants.MaxLoadKg)
	state:SetAttribute("SafeLoad", math.floor(Constants.MaxLoadKg * Constants.SafeLoadRatio))
	state:SetAttribute("Cable", Constants.StartCable)
	state:SetAttribute("Stability", 100)
	state:SetAttribute("Noise", 0)
	state:SetAttribute("ExitsLeft", RoundConfig.exitsForMode())
	state:SetAttribute("ExitsMax", RoundConfig.exitsForMode())
	state:SetAttribute("Timer", 0)
	state:SetAttribute("Score", 0)
	state:SetAttribute("LootValue", 0)
	state:SetAttribute("Message", "Choose a character on a raised platform.\nEnter a room gate. Walking out does not leave. Use Leave.\nConfirm, wait for the countdown, then search the floor.\nReturn to the elevator before the alarm.")
	state:SetAttribute("ThreatAwake", false)
	state:SetAttribute("ContinueVotes", 0)
end

function GameStateService.get(): Folder
	return ensure()
end

function GameStateService.set(key: string, value: any)
	ensure():SetAttribute(key, value)
end

function GameStateService.getAttr(key: string): any
	return ensure():GetAttribute(key)
end

function GameStateService.phase(): string
	return tostring(ensure():GetAttribute("Phase") or "Lobby")
end

function GameStateService.setPhase(phase: string, message: string?)
	ensure():SetAttribute("Phase", phase)
	if message then
		ensure():SetAttribute("Message", message)
	end
end

function GameStateService.addNoise(amount: number)
	local noise = tonumber(ensure():GetAttribute("Noise")) or 0
	ensure():SetAttribute("Noise", math.clamp(noise + amount, 0, 100))
end

function GameStateService.damageStability(amount: number)
	local stability = tonumber(ensure():GetAttribute("Stability")) or 100
	ensure():SetAttribute("Stability", math.clamp(stability - amount, 0, 100))
end

return GameStateService
