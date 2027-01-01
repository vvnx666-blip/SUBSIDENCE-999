local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local CLEARANCE = 1.15
local MIN_DISTANCE = 3.1

local function cameraParams(ignore: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false
	return params
end

local function overlapParams(ignore: { Instance }): OverlapParams
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false
	return params
end

local function isCameraBlocker(part: BasePart): boolean
	if part.Transparency >= 1 and part.CanCollide == false then
		return false
	end
	local size = part.Size
	local longest = math.max(size.X, size.Y, size.Z)
	if part.Name == "CorrPanel" or part.Name == "WainscotL" or part.Name == "WainscotR" then
		return true
	end
	return longest >= 1.4
end

local function castDistance(origin: Vector3, delta: Vector3, ignore: { Instance }): number?
	local distance = delta.Magnitude
	if distance < 0.05 then
		return nil
	end
	local params = cameraParams(ignore)
	local direction = delta.Unit * distance
	local nearest: number? = nil
	local function consider(hit: RaycastResult?)
		if hit and hit.Instance and hit.Instance:IsA("BasePart") and isCameraBlocker(hit.Instance) then
			nearest = if nearest then math.min(nearest, hit.Distance) else hit.Distance
		end
	end
	local ok, sphereHit = pcall(function()
		return Workspace:Spherecast(origin, 0.45, direction, params)
	end)
	if ok then
		consider(sphereHit)
	end
	consider(Workspace:Raycast(origin, direction, params))
	return nearest
end

local function cameraBlocked(position: Vector3, ignore: { Instance }): boolean
	local parts = Workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(1.35, 1.35, 1.35), overlapParams(ignore))
	for _, part in ipairs(parts) do
		if part:IsA("BasePart") and isCameraBlocker(part) then
			return true
		end
	end
	return false
end

local function inCorridor(root: BasePart): boolean
	local p = root.Position
	return p.Z > 14 and p.Z < 74 and math.abs(p.X) < 7
end

local function clampCorridor(position: Vector3, root: BasePart): Vector3
	if not inCorridor(root) then
		return position
	end
	return Vector3.new(math.clamp(position.X, -4.05, 4.05), math.clamp(position.Y, 2.2, 10.5), position.Z)
end

local function pullCamera(origin: Vector3, desired: Vector3, ignore: { Instance }, root: BasePart): Vector3
	local delta = desired - origin
	local distance = delta.Magnitude
	if distance < 0.2 then
		return origin + Vector3.new(0, 0.4, 3.1)
	end
	local unit = delta.Unit
	local nearest = distance
	local hitDistance = castDistance(origin, delta, ignore)
	if hitDistance then
		nearest = math.min(nearest, hitDistance)
	end
	local safe = math.clamp(nearest - CLEARANCE, MIN_DISTANCE, math.max(distance, MIN_DISTANCE))
	local position = clampCorridor(origin + unit * safe, root)
	if cameraBlocked(position, ignore) then
		local candidates = {
			position + Vector3.new(0, 1.1, 0),
			origin + Vector3.new(0, 1.4, 0) + unit * MIN_DISTANCE,
			origin + Vector3.new(-unit.Z, 0.8, unit.X) * 1.6 + unit * MIN_DISTANCE,
			origin + Vector3.new(unit.Z, 0.8, -unit.X) * 1.6 + unit * MIN_DISTANCE,
			origin + Vector3.new(0, 2.2, 0),
		}
		for _, candidate in ipairs(candidates) do
			local placed = clampCorridor(candidate, root)
			if (placed - origin).Magnitude >= 2.6 and not cameraBlocked(placed, ignore) then
				return placed
			end
		end
		-- Stay outside the character even if the corridor is tight.
		position = clampCorridor(origin + Vector3.new(0, 1.6, 0) - Vector3.new(unit.X, 0, unit.Z) * MIN_DISTANCE, root)
	end
	if (position - origin).Magnitude < 2.6 then
		position = clampCorridor(origin + unit * MIN_DISTANCE + Vector3.new(0, 0.6, 0), root)
	end
	return position
end

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 6
	player.CameraMaxZoomDistance = 10

	local bob = 0
	RunService:BindToRenderStep("SubsidenceCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = Workspace.CurrentCamera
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
		local offset = CFrame.new(0.18 + sway * 0.12, 0.22 + lift, 0)
			* CFrame.Angles(0, 0, math.rad(sway * 1.2))
		if shake > 0 then
			offset *= CFrame.new(math.sin(t * 21) * shake, math.cos(t * 17) * shake * 0.7, 0)
		end
		local shifted = camera.CFrame * offset
		if root and root:IsA("BasePart") and character then
			local origin = root.Position + Vector3.new(0, 1.55, 0)
			local ignore = { character }
			local safePos = pullCamera(origin, shifted.Position, ignore, root)
			shifted = CFrame.new(safePos) * (camera.CFrame - camera.CFrame.Position)
		end
		camera.CFrame = shifted
	end)

	UserInputService.MouseIconEnabled = true
end

return CameraController
