-- Large touch buttons for phone and iPad. Created on the first Play.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local Locale = require(ReplicatedStorage.Shared.Locale)

local TouchController = {}

local started = false

local function wantsTouch(): boolean
	if UserInputService.TouchEnabled then
		return true
	end
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function makeButton(parent: Instance, name: string, key: string, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = UDim2.fromOffset(96, 96)
	button.Position = position
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = Color3.fromRGB(28, 34, 36)
	button.BackgroundTransparency = 0.08
	button.Text = Locale.text(key)
	button.AutoLocalize = true
	button.TextColor3 = Color3.fromRGB(246, 240, 226)
	button.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	button.TextSize = 18
	button.AutoButtonColor = true
	button.Active = true
	button.Interactable = true
	button.Selectable = true
	button.Modal = false
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 22)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(226, 206, 150)
	stroke.Thickness = 2
	stroke.Transparency = 0.12
	stroke.Parent = button
	return button
end

local function bindTap(button: TextButton, handler: () -> ())
	local last = 0
	local function fire()
		local now = os.clock()
		if now - last < 0.12 then
			return
		end
		last = now
		handler()
	end
	button.Activated:Connect(fire)
	button.MouseButton1Click:Connect(fire)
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
	gui.DisplayOrder = 50
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local interact = makeButton(gui, "Interact", "ui.interact", UDim2.new(1, -16, 1, -16))
	local drop = makeButton(gui, "Drop", "ui.drop", UDim2.new(1, -124, 1, -16))
	local flash = makeButton(gui, "Flash", "ui.flash", UDim2.new(1, -16, 1, -124))
	local sprint = makeButton(gui, "Sprint", "ui.sprint", UDim2.new(1, -124, 1, -124))
	local view = makeButton(gui, "View", "ui.view", UDim2.new(0, 112, 1, -16))
	view.AnchorPoint = Vector2.new(0, 1)

	bindTap(interact, function()
		Net.event("Interact"):FireServer()
	end)
	bindTap(drop, function()
		Net.event("Drop"):FireServer()
	end)
	bindTap(view, function()
		require(script.Parent.CameraController).toggle()
	end)
	local flashlight = false
	bindTap(flash, function()
		flashlight = not flashlight
		Net.event("SetFlashlight"):FireServer(flashlight)
		flash.BackgroundColor3 = if flashlight then Color3.fromRGB(72, 92, 70) else Color3.fromRGB(28, 34, 36)
	end)
	local function sprintHeld(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	sprint.InputBegan:Connect(function(input)
		if sprintHeld(input) then
			Net.event("SetSprint"):FireServer(true)
		end
	end)
	sprint.InputEnded:Connect(function(input)
		if sprintHeld(input) then
			Net.event("SetSprint"):FireServer(false)
		end
	end)
	sprint.MouseButton1Down:Connect(function()
		Net.event("SetSprint"):FireServer(true)
	end)
	sprint.MouseButton1Up:Connect(function()
		Net.event("SetSprint"):FireServer(false)
	end)
end

function TouchController.start()
	local player = Players.LocalPlayer
	player:WaitForChild("PlayerGui")
	build()
	UserInputService.LastInputTypeChanged:Connect(build)
	task.spawn(function()
		for _ = 1, 24 do
			if started then
				return
			end
			build()
			task.wait(0.25)
		end
	end)
	player.CharacterAdded:Connect(build)
end

return TouchController
