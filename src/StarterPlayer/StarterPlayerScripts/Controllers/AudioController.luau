local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

-- Built-in Roblox sounds only. No uploaded IDs, so Studio needs no audio approval.
local AudioController = {}

local function make(name, id, volume, looped, speed)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = volume
	s.Looped = looped
	s.PlaybackSpeed = speed or 1
	s.Parent = SoundService
	return s
end

local function sting(id, volume, speed)
	local s = make("Sting", id, volume, false, speed)
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
end

function AudioController.start()
	local state = ReplicatedStorage:WaitForChild("RunState")
	SoundService.AmbientReverb = Enum.ReverbType.Hallway

	-- Ambient bed stays under speech, prompts, and tension stingers.
	local hum = make("RigHum", "rbxasset://sounds/bass.wav", 0.035, true, 0.4)
	local buzz = make("FluoroBuzz", "rbxasset://sounds/electronicpingshort.wav", 0.012, true, 0.18)
	local alarm = make("Alarm", "rbxasset://sounds/electronicpingshort.wav", 0.32, true, 0.52)
	local rain = make("Rain", "rbxasset://sounds/HalloweenThunder.wav", 0.022, true, 0.33)
	hum:Play()
	buzz:Play()
	rain:Play()

	local lastPhase = ""
	local function refresh()
		local phase = tostring(state:GetAttribute("Phase"))
		if phase == lastPhase then
			return
		end
		lastPhase = phase
		if phase == "CollapseWarning" then
			if not alarm.IsPlaying then
				alarm:Play()
			end
			hum.Volume = 0.07
			buzz.Volume = 0.01
			sting("rbxasset://sounds/HalloweenLightning.wav", 0.45, 0.7)
		else
			alarm:Stop()
			hum.Volume = if phase == "Descent" then 0.08 else 0.035
			buzz.Volume = if phase == "Lobby" then 0.01 else 0.016
		end
		if phase == "Descent" then
			sting("rbxasset://sounds/Rocket whoosh 01.wav", 0.38, 0.52)
			sting("rbxasset://sounds/switch.wav", 0.4, 0.6)
		end
		if phase == "RaidOpen" then
			sting("rbxasset://sounds/switch.wav", 0.45, 0.75)
		end
		if phase == "Results" then
			local ok = tostring(state:GetAttribute("Outcome")) ~= "Failed"
			sting(if ok then "rbxasset://sounds/victory.wav" else "rbxasset://sounds/collide.wav", 0.42, if ok then 0.85 else 0.6)
		end
	end

	state.AttributeChanged:Connect(refresh)
	refresh()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.E then
			sting("rbxasset://sounds/clickfast.wav", 0.28, 1)
		elseif input.KeyCode == Enum.KeyCode.G then
			sting("rbxasset://sounds/collide.wav", 0.22, 1.3)
		elseif input.KeyCode == Enum.KeyCode.F then
			sting("rbxasset://sounds/switch.wav", 0.32, 1.15)
		end
	end)

	Players.LocalPlayer.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Running:Connect(function(speed)
			-- Default Roblox footsteps stay on; this only adds a soft cloth layer when sprinting.
			if speed > 18 and math.random() < 0.08 then
				sting("rbxasset://sounds/snap.wav", 0.05, 0.7)
			end
		end)
	end)
end

return AudioController
