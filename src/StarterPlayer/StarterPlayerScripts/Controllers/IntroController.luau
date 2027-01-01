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

	local skip = Instance.new("TextButton")
	skip.Size = UDim2.fromOffset(140, 46)
	skip.Position = UDim2.new(0.5, -70, 0.72, 0)
	skip.BackgroundColor3 = Color3.fromRGB(24, 26, 28)
	skip.BackgroundTransparency = 0.2
	skip.Text = "跳过"
	skip.TextColor3 = Color3.fromRGB(230, 224, 210)
	skip.Font = Enum.Font.GothamBold
	skip.TextScaled = true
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
	skip.MouseButton1Click:Connect(close)
	task.delay(1.6, close)
end

return IntroController
