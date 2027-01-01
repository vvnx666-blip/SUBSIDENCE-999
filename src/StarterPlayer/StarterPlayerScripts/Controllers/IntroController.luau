local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Locale = require(ReplicatedStorage.Shared.Locale)

local IntroController = {}

function IntroController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Intro"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	local veil = Instance.new("Frame")
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.Size = UDim2.fromScale(1, 1)
	veil.BorderSizePixel = 0
	veil.Parent = gui

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 48)
	title.Position = UDim2.new(0, 0, 0.42, 0)
	title.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	title.Text = "SUBSIDENCE 999"
	title.AutoLocalize = false
	title.TextColor3 = Color3.fromRGB(226, 210, 168)
	title.TextScaled = true
	title.Parent = veil

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, 0, 0, 24)
	sub.Position = UDim2.new(0, 0, 0.5, 0)
	sub.FontFace = Font.fromEnum(Enum.Font.Gotham)
	sub.Text = "THE RIG"
	sub.AutoLocalize = false
	sub.TextColor3 = Color3.fromRGB(150, 176, 170)
	sub.TextScaled = true
	sub.Parent = veil

	local skip = Instance.new("TextButton")
	skip.Size = UDim2.fromOffset(160, 52)
	skip.Position = UDim2.new(0.5, -80, 0.72, 0)
	skip.BackgroundColor3 = Color3.fromRGB(24, 26, 28)
	skip.BackgroundTransparency = 0.12
	skip.Text = Locale.text("ui.skip")
	skip.AutoLocalize = true
	skip.TextColor3 = Color3.fromRGB(230, 224, 210)
	skip.Font = Enum.Font.GothamBold
	skip.TextScaled = true
	skip.AutoButtonColor = true
	skip.Active = true
	skip.Parent = veil

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		TweenService:Create(veil, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(title, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(sub, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.delay(0.7, function()
			gui:Destroy()
		end)
	end
	skip.Activated:Connect(close)
	task.delay(1.6, close)
end

return IntroController
