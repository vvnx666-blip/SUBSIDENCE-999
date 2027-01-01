-- Close-range use prompt. World labels stay small; the key or button appears only when the action is in range.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Locale = require(ReplicatedStorage.Shared.Locale)
local Constants = require(ReplicatedStorage.Shared.Constants)

local PromptController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local panel: Frame
local actionLabel: TextLabel
local keyLabel: TextLabel
local keyBadge: Frame

local CLASS_RANGE = 6
local LEVER_RANGE = 8
local CIRCLE_RANGE = 8

local function phase(): string
	local state = ReplicatedStorage:FindFirstChild("RunState")
	return tostring(state and state:GetAttribute("Phase") or "Lobby")
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function near(root: BasePart, position: Vector3, range: number): boolean
	return (root.Position - position).Magnitude <= range
end

local function insideCabin(position: Vector3): boolean
	return position.X > -6.4
		and position.X < 6.4
		and position.Z > -15.2
		and position.Z < -1.2
		and position.Y > -1
		and position.Y < 12
end

local function touchPrompt(): boolean
	if player.PlayerGui:FindFirstChild("TouchControls") then
		return true
	end
	return UserInputService.TouchEnabled and UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function itemName(model: Model): string
	local itemId = model:GetAttribute("ItemId")
	local body = model.PrimaryPart
	local labelGui = body and body:FindFirstChild("Label")
	local textLabel = labelGui and labelGui:FindFirstChildOfClass("TextLabel")
	if textLabel and textLabel.Text ~= "" then
		return textLabel.Text
	end
	if typeof(itemId) == "string" then
		return itemId
	end
	return model.Name
end

local function choose(): (string?, boolean)
	local root = rootPart()
	if not root or player:GetAttribute("Downed") == true then
		return nil, false
	end
	local current = phase()
	local world = Workspace:FindFirstChild("SubsidenceWorld")
	if current == "Lobby" then
		local lobby = world and world:FindFirstChild("Lobby")
		if lobby then
			local bestPad: BasePart? = nil
			local bestDist = CLASS_RANGE
			for _, pad in ipairs(lobby:GetChildren()) do
				if pad:IsA("BasePart") and pad:GetAttribute("ClassId") then
					local dist = (root.Position - pad.Position).Magnitude
					if dist <= bestDist then
						bestDist = dist
						bestPad = pad
					end
				end
			end
			if bestPad then
				return Locale.text("prompt.selectClass"), true
			end
			local roomId = tonumber(player:GetAttribute("RoomId")) or 0
			if roomId <= 0 then
				for _, pad in ipairs(lobby:GetChildren()) do
					if pad:IsA("BasePart") and pad:GetAttribute("MatchCircle") then
						local dx = root.Position.X - pad.Position.X
						local dz = root.Position.Z - pad.Position.Z
						if dx * dx + dz * dz <= CIRCLE_RANGE * CIRCLE_RANGE then
							return Locale.text("prompt.walkCircle"), false
						end
					end
				end
			end
		end
		return nil, false
	end

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other:GetAttribute("Downed") == true then
			local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and otherRoot:IsA("BasePart") and near(root, otherRoot.Position, Constants.ReviveRange) then
				return Locale.text("prompt.revive"), true
			end
		end
	end

	local carrying = player:GetAttribute("Carrying")
	if typeof(carrying) == "string" and carrying ~= "" and insideCabin(root.Position) then
		return Locale.text("prompt.stow"), true
	end

	local rig = world and world:FindFirstChild("TheRig")
	local cabin = rig and rig:FindFirstChild("Cabin")
	local lever = cabin and cabin:FindFirstChild("Lever")
	if lever and lever:IsA("BasePart") and near(root, lever.Position, LEVER_RANGE) then
		if current == "RaidOpen" or current == "CollapseWarning" then
			return Locale.text("world.lever"), true
		end
	end

	if current == "RaidOpen" or current == "CollapseWarning" then
		local floor: Instance? = nil
		if world then
			for _, child in ipairs(world:GetChildren()) do
				if child:IsA("Model") and string.sub(child.Name, 1, 6) == "Floor_" then
					floor = child
					break
				end
			end
		end
		local column = floor and floor:FindFirstChild("SupportColumn")
		if column and column:IsA("BasePart") and column:GetAttribute("Broken") ~= true and near(root, column.Position, Constants.InteractRange) then
			return Locale.text("prompt.column"), true
		end
		if typeof(carrying) ~= "string" or carrying == "" then
			local best: Model? = nil
			local bestDist = Constants.PickupRange
			if floor then
				for _, model in ipairs(floor:GetChildren()) do
					if model:IsA("Model") and model:GetAttribute("ItemId") and model:GetAttribute("Stowed") ~= true and (model:GetAttribute("CarriedBy") or 0) == 0 then
						local body = model.PrimaryPart
						if body then
							local dist = (root.Position - body.Position).Magnitude
							if dist < bestDist then
								bestDist = dist
								best = model
							end
						end
					end
				end
			end
			if best then
				return Locale.text("prompt.pickup") .. "  " .. itemName(best), true
			end
		end
	end
	return nil, false
end

local function layout()
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local phone = view.X < 900 or view.Y < 520
	if phone then
		panel.Size = UDim2.fromOffset(248, 36)
		panel.Position = UDim2.new(0.5, -124, 1, -148)
		actionLabel.TextSize = 13
		keyLabel.TextSize = 13
	else
		panel.Size = UDim2.fromOffset(280, 34)
		panel.Position = UDim2.new(0.5, -140, 1, -56)
		actionLabel.TextSize = 14
		keyLabel.TextSize = 14
	end
end

function PromptController.start()
	ReplicatedStorage:WaitForChild("RunState")
	gui = Instance.new("ScreenGui")
	gui.Name = "UsePrompt"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	panel = Instance.new("Frame")
	panel.Name = "Prompt"
	panel.BackgroundColor3 = Color3.fromRGB(12, 14, 16)
	panel.BackgroundTransparency = 0.18
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(214, 196, 150)
	stroke.Transparency = 0.35
	stroke.Thickness = 1
	stroke.Parent = panel

	keyBadge = Instance.new("Frame")
	keyBadge.Name = "Key"
	keyBadge.BackgroundColor3 = Color3.fromRGB(46, 42, 32)
	keyBadge.BackgroundTransparency = 0.08
	keyBadge.BorderSizePixel = 0
	keyBadge.Size = UDim2.fromOffset(42, 24)
	keyBadge.Position = UDim2.fromOffset(6, 5)
	keyBadge.Parent = panel
	local keyCorner = Instance.new("UICorner")
	keyCorner.CornerRadius = UDim.new(0, 6)
	keyCorner.Parent = keyBadge

	keyLabel = Instance.new("TextLabel")
	keyLabel.BackgroundTransparency = 1
	keyLabel.Size = UDim2.fromScale(1, 1)
	keyLabel.Font = Enum.Font.GothamBold
	keyLabel.Text = "E"
	keyLabel.AutoLocalize = false
	keyLabel.TextColor3 = Color3.fromRGB(246, 232, 190)
	keyLabel.TextSize = 14
	keyLabel.Parent = keyBadge

	actionLabel = Instance.new("TextLabel")
	actionLabel.Name = "Action"
	actionLabel.BackgroundTransparency = 1
	actionLabel.Size = UDim2.new(1, -58, 1, 0)
	actionLabel.Position = UDim2.fromOffset(52, 0)
	actionLabel.Font = Enum.Font.GothamMedium
	actionLabel.Text = ""
	actionLabel.AutoLocalize = false
	actionLabel.TextColor3 = Color3.fromRGB(236, 228, 210)
	actionLabel.TextSize = 14
	actionLabel.TextXAlignment = Enum.TextXAlignment.Left
	actionLabel.TextTruncate = Enum.TextTruncate.AtEnd
	actionLabel.Parent = panel

	layout()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end

	RunService.Heartbeat:Connect(function()
		local text, needsKey = choose()
		if not text then
			panel.Visible = false
			return
		end
		panel.Visible = true
		actionLabel.Text = text
		if needsKey then
			keyBadge.Visible = true
			keyLabel.Text = if touchPrompt() then Locale.text("ui.interact") else Locale.text("prompt.keyE")
			keyBadge.Size = UDim2.fromOffset(if touchPrompt() then 52 else 28, 24)
			actionLabel.Position = UDim2.fromOffset(if touchPrompt() then 62 else 40, 0)
			actionLabel.Size = UDim2.new(1, if touchPrompt() then -70 else -48, 1, 0)
		else
			keyBadge.Visible = false
			actionLabel.Position = UDim2.fromOffset(10, 0)
			actionLabel.Size = UDim2.new(1, -20, 1, 0)
		end
		layout()
	end)
end

return PromptController
