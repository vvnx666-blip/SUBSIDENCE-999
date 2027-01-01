-- Authored abandoned-office floor. Parts, not a gray box.
local WorldKit = require(script.Parent.WorldKit)
local WorldService = require(script.Parent.WorldService)

local FloorGenSystem = {}

local current: Model?

local WALL = Color3.fromRGB(176, 166, 148)
local WALL_STAIN = Color3.fromRGB(142, 128, 110)
local CARPET = Color3.fromRGB(92, 82, 72)
local CEILING = Color3.fromRGB(196, 192, 182)
local METAL = Color3.fromRGB(124, 120, 114)
local RUST = Color3.fromRGB(142, 88, 54)
local WOOD = Color3.fromRGB(128, 92, 58)
local DARK = Color3.fromRGB(48, 50, 52)

local function wall(parent: Instance, name: string, size: Vector3, cf: CFrame, stained: boolean?)
	return WorldKit.part(parent, name, size, cf, if stained then WALL_STAIN else WALL, if stained then Enum.Material.Slate else Enum.Material.Plaster)
end

local function ceilingLamp(parent: Instance, x: number, z: number, dead: boolean?)
	local fixture = WorldKit.part(parent, "Fluoro", Vector3.new(4.4, 0.18, 0.55), CFrame.new(x, 12.15, z), if dead then Color3.fromRGB(70, 72, 68) else Color3.fromRGB(236, 228, 210), Enum.Material.SmoothPlastic)
	if not dead then
		fixture:SetAttribute("Flicker", math.random() < 0.35)
		WorldKit.softGlow(parent, "FluoroGlow", Vector3.new(4.1, 0.05, 0.38), CFrame.new(x, 12.02, z), Color3.fromRGB(246, 238, 220))
		local light = WorldKit.spot(fixture, Enum.NormalId.Bottom, Color3.fromRGB(244, 232, 208), 0.62, 22, 74)
		light.Shadows = true
		WorldKit.pointLight(fixture, Color3.fromRGB(246, 236, 216), 0.28, 16)
	end
	return fixture
end

local FLOOR_TOP = 0.6

local function desk(parent: Instance, x: number, z: number, yaw: number)
	local cf = CFrame.new(x, 1.35 + FLOOR_TOP - 0.2, z) * CFrame.Angles(0, yaw, 0)
	WorldKit.part(parent, "Desk", Vector3.new(4.2, 0.18, 2.1), cf, WOOD, Enum.Material.Wood)
	WorldKit.part(parent, "DeskLeg", Vector3.new(0.18, 2.4, 1.8), cf * CFrame.new(-1.8, -1.2, 0), METAL, Enum.Material.Metal)
	WorldKit.part(parent, "DeskLeg", Vector3.new(0.18, 2.4, 1.8), cf * CFrame.new(1.8, -1.2, 0), METAL, Enum.Material.Metal)
	local mon = WorldKit.part(parent, "Monitor", Vector3.new(1.5, 1.0, 0.12), cf * CFrame.new(0, 0.7, -0.4), DARK, Enum.Material.Glass)
	if math.random() < 0.35 then
		mon.Color = Color3.fromRGB(40, 70, 62)
		mon.Material = Enum.Material.Neon
		WorldKit.pointLight(mon, Color3.fromRGB(80, 160, 130), 0.35, 6)
	end
end

local function cabinet(parent: Instance, x: number, z: number)
	WorldKit.part(parent, "Cabinet", Vector3.new(2.2, 4.4, 1.3), CFrame.new(x, 2.7, z), RUST, Enum.Material.CorrodedMetal)
	WorldKit.part(parent, "CabinetLip", Vector3.new(2.3, 0.12, 1.4), CFrame.new(x, 4.95, z), METAL, Enum.Material.Metal)
end

local function cubicle(parent: Instance, x: number, z: number)
	WorldKit.part(parent, "CubicleA", Vector3.new(5.2, 3.4, 0.16), CFrame.new(x, 2.2, z - 2.2), Color3.fromRGB(92, 96, 90), Enum.Material.Fabric)
	WorldKit.part(parent, "CubicleB", Vector3.new(0.16, 3.4, 4.4), CFrame.new(x - 2.5, 2.2, z), Color3.fromRGB(88, 92, 86), Enum.Material.Fabric)
	desk(parent, x, z, 0)
end

local function debris(parent: Instance, x: number, z: number)
	WorldKit.part(parent, "Rubble", Vector3.new(2.4, 0.7, 1.8), CFrame.new(x, 0.85, z) * CFrame.Angles(0, 0.4, 0.1), Color3.fromRGB(110, 104, 96), Enum.Material.Slate)
	WorldKit.wedge(parent, "Chunk", Vector3.new(1.4, 0.8, 1.2), CFrame.new(x + 1.1, 0.9, z - 0.6) * CFrame.Angles(0, 1.1, 0), Color3.fromRGB(96, 90, 84), Enum.Material.Concrete)
	WorldKit.part(parent, "Rebar", Vector3.new(0.12, 0.12, 2.6), CFrame.new(x - 0.4, 1.1, z) * CFrame.Angles(0.3, 0.8, 0), Color3.fromRGB(70, 48, 36), Enum.Material.CorrodedMetal)
end

local function glassShard(parent: Instance, x: number, z: number)
	local shard = WorldKit.part(parent, "Glass", Vector3.new(1.6, 0.08, 1.1), CFrame.new(x, 0.66, z) * CFrame.Angles(0, math.random(), 0), Color3.fromRGB(170, 190, 190), Enum.Material.Glass, {
		Transparency = 0.35,
		CanCollide = false,
	})
	shard:SetAttribute("Glass", true)
	return shard
end

function FloorGenSystem.clear()
	if current then
		current:Destroy()
		current = nil
	end
	WorldService.setSealVisible(true)
end

function FloorGenSystem.current(): Model?
	return current
end

function FloorGenSystem.build(floorIndex: number): Model
	FloorGenSystem.clear()
	WorldService.setSealVisible(false)

	local floor = Instance.new("Model")
	floor.Name = "Floor_" .. tostring(floorIndex)
	floor.Parent = WorldService.folder()
	current = floor

	-- Footprint: X -32..40, Z 2..98
	-- Top sits at Y 0.6, matching the elevator floor so the doorway is walkable.
	WorldKit.part(floor, "Carpet", Vector3.new(74, 0.4, 98), CFrame.new(4, 0.4, 50), CARPET, Enum.Material.Carpet)
	WorldKit.part(floor, "CarpetWear", Vector3.new(10, 0.04, 72), CFrame.new(4, 0.62, 50), Color3.fromRGB(74, 66, 56), Enum.Material.Mud, { CanCollide = false, Transparency = 0.42 })
	WorldKit.part(floor, "CarpetPatch", Vector3.new(8, 0.03, 6), CFrame.new(-16, 0.63, 28), Color3.fromRGB(68, 60, 50), Enum.Material.Mud, { CanCollide = false, Transparency = 0.4 })
	WorldKit.part(floor, "CarpetPatch", Vector3.new(7, 0.03, 5), CFrame.new(22, 0.63, 58), Color3.fromRGB(64, 58, 48), Enum.Material.Ground, { CanCollide = false, Transparency = 0.45 })
	WorldKit.part(floor, "Threshold", Vector3.new(12, 0.4, 4.2), CFrame.new(0, 0.4, 0.4), Color3.fromRGB(88, 90, 92), Enum.Material.DiamondPlate)
	WorldKit.part(floor, "Ceil", Vector3.new(74, 0.4, 98), CFrame.new(4, 13.0, 50), CEILING, Enum.Material.Limestone)

	-- Outer shell
	wall(floor, "West", Vector3.new(1, 13, 98), CFrame.new(-33, 6.5, 50), true)
	wall(floor, "East", Vector3.new(1, 13, 98), CFrame.new(41, 6.5, 50))
	wall(floor, "North", Vector3.new(74, 13, 1), CFrame.new(4, 6.5, 99), true)
	-- South wall gap is wide enough to see both door leaves parked beside the opening.
	wall(floor, "SouthL", Vector3.new(19.5, 13, 1), CFrame.new(-23.25, 6.5, 1.6))
	wall(floor, "SouthR", Vector3.new(27.5, 13, 1), CFrame.new(27.25, 6.5, 1.6), true)

	-- Vestibule
	wall(floor, "VestL", Vector3.new(1, 13, 14), CFrame.new(-13.2, 6.5, 9))
	wall(floor, "VestR", Vector3.new(1, 13, 14), CFrame.new(13.2, 6.5, 9), true)
	local exitSign = WorldKit.part(floor, "ExitSign", Vector3.new(2.6, 0.7, 0.12), CFrame.new(0, 10.2, 15.4), Color3.fromRGB(86, 80, 70), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.18 })
	local exitGui = WorldKit.surfaceText(exitSign, Enum.NormalId.Front, "EXIT", Color3.fromRGB(246, 236, 214), Color3.fromRGB(92, 86, 74))
	local exitLabel = exitGui:FindFirstChildOfClass("TextLabel")
	if exitLabel then
		exitLabel.BackgroundTransparency = 0.48
	end
	WorldKit.softGlow(floor, "ExitGlow", Vector3.new(2.8, 0.08, 0.16), CFrame.new(0, 10.2, 15.28), Color3.fromRGB(246, 236, 214))
	ceilingLamp(floor, 0, 8, false)

	-- Main corridor Z 16-72, X -5..5, walls
	wall(floor, "CorrL", Vector3.new(1, 13, 56), CFrame.new(-5.5, 6.5, 44))
	wall(floor, "CorrR", Vector3.new(1, 13, 56), CFrame.new(5.5, 6.5, 44), true)
	-- Door gaps in corridor walls
	-- We'll leave openings by overlaying darker frames rather than boolean cuts: punch by not covering gaps.
	-- Simpler readable layout: corridor walls have gaps created as separate segments.
	floor.CorrL:Destroy()
	floor.CorrR:Destroy()
	wall(floor, "CorrL1", Vector3.new(1, 13, 16), CFrame.new(-5.5, 6.5, 24))
	wall(floor, "CorrL2", Vector3.new(1, 13, 16), CFrame.new(-5.5, 6.5, 52), true)
	wall(floor, "CorrL3", Vector3.new(1, 13, 10), CFrame.new(-5.5, 6.5, 70))
	wall(floor, "CorrR1", Vector3.new(1, 13, 14), CFrame.new(5.5, 6.5, 23), true)
	wall(floor, "CorrR2", Vector3.new(1, 13, 14), CFrame.new(5.5, 6.5, 50))
	wall(floor, "CorrR3", Vector3.new(1, 13, 12), CFrame.new(5.5, 6.5, 69), true)

	ceilingLamp(floor, 0, 22, false)
	ceilingLamp(floor, 0, 38, false)
	ceilingLamp(floor, 0, 54, false)
	ceilingLamp(floor, 0, 68, false)

	-- Break room west, Z 18-40
	wall(floor, "BreakN", Vector3.new(26, 13, 1), CFrame.new(-19, 6.5, 40.5))
	wall(floor, "BreakS", Vector3.new(26, 13, 1), CFrame.new(-19, 6.5, 17.5), true)
	WorldKit.part(floor, "Counter", Vector3.new(8, 2.2, 1.6), CFrame.new(-24, 1.6, 28), Color3.fromRGB(78, 80, 76), Enum.Material.Marble)
	WorldKit.part(floor, "Fridge", Vector3.new(2.2, 5.2, 2.2), CFrame.new(-29, 3.1, 22), Color3.fromRGB(150, 154, 150), Enum.Material.Metal)
	WorldKit.part(floor, "Table", Vector3.new(4, 0.2, 4), CFrame.new(-16, 2.0, 30), WOOD, Enum.Material.Wood)
	cabinet(floor, -28, 36)
	ceilingLamp(floor, -18, 28, false)
	glassShard(floor, -14, 24)

	-- Storage west, Z 44-70
	wall(floor, "StoreN", Vector3.new(26, 13, 1), CFrame.new(-19, 6.5, 70.5), true)
	wall(floor, "StoreS", Vector3.new(26, 13, 1), CFrame.new(-19, 6.5, 43.5))
	cabinet(floor, -28, 50)
	cabinet(floor, -28, 56)
	cabinet(floor, -28, 62)
	WorldKit.part(floor, "Shelf", Vector3.new(8, 5, 1.2), CFrame.new(-18, 3.0, 68), METAL, Enum.Material.Metal)
	ceilingLamp(floor, -18, 56, false)
	debris(floor, -12, 60)

	-- Cubicle farm east, Z 18-46
	wall(floor, "CubeN", Vector3.new(34, 13, 1), CFrame.new(23, 6.5, 46.5))
	wall(floor, "CubeS", Vector3.new(34, 13, 1), CFrame.new(23, 6.5, 17.5), true)
	cubicle(floor, 14, 26)
	cubicle(floor, 22, 26)
	cubicle(floor, 30, 26)
	cubicle(floor, 14, 36)
	cubicle(floor, 22, 36)
	cubicle(floor, 30, 36)
	ceilingLamp(floor, 16, 30, false)
	ceilingLamp(floor, 30, 30, false)
	glassShard(floor, 18, 20)

	-- Manager office east, Z 50-70
	wall(floor, "MgrN", Vector3.new(22, 13, 1), CFrame.new(17, 6.5, 70.5), true)
	wall(floor, "MgrS", Vector3.new(22, 13, 1), CFrame.new(17, 6.5, 49.5))
	wall(floor, "MgrE", Vector3.new(1, 13, 21), CFrame.new(28, 6.5, 60))
	desk(floor, 16, 62, math.pi)
	cabinet(floor, 24, 66)
	WorldKit.part(floor, "Sofa", Vector3.new(5, 1.4, 2), CFrame.new(12, 1.3, 54), Color3.fromRGB(62, 48, 44), Enum.Material.Fabric)
	ceilingLamp(floor, 16, 60, false)

	-- Server room north
	wall(floor, "SrvS", Vector3.new(28, 13, 1), CFrame.new(2, 6.5, 74))
	-- gap into server from corridor: destroy a piece by leaving opening at X -3..3 — wall is full, add a dark door frame and a non-colliding opening by splitting.
	floor.SrvS:Destroy()
	wall(floor, "SrvSL", Vector3.new(10, 13, 1), CFrame.new(-8, 6.5, 74), true)
	wall(floor, "SrvSR", Vector3.new(12, 13, 1), CFrame.new(10, 6.5, 74))
	for i = 0, 3 do
		local rack = WorldKit.part(floor, "Rack", Vector3.new(2, 7, 3.2), CFrame.new(-8 + i * 4.2, 4.0, 88), Color3.fromRGB(24, 26, 28), Enum.Material.Metal)
		local led = WorldKit.part(floor, "Led", Vector3.new(0.2, 0.2, 0.2), CFrame.new(-8 + i * 4.2, 6.8, 86.3), Color3.fromRGB(40, 200, 90), Enum.Material.Neon, { CanCollide = false })
		WorldKit.pointLight(led, Color3.fromRGB(40, 180, 90), 0.4, 6)
		rack:SetAttribute("Rack", true)
	end
	ceilingLamp(floor, 0, 86, false)
	local threatNest = WorldKit.part(floor, "ThreatNest", Vector3.new(2, 0.2, 2), CFrame.new(8, 0.7, 92), Color3.fromRGB(20, 8, 8), Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false })
	threatNest:SetAttribute("ThreatNest", true)

	-- Collapsed annex
	wall(floor, "AnnexW", Vector3.new(1, 13, 26), CFrame.new(28.5, 6.5, 84), true)
	debris(floor, 34, 80)
	debris(floor, 36, 90)
	debris(floor, 32, 94)
	local column = WorldKit.part(floor, "SupportColumn", Vector3.new(2.2, 12.4, 2.2), CFrame.new(34, 6.3, 86), Color3.fromRGB(120, 112, 100), Enum.Material.Concrete)
	column:SetAttribute("SupportColumn", true)
	column:SetAttribute("Broken", false)
	local columnLabel = WorldKit.billboard(column, "Support column", Color3.fromRGB(255, 170, 90), Vector2.new(3.2, 0.9))
	columnLabel.MaxDistance = 12
	columnLabel:SetAttribute("UsePrompt", true)
	WorldKit.pointLight(column, Color3.fromRGB(180, 90, 40), 0.45, 10)
	ceilingLamp(floor, 34, 86, false)

	-- Ceiling holes / hanging tiles
	WorldKit.part(floor, "HangTile", Vector3.new(3.2, 0.12, 2.4), CFrame.new(0, 11.2, 40) * CFrame.Angles(0.4, 0.2, 0.1), CEILING, Enum.Material.Concrete)
	WorldKit.wedge(floor, "FallenTile", Vector3.new(2.4, 0.15, 2.2), CFrame.new(2, 0.7, 42), CEILING, Enum.Material.Concrete)

	-- Loot markers
	local markers = {
		{ id = "binder", x = 14, z = 26 },
		{ id = "copper", x = -24, z = 32 },
		{ id = "water", x = -20, z = 58 },
		{ id = "toolbox", x = -14, z = 64 },
		{ id = "blade", x = -4, z = 90 },
		{ id = "drive", x = 8, z = 92 },
		{ id = "battery", x = 16, z = 64 },
		{ id = "medkit", x = -18, z = 22 },
		{ id = "binder", x = 30, z = 38 },
		{ id = "copper", x = 34, z = 92 },
	}
	-- Deeper open floors swap a few high-value spots.
	if floorIndex >= 2 then
		markers[5].id = "drive"
		markers[7].id = "blade"
	end
	if floorIndex >= 3 then
		markers[2].id = "battery"
		table.insert(markers, { id = "toolbox", x = 22, z = 58 })
	end

	local folder = Instance.new("Folder")
	folder.Name = "LootMarkers"
	folder.Parent = floor
	for i, marker in ipairs(markers) do
		local m = WorldKit.part(folder, "M" .. i, Vector3.new(0.4, 0.4, 0.4), CFrame.new(marker.x, 1.5, marker.z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {
			Transparency = 1,
			CanCollide = false,
		})
		m:SetAttribute("ItemId", marker.id)
	end

	-- Emergency reds, off until collapse
	for _, pos in ipairs({ Vector3.new(0, 11.5, 12), Vector3.new(0, 11.5, 48), Vector3.new(20, 11.5, 32) }) do
		local bulb = WorldKit.part(floor, "Emergency", Vector3.new(0.4, 0.4, 0.4), CFrame.new(pos), Color3.fromRGB(80, 28, 12), Enum.Material.Neon, { CanCollide = false })
		local light = WorldKit.pointLight(bulb, Color3.fromRGB(255, 118, 42), 0, 16)
		light.Enabled = false
		bulb:SetAttribute("Emergency", true)
	end

	-- Wear, trim, and ceiling services so the floor reads as a finished interior.
	for _, z in ipairs({ 12, 28, 44, 60, 76, 90 }) do
		WorldKit.part(floor, "CableTray", Vector3.new(1.2, 0.18, 14), CFrame.new(0, 12.2, z), Color3.fromRGB(62, 64, 66), Enum.Material.Metal)
		WorldKit.part(floor, "BaseL", Vector3.new(0.18, 0.45, 12), CFrame.new(-4.9, 0.82, z), Color3.fromRGB(48, 44, 40), Enum.Material.Wood)
		WorldKit.part(floor, "BaseR", Vector3.new(0.18, 0.45, 12), CFrame.new(4.9, 0.82, z), Color3.fromRGB(48, 44, 40), Enum.Material.Wood)
	end
	for i = 1, 8 do
		local stain = WorldKit.part(floor, "Stain", Vector3.new(2.4, 0.05, 1.6), CFrame.new(-8 + i * 3, 0.64, 18 + i * 7), Color3.fromRGB(42, 40, 36), Enum.Material.Mud, { CanCollide = false })
		stain.Transparency = 0.35
	end
	WorldKit.part(floor, "Pipe", Vector3.new(0.28, 0.28, 40), CFrame.new(-4.6, 11.6, 40), Color3.fromRGB(88, 62, 42), Enum.Material.CorrodedMetal)
	WorldKit.part(floor, "Pipe", Vector3.new(0.22, 0.22, 36), CFrame.new(4.6, 11.4, 42), Color3.fromRGB(70, 74, 76), Enum.Material.Metal)
	for _, x in ipairs({ -22, -14, 18, 26 }) do
		WorldKit.part(floor, "Paper", Vector3.new(1.1, 0.04, 0.8), CFrame.new(x, 0.66, 32) * CFrame.Angles(0, x, 0), Color3.fromRGB(196, 190, 170), Enum.Material.Cardboard, { CanCollide = false })
	end
	local crateA = WorldKit.part(floor, "CrateDress", Vector3.new(2.2, 1.8, 1.8), CFrame.new(-26, 1.5, 48), Color3.fromRGB(112, 86, 52), Enum.Material.Wood)
	WorldKit.part(floor, "CrateBand", Vector3.new(2.3, 0.12, 1.9), crateA.CFrame * CFrame.new(0, 0.4, 0), Color3.fromRGB(70, 74, 78), Enum.Material.Metal)
	WorldKit.part(floor, "CrateDress", Vector3.new(2.0, 1.6, 1.6), CFrame.new(36, 1.4, 78), Color3.fromRGB(104, 80, 48), Enum.Material.Wood)

	-- Local fill so rooms stay readable. Global lighting mood is unchanged.
	for _, pos in ipairs({ Vector3.new(0, 8, 10), Vector3.new(0, 8, 36), Vector3.new(0, 8, 60), Vector3.new(22, 8, 32), Vector3.new(-18, 8, 30), Vector3.new(16, 8, 60) }) do
		local fill = WorldKit.part(floor, "RoomFill", Vector3.new(0.4, 0.4, 0.4), CFrame.new(pos), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
			Transparency = 1,
			CanCollide = false,
		})
		local light = WorldKit.pointLight(fill, Color3.fromRGB(240, 230, 212), 0.28, 18)
		light.Shadows = false
	end
	for _, pos in ipairs({ Vector3.new(0, 6.2, 18), Vector3.new(0, 6.2, 46) }) do
		local sparkAnchor = WorldKit.part(floor, "SparkAnchor", Vector3.new(4.5, 2.2, 5), CFrame.new(pos), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
			Transparency = 1,
			CanCollide = false,
		})
		WorldKit.sparks(sparkAnchor, 3)
	end

	local dressed, dressErr = pcall(function()
		require(script.Parent.SetDress).floor(floor)
	end)
	if not dressed then
		warn("[SUBSIDENCE 999] floor dress failed: ", dressErr)
	end

	local floorSign = floor:FindFirstChild("FloorSign", true)
	if floorSign then
		local gui = floorSign:FindFirstChildOfClass("SurfaceGui")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if label then
			label.Text = string.format("Office Floor  %02d", floorIndex)
			label.AutoLocalize = true
		end
	end

	floor:SetAttribute("FloorIndex", floorIndex)
	return floor
end

function FloorGenSystem.setEmergency(on: boolean)
	if not current then
		return
	end
	for _, inst in ipairs(current:GetDescendants()) do
		if inst:IsA("BasePart") and inst:GetAttribute("Emergency") == true then
			inst.Color = if on then Color3.fromRGB(255, 118, 42) else Color3.fromRGB(80, 28, 12)
			local light = inst:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = on
				light.Brightness = if on then 0.85 else 0
				light.Color = Color3.fromRGB(255, 118, 42)
			end
		end
	end
end

function FloorGenSystem.breakColumn()
	if not current then
		return
	end
	local column = current:FindFirstChild("SupportColumn")
	if column and column:IsA("BasePart") and column:GetAttribute("Broken") ~= true then
		column:SetAttribute("Broken", true)
		column.Size = Vector3.new(2.2, 3.2, 2.2)
		column.CFrame = CFrame.new(34, 1.7, 86)
		column.Color = Color3.fromRGB(90, 82, 74)
		debris(current, 34, 84)
		local snd = WorldKit.sound(column, "rbxasset://sounds/collide.wav", 1, false, 0.6)
		snd:Play()
	end
end

return FloorGenSystem
