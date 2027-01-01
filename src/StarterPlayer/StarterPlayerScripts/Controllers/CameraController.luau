local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CameraController = {}

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	local camera = workspace.CurrentCamera
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 7
	player.CameraMaxZoomDistance = 14

	local baseFov = 70
	RunService.RenderStepped:Connect(function(dt)
		camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local sprinting = humanoid and humanoid.WalkSpeed > 18
		local target = if sprinting then 76 else baseFov
		camera.FieldOfView += (target - camera.FieldOfView) * math.clamp(dt * 8, 0, 1)

		local phase = tostring(state:GetAttribute("Phase"))
		if phase == "Descent" or phase == "CollapseWarning" then
			local mag = if phase == "CollapseWarning" then 0.12 else 0.07
			local t = os.clock()
			camera.CFrame *= CFrame.new(math.sin(t * 18) * mag, math.cos(t * 15) * mag * 0.6, 0)
		end
	end)

	UserInputService.MouseIconEnabled = true
end

return CameraController
