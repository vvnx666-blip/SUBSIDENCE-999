-- Authored dressing for the lobby, freight cab, and office floor.
-- Parts and built-in Roblox materials only. No runtime MeshParts and no uploaded texture ids.
local WorldKit = require(script.Parent.WorldKit)

local SetDress = {}

local function trim(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
	return WorldKit.part(parent, name, size, cf, color, material, { CanCollide = false })
end

local function weldTo(anchor: BasePart, piece: BasePart)
	piece.Anchored = false
	piece.Massless = true
	piece.CanCollide = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = piece
	weld.Parent = piece
end

function SetDress.lobby(lobby: Model)
	for x = -24, 24, 6 do
		trim(lobby, "CeilRib", Vector3.new(0.18, 0.22, 34), CFrame.new(x, 15.7, -34), Color3.fromRGB(78, 76, 72), Enum.Material.Metal)
	end
	for z = -48, -20, 6 do
		trim(lobby, "CeilRib", Vector3.new(52, 0.22, 0.18), CFrame.new(0, 15.7, z), Color3.fromRGB(78, 76, 72), Enum.Material.Metal)
	end
	for x = -21, 21, 6 do
		for z = -45, -23, 6 do
			trim(lobby, "CeilTile", Vector3.new(5.4, 0.08, 5.4), CFrame.new(x, 15.55, z), Color3.fromRGB(158, 152, 140), Enum.Material.Limestone)
		end
	end

	for _, x in ipairs({ -27.3, 27.3 }) do
		for z = -48, -22, 8 do
			trim(lobby, "WallPanel", Vector3.new(0.12, 8, 7.2), CFrame.new(x, 6.2, z), Color3.fromRGB(112, 102, 90), Enum.Material.Plaster)
		end
		trim(lobby, "Baseboard", Vector3.new(0.2, 0.45, 34), CFrame.new(x, 0.28, -34), Color3.fromRGB(62, 52, 44), Enum.Material.Wood)
		trim(lobby, "Wainscot", Vector3.new(0.14, 2.2, 32), CFrame.new(x, 1.4, -34), Color3.fromRGB(92, 74, 56), Enum.Material.WoodPlanks)
	end
	trim(lobby, "BackBase", Vector3.new(54, 0.45, 0.2), CFrame.new(0, 0.28, -51.3), Color3.fromRGB(62, 52, 44), Enum.Material.Wood)

	for _, x in ipairs({ -18, 18 }) do
		WorldKit.part(lobby, "Column", Vector3.new(1.6, 15.5, 1.6), CFrame.new(x, 7.8, -28), Color3.fromRGB(124, 118, 108), Enum.Material.Concrete)
		trim(lobby, "ColumnBand", Vector3.new(1.8, 0.3, 1.8), CFrame.new(x, 2.2, -28), Color3.fromRGB(92, 64, 42), Enum.Material.CorrodedMetal)
	end

	trim(lobby, "CableTray", Vector3.new(0.7, 0.16, 28), CFrame.new(-8, 14.6, -34), Color3.fromRGB(70, 72, 74), Enum.Material.Metal)
	trim(lobby, "Pipe", Vector3.new(0.28, 0.28, 26), CFrame.new(8.5, 14.4, -34), Color3.fromRGB(112, 74, 48), Enum.Material.CorrodedMetal)
	for _, z in ipairs({ -46, -38, -30, -22 }) do
		trim(lobby, "CableDrop", Vector3.new(0.08, 1.4, 0.08), CFrame.new(-8, 13.8, z), Color3.fromRGB(28, 28, 30), Enum.Material.SmoothPlastic)
	end

	WorldKit.part(lobby, "DeskReturn", Vector3.new(2.2, 2.4, 4.5), CFrame.new(-9.2, 1.2, -32.2), Color3.fromRGB(92, 68, 46), Enum.Material.Wood)
	trim(lobby, "DeskLip", Vector3.new(10.6, 0.08, 0.12), CFrame.new(-14, 2.62, -28.7), Color3.fromRGB(48, 40, 34), Enum.Material.Wood)
	WorldKit.part(lobby, "Monitor", Vector3.new(1.6, 1.1, 0.12), CFrame.new(-14, 3.3, -30.4), Color3.fromRGB(28, 32, 34), Enum.Material.Glass)
	WorldKit.part(lobby, "Chair", Vector3.new(1.6, 1.4, 1.6), CFrame.new(-14, 0.8, -27.4), Color3.fromRGB(42, 44, 48), Enum.Material.Fabric)
	WorldKit.part(lobby, "PaperTray", Vector3.new(1.1, 0.18, 0.8), CFrame.new(-11.2, 2.7, -29.6), Color3.fromRGB(196, 188, 168), Enum.Material.Cardboard, { CanCollide = false })

	WorldKit.part(lobby, "Bench", Vector3.new(6, 0.35, 1.6), CFrame.new(14, 1.15, -36), Color3.fromRGB(86, 64, 44), Enum.Material.WoodPlanks)
	WorldKit.part(lobby, "BenchLeg", Vector3.new(0.2, 1.0, 1.4), CFrame.new(11.4, 0.55, -36), Color3.fromRGB(70, 72, 74), Enum.Material.Metal)
	WorldKit.part(lobby, "BenchLeg", Vector3.new(0.2, 1.0, 1.4), CFrame.new(16.6, 0.55, -36), Color3.fromRGB(70, 72, 74), Enum.Material.Metal)
	WorldKit.part(lobby, "Bin", Vector3.new(1.2, 1.6, 1.2), CFrame.new(20, 0.9, -24), Color3.fromRGB(58, 64, 60), Enum.Material.Metal)
	WorldKit.part(lobby, "PlantPot", Vector3.new(1.1, 1.0, 1.1), CFrame.new(-22, 0.55, -24), Color3.fromRGB(78, 62, 48), Enum.Material.Concrete)
	trim(lobby, "DeadPlant", Vector3.new(0.2, 1.6, 0.2), CFrame.new(-22, 1.7, -24), Color3.fromRGB(62, 70, 48), Enum.Material.Grass)

	local board = WorldKit.part(lobby, "Notice", Vector3.new(4.5, 2.6, 0.12), CFrame.new(18, 7.2, -51.2), Color3.fromRGB(54, 48, 40), Enum.Material.Wood)
	WorldKit.surfaceText(board, Enum.NormalId.Front, "Room circles\nEnter a circle to create a room\nLeave only with Leave", Color3.fromRGB(220, 200, 150), Color3.fromRGB(36, 32, 28))
	local locked = WorldKit.part(lobby, "LockedSign", Vector3.new(5.2, 1.1, 0.12), CFrame.new(-18, 8.4, -51.2), Color3.fromRGB(36, 32, 28), Enum.Material.Metal)
	WorldKit.surfaceText(locked, Enum.NormalId.Front, "Floors 4 and deeper remain closed", Color3.fromRGB(210, 170, 120), Color3.fromRGB(24, 22, 20))

	trim(lobby, "Guide", Vector3.new(2.2, 0.04, 10), CFrame.new(0, 0.04, -22), Color3.fromRGB(148, 122, 54), Enum.Material.DiamondPlate)
	WorldKit.part(lobby, "LobbyRubble", Vector3.new(1.6, 0.4, 1.2), CFrame.new(-6, 0.28, -47), Color3.fromRGB(120, 114, 104), Enum.Material.Slate, { CanCollide = false })

	-- Finished lobby: runner, reception wall, waiting seats, and a framed elevator approach.
	trim(lobby, "Runner", Vector3.new(6.5, 0.05, 16), CFrame.new(0, 0.05, -30), Color3.fromRGB(78, 42, 38), Enum.Material.Fabric)
	WorldKit.part(lobby, "ReceptionBack", Vector3.new(12, 4.2, 0.3), CFrame.new(-14, 4.4, -34.6), Color3.fromRGB(86, 70, 52), Enum.Material.WoodPlanks)
	WorldKit.part(lobby, "Sofa", Vector3.new(5.4, 1.3, 2), CFrame.new(16, 0.75, -42), Color3.fromRGB(58, 48, 44), Enum.Material.Fabric)
	WorldKit.part(lobby, "SideTable", Vector3.new(1.4, 1.1, 1.4), CFrame.new(20.2, 0.65, -42), Color3.fromRGB(92, 68, 46), Enum.Material.Wood)
	WorldKit.part(lobby, "QueuePost", Vector3.new(0.18, 2.2, 0.18), CFrame.new(-3.2, 1.2, -20), Color3.fromRGB(150, 132, 72), Enum.Material.Metal)
	WorldKit.part(lobby, "QueuePost", Vector3.new(0.18, 2.2, 0.18), CFrame.new(3.2, 1.2, -20), Color3.fromRGB(150, 132, 72), Enum.Material.Metal)
	trim(lobby, "QueueRope", Vector3.new(6.2, 0.08, 0.08), CFrame.new(0, 2.1, -20), Color3.fromRGB(120, 36, 32), Enum.Material.Fabric)
	local directory = WorldKit.part(lobby, "Directory", Vector3.new(3.6, 5.2, 0.16), CFrame.new(24.5, 5.4, -34), Color3.fromRGB(32, 34, 36), Enum.Material.Metal)
	WorldKit.surfaceText(directory, Enum.NormalId.Left, "Floor index\n01 Office\n02 Office\n03 Office\n04 Closed", Color3.fromRGB(214, 200, 160), Color3.fromRGB(20, 22, 24))
	for _, x in ipairs({ -10, 10 }) do
		trim(lobby, "Sconce", Vector3.new(0.3, 0.8, 0.18), CFrame.new(x, 8.4, -16.6), Color3.fromRGB(168, 148, 96), Enum.Material.Metal)
	end
	trim(lobby, "TitleFrame", Vector3.new(19.2, 4.6, 0.18), CFrame.new(0, 11.2, -51.45), Color3.fromRGB(78, 62, 42), Enum.Material.Metal)
	trim(lobby, "DeskPlaque", Vector3.new(4.2, 0.45, 0.08), CFrame.new(-14, 2.85, -28.75), Color3.fromRGB(168, 142, 72), Enum.Material.Metal)
	WorldKit.part(lobby, "Planter", Vector3.new(1.6, 1.1, 1.6), CFrame.new(22, 0.6, -46), Color3.fromRGB(70, 58, 46), Enum.Material.Concrete)
	trim(lobby, "PlanterLeaf", Vector3.new(0.22, 1.8, 0.22), CFrame.new(22, 1.9, -46), Color3.fromRGB(58, 68, 46), Enum.Material.Grass)
	trim(lobby, "FloorBorder", Vector3.new(52, 0.05, 0.28), CFrame.new(0, 0.06, -18.4), Color3.fromRGB(48, 42, 36), Enum.Material.Slate)
	trim(lobby, "FloorBorder", Vector3.new(52, 0.05, 0.28), CFrame.new(0, 0.06, -50.4), Color3.fromRGB(48, 42, 36), Enum.Material.Slate)
	trim(lobby, "FloorScuff", Vector3.new(7.5, 0.03, 3.2), CFrame.new(-10, 0.05, -26), Color3.fromRGB(78, 70, 60), Enum.Material.Mud)
	trim(lobby, "FloorScuff", Vector3.new(5.4, 0.03, 4.1), CFrame.new(11, 0.05, -38), Color3.fromRGB(72, 66, 56), Enum.Material.Ground)
	trim(lobby, "FloorScuff", Vector3.new(6.2, 0.03, 2.4), CFrame.new(2, 0.05, -44), Color3.fromRGB(80, 72, 62), Enum.Material.Mud)
	trim(lobby, "WallStain", Vector3.new(0.08, 3.4, 4.6), CFrame.new(-27.35, 4.2, -46), Color3.fromRGB(86, 74, 60), Enum.Material.Mud)
	trim(lobby, "WallStain", Vector3.new(0.08, 2.8, 3.8), CFrame.new(27.35, 5.1, -28), Color3.fromRGB(82, 70, 58), Enum.Material.Slate)
	trim(lobby, "CeilStain", Vector3.new(4.2, 0.04, 3.1), CFrame.new(-12, 15.48, -40), Color3.fromRGB(78, 74, 66), Enum.Material.Mud)
	trim(lobby, "CeilStain", Vector3.new(3.4, 0.04, 2.6), CFrame.new(14, 15.48, -30), Color3.fromRGB(74, 70, 64), Enum.Material.Ground)
end

function SetDress.elevator(rig: Model, cabin: Model)
	local steel = Color3.fromRGB(108, 112, 116)
	local rust = Color3.fromRGB(128, 78, 48)
	for _, x in ipairs({ -6.65, 6.65 }) do
		for z = -13.5, -3.5, 3.2 do
			trim(cabin, "CabPanel", Vector3.new(0.08, 7.2, 2.8), CFrame.new(x, 5.4, z), steel, Enum.Material.DiamondPlate)
		end
	end
	trim(cabin, "BackPanel", Vector3.new(12, 7.2, 0.08), CFrame.new(0, 5.4, -15.05), Color3.fromRGB(96, 100, 104), Enum.Material.Metal)
	trim(cabin, "KickL", Vector3.new(0.1, 1.1, 13), CFrame.new(-6.7, 1.2, -8), rust, Enum.Material.CorrodedMetal)
	trim(cabin, "KickR", Vector3.new(0.1, 1.1, 13), CFrame.new(6.7, 1.2, -8), rust, Enum.Material.CorrodedMetal)
	trim(cabin, "WearPlate", Vector3.new(10, 0.06, 8), CFrame.new(0, 0.64, -7.2), Color3.fromRGB(78, 80, 82), Enum.Material.DiamondPlate)

	for z = -13, -3, 2.5 do
		trim(cabin, "Cage", Vector3.new(12.5, 0.08, 0.08), CFrame.new(0, 10.9, z), Color3.fromRGB(64, 66, 68), Enum.Material.Metal)
	end
	-- Visual second housing only. Lighting mood stays on the existing cabin lamp.
	trim(cabin, "CabinLampB", Vector3.new(3.2, 0.16, 0.45), CFrame.new(0, 11.0, -12), Color3.fromRGB(168, 164, 148), Enum.Material.Metal)

	for _, doorName in ipairs({ "DoorL", "DoorR" }) do
		local door = rig:FindFirstChild(doorName)
		if door and door:IsA("BasePart") then
			door.Material = Enum.Material.DiamondPlate
			door.Color = Color3.fromRGB(156, 148, 132)
			for i = -1, 1 do
				local rib = trim(rig, doorName .. "Rib", Vector3.new(5.4, 0.12, 0.08), door.CFrame * CFrame.new(0, i * 2.2, 0.22), Color3.fromRGB(78, 82, 86), Enum.Material.Metal)
				weldTo(door, rib)
			end
			local stripe = trim(rig, doorName .. "Stripe", Vector3.new(5.6, 0.28, 0.06), door.CFrame * CFrame.new(0, -3.6, 0.22), Color3.fromRGB(176, 142, 42), Enum.Material.SmoothPlastic)
			weldTo(door, stripe)
			local window = trim(rig, doorName .. "Window", Vector3.new(1.6, 2.4, 0.06), door.CFrame * CFrame.new(0, 1.3, 0.22), Color3.fromRGB(28, 36, 40), Enum.Material.Glass)
			window.Transparency = 0.35
			weldTo(door, window)
		end
	end

	for i = 0, 3 do
		local btn = WorldKit.part(cabin, "CabButton", Vector3.new(0.28, 0.28, 0.12), CFrame.new(5.6, 6.2 - i * 0.45, -14.75), Color3.fromRGB(40, 42, 44), Enum.Material.Metal, { CanCollide = false })
		if i == 0 then
			btn.Color = Color3.fromRGB(160, 48, 36)
		end
	end

	-- Lobby-side portal so the cab reads as a framed freight opening.
	WorldKit.part(rig, "PortalL", Vector3.new(1.3, 10.2, 1.1), CFrame.new(-7.3, 5.2, -0.2), rust, Enum.Material.CorrodedMetal)
	WorldKit.part(rig, "PortalR", Vector3.new(1.3, 10.2, 1.1), CFrame.new(7.3, 5.2, -0.2), rust, Enum.Material.CorrodedMetal)
	WorldKit.part(rig, "PortalHead", Vector3.new(16, 1.4, 1.2), CFrame.new(0, 10.6, -0.2), Color3.fromRGB(96, 72, 48), Enum.Material.CorrodedMetal)
	local plate = WorldKit.part(rig, "CabPlate", Vector3.new(4.8, 0.7, 0.12), CFrame.new(0, 9.7, 0.42), Color3.fromRGB(28, 30, 32), Enum.Material.Metal, { CanCollide = false })
	WorldKit.surfaceText(plate, Enum.NormalId.Front, "FREIGHT  RIG", Color3.fromRGB(220, 196, 120), Color3.fromRGB(18, 18, 20))
end

function SetDress.floor(floor: Model)
	local top = 0.6
	for x = -28, 36, 8 do
		trim(floor, "GridX", Vector3.new(0.12, 0.1, 94), CFrame.new(x, 12.7, 50), Color3.fromRGB(86, 84, 80), Enum.Material.Metal)
	end
	for z = 8, 92, 8 do
		trim(floor, "GridZ", Vector3.new(70, 0.1, 0.12), CFrame.new(4, 12.7, z), Color3.fromRGB(86, 84, 80), Enum.Material.Metal)
	end
	for x = -24, 32, 8 do
		for z = 12, 88, 8 do
			if not (x > -6 and x < 6) then
				trim(floor, "CeilTile", Vector3.new(7.2, 0.06, 7.2), CFrame.new(x, 12.62, z), Color3.fromRGB(168, 162, 148), Enum.Material.Limestone)
			end
		end
	end

	trim(floor, "CorrBaseL", Vector3.new(0.16, 0.4, 54), CFrame.new(-4.9, top + 0.22, 44), Color3.fromRGB(72, 58, 46), Enum.Material.Wood)
	trim(floor, "CorrBaseR", Vector3.new(0.16, 0.4, 54), CFrame.new(4.9, top + 0.22, 44), Color3.fromRGB(72, 58, 46), Enum.Material.Wood)
	for z = 20, 68, 12 do
		trim(floor, "CorrPanel", Vector3.new(0.08, 4.5, 5), CFrame.new(-4.95, 4.6, z), Color3.fromRGB(146, 136, 120), Enum.Material.Plaster)
		trim(floor, "CorrPanel", Vector3.new(0.08, 4.5, 5), CFrame.new(4.95, 4.6, z), Color3.fromRGB(140, 128, 112), Enum.Material.Plaster)
		trim(floor, "WainscotL", Vector3.new(0.1, 2.1, 5), CFrame.new(-4.92, top + 1.15, z), Color3.fromRGB(96, 78, 58), Enum.Material.WoodPlanks)
		trim(floor, "WainscotR", Vector3.new(0.1, 2.1, 5), CFrame.new(4.92, top + 1.15, z), Color3.fromRGB(92, 74, 54), Enum.Material.WoodPlanks)
	end

	for z = 18, 66, 16 do
		trim(floor, "Hanger", Vector3.new(0.08, 1.1, 0.08), CFrame.new(0, 12.1, z), Color3.fromRGB(70, 72, 74), Enum.Material.Metal)
		trim(floor, "DropCable", Vector3.new(0.07, 1.8, 0.07), CFrame.new(0.4, 11.4, z + 3), Color3.fromRGB(24, 24, 26), Enum.Material.SmoothPlastic)
	end

	for _, pos in ipairs({ Vector3.new(14, 0, 26), Vector3.new(22, 0, 36), Vector3.new(30, 0, 26) }) do
		WorldKit.part(floor, "PaperStack", Vector3.new(0.9, 0.25, 1.2), CFrame.new(pos.X + 0.6, 1.95, pos.Z), Color3.fromRGB(196, 188, 168), Enum.Material.Cardboard, { CanCollide = false })
		WorldKit.part(floor, "Mug", Vector3.new(0.28, 0.35, 0.28), CFrame.new(pos.X - 0.8, 2.0, pos.Z + 0.3), Color3.fromRGB(150, 70, 58), Enum.Material.SmoothPlastic, { CanCollide = false })
		WorldKit.part(floor, "Keyboard", Vector3.new(1.1, 0.08, 0.4), CFrame.new(pos.X, 1.9, pos.Z + 0.35), Color3.fromRGB(36, 38, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
	end

	WorldKit.part(floor, "Microwave", Vector3.new(1.4, 0.8, 1.0), CFrame.new(-24, 3.1, 28), Color3.fromRGB(48, 50, 52), Enum.Material.Metal)
	WorldKit.part(floor, "Chair", Vector3.new(1.3, 1.2, 1.3), CFrame.new(-16, 1.1, 32.4), Color3.fromRGB(54, 48, 44), Enum.Material.Fabric)
	WorldKit.part(floor, "WaterCooler", Vector3.new(1.1, 2.4, 1.1), CFrame.new(-12.5, top + 1.2, 22), Color3.fromRGB(70, 92, 104), Enum.Material.Glass)

	WorldKit.part(floor, "Bookshelf", Vector3.new(4.2, 5.2, 0.8), CFrame.new(16, 3.1, 68.8), Color3.fromRGB(96, 68, 44), Enum.Material.Wood)
	local plate = WorldKit.part(floor, "NamePlate", Vector3.new(1.8, 0.4, 0.08), CFrame.new(16, 2.4, 60.8), Color3.fromRGB(168, 142, 72), Enum.Material.Metal, { CanCollide = false })
	WorldKit.surfaceText(plate, Enum.NormalId.Front, "Manager", Color3.fromRGB(40, 32, 20), Color3.fromRGB(168, 142, 72))

	trim(floor, "FloorCable", Vector3.new(0.18, 0.08, 10), CFrame.new(2, top + 0.06, 84), Color3.fromRGB(28, 28, 30), Enum.Material.SmoothPlastic)
	WorldKit.part(floor, "ServerCart", Vector3.new(1.6, 1.5, 1.1), CFrame.new(12, top + 0.75, 86), Color3.fromRGB(42, 44, 46), Enum.Material.Metal)

	local sign = WorldKit.part(floor, "FloorSign", Vector3.new(3.2, 0.8, 0.1), CFrame.new(0, 9.2, 16.2), Color3.fromRGB(86, 80, 70), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.16 })
	local floorGui = WorldKit.surfaceText(sign, Enum.NormalId.Front, "Office Floor  01", Color3.fromRGB(244, 234, 210), Color3.fromRGB(92, 86, 74))
	local floorLabel = floorGui:FindFirstChildOfClass("TextLabel")
	if floorLabel then
		floorLabel.BackgroundTransparency = 0.46
	end
	local exit = WorldKit.part(floor, "ExitPlate", Vector3.new(2.6, 0.55, 0.08), CFrame.new(0, 8.4, 2.3), Color3.fromRGB(86, 80, 70), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.16 })
	local plateGui = WorldKit.surfaceText(exit, Enum.NormalId.Front, "Elevator Exit", Color3.fromRGB(246, 236, 214), Color3.fromRGB(92, 86, 74))
	local plateLabel = plateGui:FindFirstChildOfClass("TextLabel")
	if plateLabel then
		plateLabel.BackgroundTransparency = 0.48
	end
	local lastCall = WorldKit.part(floor, "LastCall", Vector3.new(6.4, 1.4, 0.12), CFrame.new(0, 7.6, 15.7), Color3.fromRGB(86, 80, 70), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.2 })
	local lastGui = WorldKit.surfaceText(lastCall, Enum.NormalId.Front, "Take more, or extract", Color3.fromRGB(246, 236, 214), Color3.fromRGB(92, 86, 74))
	local lastLabel = lastGui:FindFirstChildOfClass("TextLabel")
	if lastLabel then
		lastLabel.BackgroundTransparency = 0.5
	end
	local note = WorldKit.part(floor, "DeskNote", Vector3.new(1.3, 0.04, 0.9), CFrame.new(16.4, 1.48, 60.2), Color3.fromRGB(206, 196, 168), Enum.Material.Cardboard, { CanCollide = false })
	WorldKit.surfaceText(note, Enum.NormalId.Top, "Still on shift", Color3.fromRGB(62, 48, 36), Color3.fromRGB(206, 196, 168))

	for _, pos in ipairs({ Vector3.new(3, 0, 42), Vector3.new(-8, 0, 62), Vector3.new(32, 0, 88) }) do
		WorldKit.part(floor, "Rubble", Vector3.new(1.8, 0.45, 1.3), CFrame.new(pos + Vector3.new(0, top + 0.22, 0)) * CFrame.Angles(0, 0.5, 0.08), Color3.fromRGB(124, 116, 104), Enum.Material.Concrete, { CanCollide = false })
		local shard = WorldKit.wedge(floor, "Shard", Vector3.new(1.1, 0.5, 0.9), CFrame.new(pos + Vector3.new(0.8, top + 0.25, 0.4)), Color3.fromRGB(112, 106, 96), Enum.Material.Slate)
		shard.CanCollide = false
	end

	-- Door frames on corridor openings so rooms read as finished doorways.
	for _, spec in ipairs({
		{ x = -5.5, z = 36 },
		{ x = 5.5, z = 36 },
		{ x = -5.5, z = 61 },
		{ x = 5.5, z = 60 },
	}) do
		trim(floor, "DoorJamb", Vector3.new(0.22, 7.2, 0.22), CFrame.new(spec.x, top + 3.6, spec.z - 1.5), Color3.fromRGB(78, 62, 46), Enum.Material.Wood)
		trim(floor, "DoorJamb", Vector3.new(0.22, 7.2, 0.22), CFrame.new(spec.x, top + 3.6, spec.z + 1.5), Color3.fromRGB(78, 62, 46), Enum.Material.Wood)
		trim(floor, "DoorHead", Vector3.new(0.22, 0.22, 3.3), CFrame.new(spec.x, top + 7.2, spec.z), Color3.fromRGB(78, 62, 46), Enum.Material.Wood)
	end
	trim(floor, "WallWear", Vector3.new(0.06, 2.6, 8), CFrame.new(-32.4, 3.4, 34), Color3.fromRGB(92, 78, 62), Enum.Material.Mud)
	trim(floor, "WallWear", Vector3.new(0.06, 3.1, 6.4), CFrame.new(40.4, 4.2, 62), Color3.fromRGB(88, 74, 58), Enum.Material.Slate)
	trim(floor, "CeilWear", Vector3.new(5.2, 0.04, 3.6), CFrame.new(0, 12.78, 44), Color3.fromRGB(96, 90, 80), Enum.Material.Mud)
end

return SetDress
