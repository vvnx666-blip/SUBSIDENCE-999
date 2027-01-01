-- Frame look that stays on in the lobby, cabin, and floors.
-- Corner bleed is a pale exposure lift, not a dark vignette.
local Players = game:GetService("Players")

local LookController = {}

local function corner(parent: Instance, name: string, anchor: Vector2, position: UDim2, rotation: number)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Color3.fromRGB(255, 246, 226)
	frame.BackgroundTransparency = 0.78
	frame.BorderSizePixel = 0
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.Size = UDim2.fromScale(0.38, 0.42)
	frame.Active = false
	frame.ZIndex = 1
	frame.Parent = parent
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.45, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = frame
end

function LookController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "FrameBleed"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	corner(gui, "TopLeft", Vector2.new(0, 0), UDim2.fromScale(0, 0), 45)
	corner(gui, "TopRight", Vector2.new(1, 0), UDim2.fromScale(1, 0), 135)
	corner(gui, "BottomLeft", Vector2.new(0, 1), UDim2.fromScale(0, 1), -45)
	corner(gui, "BottomRight", Vector2.new(1, 1), UDim2.fromScale(1, 1), 225)
end

return LookController
