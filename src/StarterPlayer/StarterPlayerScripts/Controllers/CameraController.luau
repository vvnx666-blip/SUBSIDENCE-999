local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CameraController = {}

local function pullCamera(origin: Vector3, desired: Vector3, ignore: { Instance }): Vector3
	local delta = desired - origin
	local distance = delta.Magnitude
	if distance < 0.2 then
		return desired
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local direction = delta.Unit * distance
	local hit = nil
	local ok, sphereHit = pcall(function()
		return workspace:Spherecast(origin, 0.55, direction, params)
	end)
	if ok then
		hit = sphereHit
	end
	if not hit then
		hit = workspace:Raycast(origin, direction, params)
	end
	if hit then
		local safe = math.max(1.4, hit.Distance - 0.7)
		return origin + delta.Unit * safe
	end
	return desired
end

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 6
	player.CameraMaxZoomDistance = 10

	local bob = 0
	RunService:BindToRenderStep("SubsidenceCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local speed = 0
		if root and root:IsA("BasePart") then
			speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		end
		local sprinting = humanoid and humanoid.WalkSpeed > 18 and speed > 2
		local targetFov = if sprinting then 74 else 68
		camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 7, 0, 1)

		if speed > 1.5 then
			bob += dt * (if sprinting then 13 else 9)
		else
			bob += dt * 2
		end
		local bobAmp = math.clamp(speed / 22, 0, 1) * (if sprinting then 0.16 else 0.08)
		local sway = math.sin(bob) * bobAmp
		local lift = math.abs(math.cos(bob)) * bobAmp * 0.55

		local phase = tostring(state:GetAttribute("Phase"))
		local shake = 0
		if phase == "Descent" then
			shake = 0.05
		elseif phase == "CollapseWarning" then
			shake = 0.11
		end
		local t = os.clock()
		-- Small shoulder offset so the camera stays inside narrow corridors.
		local offset = CFrame.new(0.55 + sway * 0.2, 0.25 + lift, 0)
			* CFrame.Angles(0, 0, math.rad(sway * 1.4))
		if shake > 0 then
			offset *= CFrame.new(math.sin(t * 21) * shake, math.cos(t * 17) * shake * 0.7, 0)
		end
		local shifted = camera.CFrame * offset
		if root and root:IsA("BasePart") and character then
			local origin = root.Position + Vector3.new(0, 1.5, 0)
			local ignore = { character }
			local safePos = pullCamera(origin, shifted.Position, ignore)
			-- A second cast catches a camera that is already inside a wall.
			safePos = pullCamera(origin, safePos, ignore)
			shifted = CFrame.new(safePos) * (shifted - shifted.Position)
		end
		camera.CFrame = shifted
	end)

	UserInputService.MouseIconEnabled = true
end

return CameraController
