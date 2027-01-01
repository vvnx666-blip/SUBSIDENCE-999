-- Opening beat when a match starts. Skip is available on every device.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Locale = require(ReplicatedStorage.Shared.Locale)

local StoryController = {}

local BEATS = { "story.1", "story.2", "story.3", "story.4" }

function StoryController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	local gui = Instance.new("ScreenGui")
	gui.Name = "StoryBeat"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local veil = Instance.new("Frame")
	veil.BackgroundColor3 = Color3.fromRGB(4, 6, 8)
	veil.BackgroundTransparency = 0.22
	veil.Size = UDim2.fromScale(1, 1)
	veil.BorderSizePixel = 0
	veil.Parent = gui

	local line = Instance.new("TextLabel")
	line.BackgroundTransparency = 1
	line.Size = UDim2.new(0.78, 0, 0, 64)
	line.Position = UDim2.new(0.11, 0, 0.42, 0)
	line.Font = Enum.Font.GothamMedium
	line.TextColor3 = Color3.fromRGB(232, 220, 190)
	line.TextScaled = true
	line.Text = ""
	line.AutoLocalize = true
	line.Parent = veil

	local skip = Instance.new("TextButton")
	skip.Size = UDim2.fromOffset(160, 52)
	skip.Position = UDim2.new(0.5, -80, 0.78, 0)
	skip.BackgroundColor3 = Color3.fromRGB(28, 32, 34)
	skip.BackgroundTransparency = 0.1
	skip.Text = Locale.text("ui.skip")
	skip.AutoLocalize = true
	skip.TextColor3 = Color3.fromRGB(236, 230, 214)
	skip.Font = Enum.Font.GothamBold
	skip.TextScaled = true
	skip.AutoButtonColor = true
	skip.Active = true
	skip.Parent = veil
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = skip

	local token = 0
	local function hide()
		token += 1
		gui.Enabled = false
	end
	skip.Activated:Connect(hide)

	local function play()
		token += 1
		local mine = token
		gui.Enabled = true
		skip.Text = Locale.text("ui.skip")
		task.spawn(function()
			for _, key in ipairs(BEATS) do
				if mine ~= token then
					return
				end
				line.TextTransparency = 1
				line.Text = Locale.text(key)
				TweenService:Create(line, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
				task.wait(1.7)
			end
			if mine == token then
				hide()
			end
		end)
	end

	state:GetAttributeChangedSignal("Phase"):Connect(function()
		if tostring(state:GetAttribute("Phase")) == "Descent" then
			play()
		else
			hide()
		end
	end)
end

return StoryController
