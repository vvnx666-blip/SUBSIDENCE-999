local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

-- Built-in Roblox sounds only. No uploaded asset IDs, so Studio needs no audio approval.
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

function AudioController.start()
	local state = ReplicatedStorage:WaitForChild("RunState")
	local hum = make("RigHum", "rbxasset://sounds/bass.wav", 0.12, true, 0.42)
	local alarm = make("Alarm", "rbxasset://sounds/electronicpingshort.wav", 0.28, true, 0.55)
	local rain = make("Rain", "rbxasset://sounds/HalloweenThunder.wav", 0.08, true, 0.35)
	hum:Play()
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
			hum.Volume = 0.2
		else
			alarm:Stop()
			hum.Volume = if phase == "Descent" then 0.28 else 0.12
		end
		if phase == "Descent" then
			local drop = make("DescentWhoosh", "rbxasset://sounds/Rocket whoosh 01.wav", 0.35, false, 0.55)
			drop:Play()
			drop.Ended:Connect(function()
				drop:Destroy()
			end)
		end
		if phase == "Results" then
			local sting = make("Result", "rbxasset://sounds/victory.wav", 0.4, false, 0.9)
			sting:Play()
		end
	end

	state.AttributeChanged:Connect(refresh)
	refresh()

	Players.LocalPlayer:GetAttributeChangedSignal("Flashlight"):Connect(function()
		local click = make("FlashClick", "rbxasset://sounds/switch.wav", 0.35, false, 1.1)
		click:Play()
		click.Ended:Connect(function()
			click:Destroy()
		end)
	end)
end

return AudioController
