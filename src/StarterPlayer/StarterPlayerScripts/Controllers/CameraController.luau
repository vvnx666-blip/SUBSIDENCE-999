local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local MIN_DISTANCE = 9.2
local CLEARANCE = 1.15
local FLOOR_CAMERA_Y = 8.2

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
	if part.Transparency >= 0.95 then
		return false
	end
	if part.Name == "CorrPanel" or part.Name == "WainscotL" or part.Name == "WainscotR" then
		return true
	end
	-- Signs and trim sit in the camera path and must not pull the view into the character.
	if part.CanCollide == false then
		return false
	end
	local size = part.Size
	local longest = math.max(size.X, size.Y, size.Z)
	return longest >= 1.4
end

local function castHit(origin: Vector3, target: Vector3, ignore: { Instance }): number?
	local delta = target - origin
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
		return Workspace:Spherecast(origin, 0.42, direction, params)
	end)
	if ok then
		consider(sphereHit)
	end
	consider(Workspace:Raycast(origin, direction, params))
	return nearest
end

local function blocked(position: Vector3, ignore: { Instance }): boolean
	local parts = Workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(1.25, 1.25, 1.25), overlapParams(ignore))
	for _, part in ipairs(parts) do
		if part:IsA("BasePart") and isCameraBlocker(part) then
			return true
		end
	end
	return false
end

local function insideCabin(position: Vector3): boolean
	return position.X > -6.2
		and position.X < 6.2
		and position.Z > -14.8
		and position.Z < -1.2
		and position.Y > -0.5
		and position.Y < 11
end

local function inCorridor(root: BasePart): boolean
	local p = root.Position
	return p.Z > 14 and p.Z < 74 and math.abs(p.X) < 6.4
end

local function behindPoint(root: BasePart, distance: number): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	return root.Position - flat.Unit * distance + Vector3.new(0, 2.2, 0)
end

local function holdDistance(position: Vector3, root: BasePart): Vector3
	local flat = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
	if flat.Magnitude >= MIN_DISTANCE - 0.15 then
		return position
	end
	local back = behindPoint(root, MIN_DISTANCE + 1.4)
	return Vector3.new(back.X, position.Y, back.Z)
end

local function clampPlayable(position: Vector3, root: BasePart): Vector3
	local y = math.clamp(position.Y, 2.6, FLOOR_CAMERA_Y)
	local clamped: Vector3
	if insideCabin(root.Position) then
		clamped = Vector3.new(math.clamp(position.X, -5.5, 5.5), math.clamp(y, 2.6, 9.6), math.clamp(position.Z, -14.3, -1.6))
	elseif root.Position.Z < -14 then
		clamped = Vector3.new(position.X, math.clamp(position.Y, 2.2, 14.2), position.Z)
	elseif root.Position.Z < 16 then
		-- Keep enough depth behind a player standing in the doorway.
		local zMin = math.min(-13.8, root.Position.Z - MIN_DISTANCE - 2)
		local zMax = math.max(18.5, root.Position.Z + MIN_DISTANCE + 2)
		clamped = Vector3.new(math.clamp(position.X, -8.8, 8.8), y, math.clamp(position.Z, zMin, zMax))
	else
		local x = position.X
		if inCorridor(root) then
			x = math.clamp(x, -3.55, 3.55)
		else
			x = math.clamp(x, -31.2, 39.2)
		end
		clamped = Vector3.new(x, y, math.clamp(position.Z, 2.2, 96.4))
	end
	return holdDistance(clamped, root)
end

local function usable(position: Vector3, origin: Vector3, ignore: { Instance }): boolean
	return not blocked(position, ignore) and (position - origin).Magnitude >= MIN_DISTANCE - 0.35
end

local function placeCamera(root: BasePart, desired: Vector3, ignore: { Instance }): (Vector3, boolean)
	local origin = root.Position + Vector3.new(0, 1.6, 0)
	local delta = desired - origin
	if delta.Magnitude < 0.25 then
		desired = behindPoint(root, MIN_DISTANCE + 0.8)
		delta = desired - origin
	end
	local distance = delta.Magnitude
	local unit = delta.Unit
	local hit = castHit(origin, desired, ignore)
	local safe = distance
	if hit then
		safe = math.max(hit - CLEARANCE, 0.4)
	end
	safe = math.max(safe, MIN_DISTANCE)
	if hit and hit - CLEARANCE < MIN_DISTANCE then
		safe = MIN_DISTANCE
	end
	local placed = clampPlayable(origin + unit * safe, root)
	local relocated = hit ~= nil or blocked(placed, ignore) or (placed - origin).Magnitude < MIN_DISTANCE - 0.2
	if usable(placed, origin, ignore) then
		return placed, relocated
	end

	local side = Vector3.new(-unit.Z, 0, unit.X)
	if side.Magnitude < 0.05 then
		side = Vector3.new(1, 0, 0)
	end
	side = side.Unit
	local candidates = {
		behindPoint(root, MIN_DISTANCE + 0.6),
		Vector3.new(0, origin.Y + 1.1, placed.Z),
		origin + side * 2.4 + Vector3.new(0, 0.8, 0) - Vector3.new(unit.X, 0, unit.Z) * MIN_DISTANCE,
		origin - side * 2.4 + Vector3.new(0, 0.8, 0) - Vector3.new(unit.X, 0, unit.Z) * MIN_DISTANCE,
		origin + Vector3.new(0, 1.8, 0) - Vector3.new(unit.X, 0, unit.Z) * MIN_DISTANCE,
		Vector3.new(math.clamp(root.Position.X * 0.25, -2.2, 2.2), origin.Y + 1.2, placed.Z),
	}
	for _, candidate in ipairs(candidates) do
		local nextPos = clampPlayable(candidate, root)
		if usable(nextPos, origin, ignore) then
			return nextPos, true
		end
	end
	local fallback = clampPlayable(behindPoint(root, MIN_DISTANCE + 1.4) + Vector3.new(0, 0.6, 0), root)
	return holdDistance(fallback, root), true
end

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 9
	player.CameraMaxZoomDistance = 14

	RunService:BindToRenderStep("SubsidenceCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = Workspace.CurrentCamera
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera or not character or not root or not root:IsA("BasePart") then
			return
		end
		if humanoid then
			camera.CameraSubject = humanoid
		end

		local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		local sprinting = humanoid ~= nil and humanoid.WalkSpeed > 18 and speed > 2
		local phase = tostring(state:GetAttribute("Phase"))
		local targetFov = if phase == "CollapseWarning" then 70 elseif sprinting then 74 else 68
		camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 7, 0, 1)

		local ignore = { character }
		local origin = root.Position + Vector3.new(0, 1.7, 0)
		local desired = camera.CFrame.Position
		if (desired - origin).Magnitude < MIN_DISTANCE then
			desired = behindPoint(root, MIN_DISTANCE + 1.1)
		end
		local safePos, relocated = placeCamera(root, desired, ignore)
		if (safePos - origin).Magnitude < MIN_DISTANCE - 0.3 then
			safePos = behindPoint(root, MIN_DISTANCE + 1.4)
			relocated = true
		end
		safePos = holdDistance(safePos, root)
		if phase == "Descent" or phase == "CollapseWarning" then
			local shake = if phase == "CollapseWarning" then 0.06 else 0.03
			local t = os.clock()
			safePos += Vector3.new(math.sin(t * 18) * shake, math.cos(t * 14) * shake * 0.5, 0)
			safePos = clampPlayable(safePos, root)
		end
		local ahead = origin + root.CFrame.LookVector * 8 + Vector3.new(0, 0.4, 0)
		if relocated or blocked(safePos, ignore) or (safePos - origin).Magnitude < MIN_DISTANCE then
			camera.CFrame = CFrame.lookAt(safePos, ahead)
		else
			camera.CFrame = CFrame.new(safePos) * (camera.CFrame - camera.CFrame.Position)
			local look = camera.CFrame.LookVector
			local toRoom = ahead - safePos
			if toRoom.Magnitude > 0.1 and look:Dot(toRoom.Unit) < 0.15 then
				camera.CFrame = CFrame.lookAt(safePos, ahead)
			end
		end
	end)

	UserInputService.MouseIconEnabled = true
end

return CameraController
