local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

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
	title.TextColor3 = Color3.fromRGB(226, 210, 168)
	title.TextScaled = true
	title.Parent = veil

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, 0, 0, 24)
	sub.Position = UDim2.new(0, 0, 0.5, 0)
	sub.FontFace = Font.fromEnum(Enum.Font.Gotham)
	sub.Text = "沉降大楼"
	sub.TextColor3 = Color3.fromRGB(150, 176, 170)
	sub.TextScaled = true
	sub.Parent = veil

	task.delay(1.4, function()
		TweenService:Create(veil, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(title, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
		TweenService:Create(sub, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
		task.delay(1.7, function()
			gui:Destroy()
		end)
	end)
end

return IntroController
