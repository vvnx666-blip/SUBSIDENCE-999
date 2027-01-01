-- On-screen controls for phone and iPad. Created on first Play, including when touch is detected after scripts start.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)

local TouchController = {}

local started = false

local function wantsTouch(): boolean
	if UserInputService.TouchEnabled then
		return true
	end
	local last = UserInputService:GetLastInputType()
	return last == Enum.UserInputType.Touch
end

local function makeButton(parent: Instance, name: string, text: string, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = UDim2.fromOffset(72, 72)
	button.Position = position
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = Color3.fromRGB(18, 20, 22)
	button.BackgroundTransparency = 0.32
	button.Text = text
	button.TextColor3 = Color3.fromRGB(236, 230, 214)
	button.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	button.TextSize = 16
	button.TextScaled = false
	button.AutoButtonColor = true
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(214, 196, 150)
	stroke.Transparency = 0.4
	stroke.Parent = button
	return button
end

local function build()
	if started or not wantsTouch() then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "TouchControls"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local interact = makeButton(gui, "Interact", "交互", UDim2.new(1, -18, 1, -18))
	local drop = makeButton(gui, "Drop", "放下", UDim2.new(1, -98, 1, -18))
	local flash = makeButton(gui, "Flash", "手电", UDim2.new(1, -18, 1, -98))
	local sprint = makeButton(gui, "Sprint", "冲刺", UDim2.new(1, -98, 1, -98))

	interact.Activated:Connect(function()
		Net.event("Interact"):FireServer()
	end)
	drop.Activated:Connect(function()
		Net.event("Drop"):FireServer()
	end)
	local flashlight = false
	flash.Activated:Connect(function()
		flashlight = not flashlight
		Net.event("SetFlashlight"):FireServer(flashlight)
		flash.BackgroundTransparency = if flashlight then 0.08 else 0.32
	end)
	sprint.MouseButton1Down:Connect(function()
		Net.event("SetSprint"):FireServer(true)
	end)
	sprint.MouseButton1Up:Connect(function()
		Net.event("SetSprint"):FireServer(false)
	end)
	sprint.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			Net.event("SetSprint"):FireServer(false)
		end
	end)
end

function TouchController.start()
	local player = Players.LocalPlayer
	player:WaitForChild("PlayerGui")
	build()
	UserInputService.LastInputTypeChanged:Connect(function()
		build()
	end)
	task.spawn(function()
		for _ = 1, 20 do
			if started then
				return
			end
			build()
			task.wait(0.25)
		end
	end)
	if player.Character then
		build()
	end
	player.CharacterAdded:Connect(function()
		build()
	end)
end

return TouchController
