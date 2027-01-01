local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local CLEARANCE = 0.85
local CABIN_MIN = 3.4
local OPEN_MIN = 6.2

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
	if part.CanCollide == false then
		return false
	end
	local size = part.Size
	local longest = math.max(size.X, size.Y, size.Z)
	return longest >= 1.2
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
		return Workspace:Spherecast(origin, 0.35, direction, params)
	end)
	if ok then
		consider(sphereHit)
	end
	consider(Workspace:Raycast(origin, direction, params))
	return nearest
end

local function blocked(position: Vector3, ignore: { Instance }): boolean
	local parts = Workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(1.05, 1.05, 1.05), overlapParams(ignore))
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

local function inLobby(position: Vector3): boolean
	return position.Z < -13.2 and position.Z > -52.5 and math.abs(position.X) < 28.5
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
	return root.Position - flat.Unit * distance + Vector3.new(0, 2.15, 0)
end

local function clampToRoom(position: Vector3, root: BasePart): Vector3
	if insideCabin(root.Position) then
		return Vector3.new(
			math.clamp(position.X, -6.05, 6.05),
			math.clamp(position.Y, 1.8, 10.1),
			math.clamp(position.Z, -14.85, -1.55)
		)
	end
	if inLobby(root.Position) then
		return Vector3.new(
			math.clamp(position.X, -26.6, 26.6),
			math.clamp(position.Y, 1.7, 15.1),
			math.clamp(position.Z, -50.7, -16.7)
		)
	end
	local x = position.X
	local z = position.Z
	if inCorridor(root) then
		x = math.clamp(x, -4.55, 4.55)
		z = math.clamp(z, 2.4, 72.5)
	elseif root.Position.Z < 16 then
		x = math.clamp(x, -12.2, 12.2)
		z = math.clamp(z, -0.4, 15.4)
	else
		x = math.clamp(x, -31.4, 39.4)
		z = math.clamp(z, 2.4, 97.2)
	end
	return Vector3.new(x, math.clamp(position.Y, 2.2, 11.4), z)
end

local function minDistance(root: BasePart): number
	if insideCabin(root.Position) then
		return CABIN_MIN
	end
	return OPEN_MIN
end

local function shortenToWall(origin: Vector3, desired: Vector3, ignore: { Instance }): Vector3
	local hit = castHit(origin, desired, ignore)
	if not hit then
		return desired
	end
	local delta = desired - origin
	local distance = delta.Magnitude
	if distance < 0.05 then
		return desired
	end
	local safe = math.max(hit - CLEARANCE, 1.5)
	return origin + delta.Unit * math.min(safe, distance)
end

local function usable(position: Vector3, root: BasePart, ignore: { Instance }): boolean
	local room = clampToRoom(position, root)
	if (room - position).Magnitude > 0.05 then
		return false
	end
	return not blocked(position, ignore)
end

local function placeCamera(root: BasePart, desired: Vector3, ignore: { Instance }): Vector3
	local origin = root.Position + Vector3.new(0, 1.55, 0)
	local floorMin = minDistance(root)
	if (desired - origin).Magnitude < 0.4 then
		desired = behindPoint(root, floorMin + 1.2)
	end
	local pulled = shortenToWall(origin, desired, ignore)
	local placed = clampToRoom(pulled, root)
	placed = shortenToWall(origin, placed, ignore)
	placed = clampToRoom(placed, root)
	if usable(placed, root, ignore) and (placed - origin).Magnitude >= 2.2 then
		return placed
	end

	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	local side = Vector3.new(-flat.Z, 0, flat.X)
	local candidates = {
		behindPoint(root, floorMin),
		behindPoint(root, floorMin * 0.72),
		root.Position - flat * (floorMin * 0.55) + side * 1.6 + Vector3.new(0, 2.4, 0),
		root.Position - flat * (floorMin * 0.55) - side * 1.6 + Vector3.new(0, 2.4, 0),
		root.Position - flat * 2.8 + Vector3.new(0, 3.1, 0),
		root.Position + Vector3.new(0, 3.4, 0) - flat * 3.2,
	}
	local best: Vector3? = nil
	local bestDist = -1
	for _, candidate in ipairs(candidates) do
		local nextPos = clampToRoom(shortenToWall(origin, candidate, ignore), root)
		nextPos = clampToRoom(nextPos, root)
		local dist = (nextPos - origin).Magnitude
		if usable(nextPos, root, ignore) and dist > bestDist and dist >= 2.2 then
			best = nextPos
			bestDist = dist
		end
	end
	if best then
		return best
	end
	local fallback = clampToRoom(behindPoint(root, math.max(2.6, floorMin * 0.5)), root)
	fallback = clampToRoom(shortenToWall(origin, fallback, ignore), root)
	if blocked(fallback, ignore) then
		fallback = clampToRoom(root.Position + Vector3.new(0, 3.2, 0) - flat * 2.4, root)
	end
	return fallback
end

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 4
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
		local desired = camera.CFrame.Position
		local safePos = placeCamera(root, desired, ignore)
		if phase == "Descent" or phase == "CollapseWarning" then
			local shake = if phase == "CollapseWarning" then 0.05 else 0.025
			local t = os.clock()
			safePos += Vector3.new(math.sin(t * 18) * shake, math.cos(t * 14) * shake * 0.4, 0)
			safePos = clampToRoom(safePos, root)
			safePos = placeCamera(root, safePos, ignore)
		end
		local origin = root.Position + Vector3.new(0, 1.6, 0)
		local ahead = origin + root.CFrame.LookVector * 7
		if (safePos - desired).Magnitude > 1.2 or blocked(safePos, ignore) then
			camera.CFrame = CFrame.lookAt(safePos, ahead)
		else
			camera.CFrame = CFrame.new(safePos) * (camera.CFrame - camera.CFrame.Position)
			local look = camera.CFrame.LookVector
			local toRoom = ahead - safePos
			if toRoom.Magnitude > 0.1 and look:Dot(toRoom.Unit) < 0.05 then
				camera.CFrame = CFrame.lookAt(safePos, ahead)
			end
		end
	end)
end

return CameraController
