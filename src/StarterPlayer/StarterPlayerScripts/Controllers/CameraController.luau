local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local CLEARANCE = 0.85
local SKIN = 0.7
local CABIN_MIN = 3.2
local OPEN_MIN = 6.0

local firstPerson = false
local yaw = 0
local pitch = 0

local SKIN_DIRS = {
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
}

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
	if part.Transparency >= 0.98 then
		return false
	end
	local name = part.Name
	if name == "CorrPanel" or name == "WainscotL" or name == "WainscotR" or name == "Floor" or name == "Ceiling" or name == "Ceil" or name == "Carpet" then
		return true
	end
	if string.sub(name, 1, 4) == "Door" or name == "Header" or name == "Sill" or name == "FrameL" or name == "FrameR" then
		return true
	end
	if part.CanCollide == false then
		return false
	end
	local size = part.Size
	local longest = math.max(size.X, size.Y, size.Z)
	return longest >= 0.8
end

local function castHit(origin: Vector3, target: Vector3, ignore: { Instance }): number?
	local delta = target - origin
	local distance = delta.Magnitude
	if distance < 0.04 then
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
		return Workspace:Spherecast(origin, 0.32, direction, params)
	end)
	if ok then
		consider(sphereHit)
	end
	consider(Workspace:Raycast(origin, direction, params))
	return nearest
end

local function blocked(position: Vector3, ignore: { Instance }): boolean
	local parts = Workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(1.1, 1.1, 1.1), overlapParams(ignore))
	for _, part in ipairs(parts) do
		if part:IsA("BasePart") and isCameraBlocker(part) then
			return true
		end
	end
	return false
end

local function insideCabin(position: Vector3): boolean
	return position.X > -6.4
		and position.X < 6.4
		and position.Z > -15.2
		and position.Z < -1.15
		and position.Y > -0.5
		and position.Y < 11
end

local function inLobby(position: Vector3): boolean
	return position.Z < -16.5 and position.Z > -52.2 and math.abs(position.X) < 28.2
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
	local host = root.Position
	if insideCabin(host) then
		return Vector3.new(
			math.clamp(position.X, -6.05, 6.05),
			math.clamp(position.Y, 1.45, 10.35),
			math.clamp(position.Z, -14.35, -1.55)
		)
	end
	if host.Z <= -1.15 and host.Z >= -16.55 and math.abs(host.X) < 8 then
		return Vector3.new(
			math.clamp(position.X, -6.05, 6.05),
			math.clamp(position.Y, 1.45, 10.35),
			math.clamp(position.Z, -16.05, -1.55)
		)
	end
	if inLobby(host) then
		return Vector3.new(
			math.clamp(position.X, -26.6, 26.6),
			math.clamp(position.Y, 0.85, 15.15),
			math.clamp(position.Z, -50.65, -17.45)
		)
	end
	if host.Z >= -1.0 and host.Z < 2.4 and math.abs(host.X) < 7.2 then
		return Vector3.new(
			math.clamp(position.X, -6.2, 6.2),
			math.clamp(position.Y, 1.45, 11.9),
			math.clamp(position.Z, 0.55, 15.2)
		)
	end
	local x = position.X
	local z = position.Z
	if inCorridor(root) then
		x = math.clamp(x, -4.25, 4.25)
		z = math.clamp(z, 2.95, 72.0)
	elseif host.Z < 16 then
		x = math.clamp(x, -11.85, 11.85)
		z = math.clamp(z, 2.95, 15.2)
	else
		x = math.clamp(x, -31.55, 39.55)
		z = math.clamp(z, 2.95, 97.55)
	end
	return Vector3.new(x, math.clamp(position.Y, 1.45, 11.95), z)
end

local function shortenToWall(origin: Vector3, desired: Vector3, ignore: { Instance }): Vector3
	local hit = castHit(origin, desired, ignore)
	if not hit then
		return desired
	end
	local delta = desired - origin
	local distance = delta.Magnitude
	if distance < 0.04 then
		return origin
	end
	local safe = math.max(hit - CLEARANCE, 0.2)
	return origin + delta.Unit * math.min(safe, distance)
end

local function clearSkin(position: Vector3, ignore: { Instance }): Vector3
	local pos = position
	local params = cameraParams(ignore)
	for _ = 1, 3 do
		local moved = false
		for _, dir in ipairs(SKIN_DIRS) do
			local hit = Workspace:Raycast(pos, dir * SKIN, params)
			if hit and hit.Instance and hit.Instance:IsA("BasePart") and isCameraBlocker(hit.Instance) then
				local push = SKIN - hit.Distance + 0.04
				if push > 0 then
					pos -= dir * push
					moved = true
				end
			end
		end
		if not moved then
			break
		end
	end
	return pos
end

local function pullOut(position: Vector3, root: BasePart, ignore: { Instance }): Vector3
	local head = root.Position + Vector3.new(0, 1.5, 0)
	local pos = clampToRoom(position, root)
	pos = shortenToWall(head, pos, ignore)
	pos = clampToRoom(pos, root)
	pos = clearSkin(pos, ignore)
	pos = clampToRoom(pos, root)
	if not blocked(pos, ignore) then
		return pos
	end
	for step = 1, 12 do
		local alpha = step / 12
		local candidate = clampToRoom(pos:Lerp(head, alpha), root)
		candidate = shortenToWall(head, candidate, ignore)
		candidate = clearSkin(candidate, ignore)
		candidate = clampToRoom(candidate, root)
		if not blocked(candidate, ignore) then
			return candidate
		end
	end
	local fallback = clearSkin(clampToRoom(head, root), ignore)
	return clampToRoom(fallback, root)
end

local function placeThird(root: BasePart, desired: Vector3, ignore: { Instance }): Vector3
	local head = root.Position + Vector3.new(0, 1.55, 0)
	local floorMin = if insideCabin(root.Position) then CABIN_MIN else OPEN_MIN
	if (desired - head).Magnitude < 0.4 then
		desired = behindPoint(root, floorMin + 1.0)
	end
	local placed = pullOut(desired, root, ignore)
	if (placed - head).Magnitude >= 2.0 and not blocked(placed, ignore) then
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
		behindPoint(root, floorMin * 0.7),
		root.Position - flat * 2.6 + side * 1.4 + Vector3.new(0, 2.3, 0),
		root.Position - flat * 2.6 - side * 1.4 + Vector3.new(0, 2.3, 0),
		root.Position - flat * 2.2 + Vector3.new(0, 3.0, 0),
	}
	local best = placed
	local bestDist = (placed - head).Magnitude
	for _, candidate in ipairs(candidates) do
		local nextPos = pullOut(candidate, root, ignore)
		local dist = (nextPos - head).Magnitude
		if not blocked(nextPos, ignore) and dist > bestDist then
			best = nextPos
			bestDist = dist
		end
	end
	return best
end

local function setLocalHidden(character: Model, hidden: boolean)
	for _, inst in ipairs(character:GetDescendants()) do
		if inst:IsA("BasePart") or inst:IsA("Decal") then
			inst.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function menuOpen(player: Player): boolean
	local gui = player:FindFirstChild("PlayerGui")
	local hud = gui and gui:FindFirstChild("SubsidenceHud")
	if not hud then
		return false
	end
	for _, name in ipairs({ "Room", "Shop", "Overlay" }) do
		local frame = hud:FindFirstChild(name)
		if frame and frame:IsA("GuiObject") and frame.Visible then
			return true
		end
	end
	return false
end

function CameraController.toggle()
	firstPerson = not firstPerson
	local camera = Workspace.CurrentCamera
	if camera then
		local look = camera.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = math.asin(math.clamp(look.Y, -0.95, 0.95))
		if not firstPerson then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	UserInputService.MouseBehavior = if firstPerson then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
end

function CameraController.start()
	local player = Players.LocalPlayer
	local state = ReplicatedStorage:WaitForChild("RunState")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 4
	player.CameraMaxZoomDistance = 14

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.V then
			CameraController.toggle()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not firstPerson then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			yaw -= input.Delta.X * 0.005
			pitch = math.clamp(pitch - input.Delta.Y * 0.005, -1.2, 1.2)
		end
	end)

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
		setLocalHidden(character, firstPerson)

		local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		local sprinting = humanoid ~= nil and humanoid.WalkSpeed > 18 and speed > 2
		local phase = tostring(state:GetAttribute("Phase"))
		local targetFov = if phase == "CollapseWarning" then 70 elseif sprinting then 74 else 68
		camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(dt * 7, 0, 1)

		local ignore = { character }
		local headPart = character:FindFirstChild("Head")
		local head = if headPart and headPart:IsA("BasePart") then headPart.Position else root.Position + Vector3.new(0, 1.5, 0)

		if firstPerson then
			camera.CameraType = Enum.CameraType.Scriptable
			UserInputService.MouseBehavior = if menuOpen(player) then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
			local eye = pullOut(head, root, ignore)
			local look = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
			local ahead = eye + look.LookVector * 1.2
			local hit = castHit(eye, ahead, ignore)
			if hit and hit < SKIN then
				eye = pullOut(eye - look.LookVector * (SKIN - hit + 0.05), root, ignore)
			end
			camera.CFrame = CFrame.new(eye) * look
			return
		end

		camera.CameraType = Enum.CameraType.Custom
		local desired = camera.CFrame.Position
		local safePos = placeThird(root, desired, ignore)
		if phase == "Descent" or phase == "CollapseWarning" then
			local shake = if phase == "CollapseWarning" then 0.04 else 0.02
			local t = os.clock()
			safePos += Vector3.new(math.sin(t * 18) * shake, math.cos(t * 14) * shake * 0.35, 0)
			safePos = pullOut(safePos, root, ignore)
		end
		safePos = pullOut(safePos, root, ignore)
		local ahead = head + root.CFrame.LookVector * 7
		if (safePos - desired).Magnitude > 0.35 or blocked(safePos, ignore) then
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
