-- On-screen controls for phone and iPad. Desktop keeps keyboard; touch devices get the same actions as buttons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)

local TouchController = {}

local function makeButton(parent: Instance, name: string, text: string, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = UDim2.fromOffset(78, 78)
	button.Position = position
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = Color3.fromRGB(16, 18, 20)
	button.BackgroundTransparency = 0.28
	button.Text = text
	button.TextColor3 = Color3.fromRGB(236, 230, 214)
	button.Font = Enum.Font.GothamBold
	button.TextScaled = true
	button.AutoButtonColor = true
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(214, 196, 150)
	stroke.Transparency = 0.4
	stroke.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 16)
	pad.PaddingBottom = UDim.new(0, 16)
	pad.Parent = button
	return button
end

function TouchController.start()
	if not UserInputService.TouchEnabled then
		return
	end
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "TouchControls"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 15
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local interact = makeButton(gui, "Interact", "交互", UDim2.new(1, -24, 1, -28))
	local drop = makeButton(gui, "Drop", "放下", UDim2.new(1, -112, 1, -28))
	local flash = makeButton(gui, "Flash", "手电", UDim2.new(1, -24, 1, -116))
	local sprint = makeButton(gui, "Sprint", "冲刺", UDim2.new(1, -112, 1, -116))

	interact.MouseButton1Click:Connect(function()
		Net.event("Interact"):FireServer()
	end)
	drop.MouseButton1Click:Connect(function()
		Net.event("Drop"):FireServer()
	end)
	local flashlight = false
	flash.MouseButton1Click:Connect(function()
		flashlight = not flashlight
		Net.event("SetFlashlight"):FireServer(flashlight)
		flash.BackgroundTransparency = if flashlight then 0.05 else 0.28
	end)
	sprint.MouseButton1Down:Connect(function()
		Net.event("SetSprint"):FireServer(true)
	end)
	sprint.MouseButton1Up:Connect(function()
		Net.event("SetSprint"):FireServer(false)
	end)
	sprint.MouseLeave:Connect(function()
		Net.event("SetSprint"):FireServer(false)
	end)
end

return TouchController
