local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldKit = require(script.Parent.WorldKit)
local ElevatorSystem = require(script.Parent.ElevatorSystem)

local WorldService = {}

local world: Folder
local floaters: { { part: BasePart, base: CFrame, phase: number } } = {}

local function rememberFloat(part: BasePart, phase: number)
	table.insert(floaters, { part = part, base = part.CFrame, phase = phase })
end

local function hazeCircle(parent: Instance, prefix: string, diameter: number, origin: CFrame, color: Color3, phase: number): BasePart
	local yaw = CFrame.Angles(0, 0, math.rad(90))
	local haze = WorldKit.hazeDisc(parent, prefix .. "Haze", diameter * 1.34, origin * CFrame.new(0, 0.14, 0) * yaw, color, 0.88)
	local halo = WorldKit.hazeDisc(parent, prefix .. "Halo", diameter * 1.16, origin * CFrame.new(0, 0.2, 0) * yaw, color, 0.76)
	local pad = WorldKit.hazeDisc(parent, prefix, diameter, origin * CFrame.new(0, 0.28, 0) * yaw, color, 0.46)
	local core = WorldKit.hazeDisc(parent, prefix .. "Core", diameter * 0.48, origin * CFrame.new(0, 0.34, 0) * yaw, color, 0.64)
	WorldKit.hazeMist(pad, color)
	for _, disc in ipairs({ haze, pad, core }) do
		disc:SetAttribute("FloatPhase", phase)
		rememberFloat(disc, phase)
	end
	halo:SetAttribute("FloatPhase", phase + 0.12)
	rememberFloat(halo, phase + 0.12)
	return pad
end

function WorldService.folder(): Folder
	return world
end

local function ensureEffect(className: string, name: string): Instance
	local existing = Lighting:FindFirstChild(name)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Name = name
	created.Parent = Lighting
	return created
end

local function lighting()
	-- Technology is RobloxScript-only. Future is authored in default.project.json.
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
		Lighting.PrioritizeLightingQuality = true
	end)
	Lighting.Brightness = 1.6
	Lighting.ClockTime = 19.2
	Lighting.Ambient = Color3.fromRGB(42, 54, 56)
	Lighting.OutdoorAmbient = Color3.fromRGB(52, 66, 68)
	Lighting.ColorShift_Top = Color3.fromRGB(58, 62, 60)
	-- Cool teal in the shadows. Emergency lamps supply the warm contrast.
	Lighting.ColorShift_Bottom = Color3.fromRGB(10, 28, 30)
	Lighting.EnvironmentDiffuseScale = 0.46
	-- Specular stays below the previous 0.72 so lobby stone and avatars do not wash white.
	Lighting.EnvironmentSpecularScale = 0.24
	Lighting.FogColor = Color3.fromRGB(32, 46, 48)
	Lighting.FogStart = 8
	Lighting.FogEnd = 58
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.18
	-- Keep the hazy exposure that left the hall readable.
	Lighting.ExposureCompensation = 0.14

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.58
	atmosphere.Offset = 0.18
	atmosphere.Haze = 3.1
	atmosphere.Glare = 0.14
	atmosphere.Color = Color3.fromRGB(86, 112, 114)
	atmosphere.Decay = Color3.fromRGB(48, 62, 64)
	atmosphere.Parent = Lighting

	local grade = ensureEffect("ColorCorrectionEffect", "Grade") :: ColorCorrectionEffect
	grade.Enabled = true
	grade.Brightness = -0.01
	grade.Contrast = 0.18
	grade.Saturation = 0.1
	grade.TintColor = Color3.fromRGB(176, 214, 210)
	local legacyGrade = Lighting:FindFirstChild("ColorCorrection")
	if legacyGrade and legacyGrade:IsA("ColorCorrectionEffect") then
		legacyGrade.Enabled = false
	end

	-- Soft bloom has to read across the room. Lobby fill is lower so clothing does not flatten with it.
	local bloom = ensureEffect("BloomEffect", "SoftBloom") :: BloomEffect
	bloom.Enabled = true
	bloom.Intensity = 0.52
	bloom.Size = 36
	bloom.Threshold = 0.9
	local legacyBloom = Lighting:FindFirstChild("Bloom")
	if legacyBloom and legacyBloom:IsA("BloomEffect") then
		legacyBloom.Enabled = false
	end

	local dof = ensureEffect("DepthOfFieldEffect", "NearDepth") :: DepthOfFieldEffect
	dof.FarIntensity = 0.12
	dof.NearIntensity = 0.04
	dof.FocusDistance = 28
	dof.InFocusRadius = 36

	local rays = ensureEffect("SunRaysEffect", "ShaftRays") :: SunRaysEffect
	rays.Intensity = 0.035
	rays.Spread = 0.7
end

function WorldService.applyRaidMood(collapsing: boolean)
	local grade = Lighting:FindFirstChild("Grade")
	if collapsing then
		Lighting.FogColor = Color3.fromRGB(72, 32, 16)
		Lighting.FogStart = 6
		Lighting.FogEnd = 72
		Lighting.Ambient = Color3.fromRGB(58, 32, 18)
		Lighting.ExposureCompensation = -0.02
		if grade and grade:IsA("ColorCorrectionEffect") then
			grade.TintColor = Color3.fromRGB(255, 168, 96)
			grade.Contrast = 0.24
			grade.Saturation = 0.08
		end
	else
		Lighting.FogColor = Color3.fromRGB(32, 46, 48)
		Lighting.FogStart = 8
		Lighting.FogEnd = 58
		Lighting.Ambient = Color3.fromRGB(42, 54, 56)
		Lighting.ExposureCompensation = 0.14
		if grade and grade:IsA("ColorCorrectionEffect") then
			grade.TintColor = Color3.fromRGB(176, 214, 210)
			grade.Contrast = 0.18
			grade.Saturation = 0.1
		end
	end
end

function WorldService.buildLobby()
	table.clear(floaters)
	world = Instance.new("Folder")
	world.Name = "SubsidenceWorld"
	world.Parent = Workspace

	local lit, lightErr = pcall(lighting)
	if not lit then
		warn("[SUBSIDENCE 999] lighting setup failed: ", lightErr)
		Lighting.FogStart = 8
		Lighting.FogEnd = 58
		Lighting.FogColor = Color3.fromRGB(32, 46, 48)
	end

	-- Clear default baseplate if present.
	local base = Workspace:FindFirstChild("Baseplate")
	if base then
		base:Destroy()
	end

	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	lobby.Parent = world

	local stone = Color3.fromRGB(38, 40, 44)
	local wall = Color3.fromRGB(148, 136, 118)
	local trim = Color3.fromRGB(86, 70, 48)

	local lobbyFloor = WorldKit.part(lobby, "Floor", Vector3.new(56, 1, 36), CFrame.new(0, -0.5, -34), Color3.fromRGB(104, 96, 84), Enum.Material.Pavement)
	lobbyFloor.Reflectance = 0.04
	WorldKit.part(lobby, "FloorInlay", Vector3.new(18, 0.06, 22), CFrame.new(0, 0.04, -32), Color3.fromRGB(72, 64, 56), Enum.Material.Slate, { CanCollide = false })
	-- Step from the lobby up to the cabin floor.
	WorldKit.part(lobby, "CabApron", Vector3.new(12, 0.6, 2.4), CFrame.new(0, 0.3, -15.6), Color3.fromRGB(96, 98, 100), Enum.Material.DiamondPlate)
	WorldKit.part(lobby, "FloorWear", Vector3.new(18, 0.04, 22), CFrame.new(0, 0.03, -28), Color3.fromRGB(96, 90, 82), Enum.Material.Concrete, { CanCollide = false })
	WorldKit.part(lobby, "Ceiling", Vector3.new(56, 1, 36), CFrame.new(0, 16.5, -34), Color3.fromRGB(92, 88, 82), Enum.Material.Limestone)
	WorldKit.part(lobby, "Back", Vector3.new(56, 17, 1), CFrame.new(0, 8, -52), wall, Enum.Material.Plaster)
	WorldKit.part(lobby, "Left", Vector3.new(1, 17, 36), CFrame.new(-28, 8, -34), wall, Enum.Material.Sandstone)
	WorldKit.part(lobby, "Right", Vector3.new(1, 17, 36), CFrame.new(28, 8, -34), wall, Enum.Material.Brick)
	-- Opening toward elevator
	WorldKit.part(lobby, "FrontL", Vector3.new(20, 17, 1), CFrame.new(-18, 8, -16.2), wall, Enum.Material.Concrete)
	WorldKit.part(lobby, "FrontR", Vector3.new(20, 17, 1), CFrame.new(18, 8, -16.2), wall, Enum.Material.Concrete)
	WorldKit.part(lobby, "FrontHeader", Vector3.new(16, 5, 1), CFrame.new(0, 14.5, -16.2), wall, Enum.Material.Concrete)

	-- Reception desk
	WorldKit.part(lobby, "Desk", Vector3.new(10, 2.4, 2.4), CFrame.new(-14, 1.2, -30), Color3.fromRGB(46, 38, 32), Enum.Material.Wood)
	local deskTop = WorldKit.part(lobby, "DeskTop", Vector3.new(10.4, 0.2, 2.7), CFrame.new(-14, 2.5, -30), Color3.fromRGB(42, 36, 32), Enum.Material.Wood)
	deskTop.Reflectance = 0.02

	local sign = WorldKit.part(lobby, "TitleSign", Vector3.new(18, 3.2, 0.3), CFrame.new(0, 12.2, -51.3), Color3.fromRGB(12, 12, 14), Enum.Material.SmoothPlastic)
	local titleGui = WorldKit.surfaceText(sign, Enum.NormalId.Front, "SUBSIDENCE 999", Color3.fromRGB(230, 210, 160), Color3.fromRGB(10, 10, 12))
	titleGui.AutoLocalize = false
	local sub = WorldKit.part(lobby, "SubSign", Vector3.new(14, 1.1, 0.2), CFrame.new(0, 10.1, -51.3), Color3.fromRGB(12, 12, 14), Enum.Material.SmoothPlastic)
	local subGui = WorldKit.surfaceText(sub, Enum.NormalId.Front, "SUBSIDENCE  ·  THE RIG", Color3.fromRGB(120, 190, 180), Color3.fromRGB(10, 10, 12))
	subGui.AutoLocalize = false

	-- Windows with night city hint
	for i = -2, 2 do
		local glass = WorldKit.part(lobby, "Window", Vector3.new(4.2, 5.5, 0.2), CFrame.new(i * 6.5, 8.2, -51.4), Color3.fromRGB(40, 55, 70), Enum.Material.Glass, { Transparency = 0.45 })
		WorldKit.pointLight(glass, Color3.fromRGB(80, 110, 140), 0.32, 12)
	end

	-- Class pads
	local classes = {
		{ id = "Engineer", x = -16, label = "Structural Engineer" },
		{ id = "Hauler", x = -8, label = "Heavy Hauler" },
		{ id = "Sonar", x = 8, label = "Sonar Scout" },
		{ id = "Medic", x = 16, label = "Field Medic" },
	}
	local classGlow = {
		Engineer = Color3.fromRGB(92, 148, 176),
		Hauler = Color3.fromRGB(176, 138, 78),
		Sonar = Color3.fromRGB(72, 168, 154),
		Medic = Color3.fromRGB(176, 96, 96),
	}
	for index, info in ipairs(classes) do
		local pad = hazeCircle(lobby, "Class_" .. info.id, 5.1, CFrame.new(info.x, 0, -40), classGlow[info.id], index * 0.7)
		pad:SetAttribute("ClassId", info.id)
		local classLabel = WorldKit.billboard(pad, info.label, Color3.fromRGB(214, 236, 228), Vector2.new(4.4, 1.15))
		classLabel.StudsOffset = Vector3.new(0, 2.4, 0)
		classLabel.MaxDistance = 10
		classLabel:SetAttribute("UsePrompt", true)
		classLabel:SetAttribute("ClassId", info.id)
		local light = WorldKit.pointLight(pad, classGlow[info.id], 0.28, 6)
		light.Shadows = false
	end

	local ready = WorldKit.part(lobby, "ReadyConsole", Vector3.new(2.2, 3.2, 1.2), CFrame.new(0, 1.6, -20), Color3.fromRGB(28, 32, 34), Enum.Material.Metal)
	ready:SetAttribute("ReadyConsole", true)
	WorldKit.surfaceText(ready, Enum.NormalId.Front, "ROOMS", Color3.fromRGB(140, 230, 170), Color3.fromRGB(8, 12, 10))
	local readyLabel = WorldKit.billboard(ready, "Enter a circle to create a room", Color3.fromRGB(180, 255, 200), Vector2.new(5.2, 1.15))
	readyLabel.StudsOffset = Vector3.new(0, 2.4, 0)
	readyLabel.MaxDistance = 7

	-- Keep the hall lit from the sides. The center lamp and spawn fill stay low so hair and clothing keep their color.
	for _, x in ipairs({ -16, 0, 16 }) do
		local fixture = WorldKit.part(lobby, "LobbyLamp", Vector3.new(5.2, 0.28, 0.7), CFrame.new(x, 15.6, -34), Color3.fromRGB(214, 204, 176), Enum.Material.SmoothPlastic)
		fixture:SetAttribute("Flicker", true)
		local center = x == 0
		WorldKit.pointLight(fixture, Color3.fromRGB(236, 226, 196), if center then 0.22 else 0.46, if center then 14 else 20)
		WorldKit.spot(fixture, Enum.NormalId.Bottom, Color3.fromRGB(230, 220, 190), if center then 0.1 else 0.2, if center then 12 else 16, 48)
	end
	-- Side fills stay off the spawn so the avatar keeps clothing color. Side lamps still light the hall.
	for _, pos in ipairs({ Vector3.new(-20, 7, -26), Vector3.new(20, 7, -26), Vector3.new(-18, 6, -46), Vector3.new(18, 6, -46) }) do
		local fill = WorldKit.part(lobby, "LobbyFill", Vector3.new(0.4, 0.4, 0.4), CFrame.new(pos), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
			Transparency = 1,
			CanCollide = false,
		})
		local light = WorldKit.pointLight(fill, Color3.fromRGB(228, 196, 156), 0.2, 14)
		light.Shadows = true
	end
	for _, pos in ipairs({ Vector3.new(-7, 5.6, -42), Vector3.new(7, 5.6, -42), Vector3.new(0, 5.2, -27) }) do
		local sparkAnchor = WorldKit.part(lobby, "SparkAnchor", Vector3.new(5.5, 2.4, 3.2), CFrame.new(pos), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
			Transparency = 1,
			CanCollide = false,
		})
		WorldKit.sparks(sparkAnchor, 3)
	end

	-- Rain sheets outside back windows
	local rainAnchor = WorldKit.part(lobby, "RainAnchor", Vector3.new(1, 1, 1), CFrame.new(0, 14, -54), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false })
	local rain = Instance.new("ParticleEmitter")
	rain.Rate = 80
	rain.Lifetime = NumberRange.new(0.7, 1.1)
	rain.Speed = NumberRange.new(18, 24)
	rain.SpreadAngle = Vector2.new(8, 8)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Size = NumberSequence.new(0.06)
	rain.Transparency = NumberSequence.new(0.35)
	rain.Color = ColorSequence.new(Color3.fromRGB(170, 185, 200))
	rain.Parent = rainAnchor

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 0.5, -34)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = lobby

	-- Void catch
	WorldKit.part(world, "KillCatch", Vector3.new(200, 1, 200), CFrame.new(0, -20, 20), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, { Transparency = 1 })

	ElevatorSystem.build(world)

	-- Sealed landing beyond doors until a floor is generated
	local seal = WorldKit.part(world, "ShaftSeal", Vector3.new(18, 14, 1), CFrame.new(0, 7, 1.2), Color3.fromRGB(28, 30, 32), Enum.Material.Metal)
	seal:SetAttribute("ShaftSeal", true)
	WorldKit.surfaceText(seal, Enum.NormalId.Front, "LOWER FLOORS CLOSED", Color3.fromRGB(196, 168, 110), Color3.fromRGB(16, 16, 18))

	local hum = WorldKit.sound(seal, "rbxasset://sounds/bass.wav", 0.06, true, 0.38)
	hum.RollOffMaxDistance = 70
	hum:Play()
	local rainBed = WorldKit.sound(rainAnchor, "rbxasset://sounds/HalloweenThunder.wav", 0.045, true, 0.42)
	rainBed.RollOffMaxDistance = 90
	rainBed:Play()

	-- Part-built props. Runtime MeshParts were empty in Studio, so they are not used.
	local crate = WorldKit.part(lobby, "LobbyCrate", Vector3.new(2.4, 2.0, 2.0), CFrame.new(-12, 1.1, -30), Color3.fromRGB(132, 96, 58), Enum.Material.Wood)
	WorldKit.part(lobby, "LobbyCrateBand", Vector3.new(2.5, 0.14, 2.1), crate.CFrame * CFrame.new(0, 0.45, 0), Color3.fromRGB(118, 122, 126), Enum.Material.Metal)
	WorldKit.part(lobby, "LobbyCrate", Vector3.new(2.2, 1.8, 1.8), CFrame.new(12.5, 1.0, -29), Color3.fromRGB(124, 90, 54), Enum.Material.Wood)
	WorldKit.part(lobby, "LobbyDebris", Vector3.new(2.2, 0.7, 1.6), CFrame.new(8, 0.45, -46), Color3.fromRGB(128, 122, 112), Enum.Material.Concrete)
	WorldKit.wedge(lobby, "LobbyChunk", Vector3.new(1.4, 0.8, 1.2), CFrame.new(9.2, 0.5, -46.6), Color3.fromRGB(118, 112, 104), Enum.Material.Concrete)
	local dressed, dressErr = pcall(function()
		require(script.Parent.SetDress).lobby(lobby)
		local rigModel = ElevatorSystem.model()
		local cabinModel = ElevatorSystem.cabin()
		if rigModel and cabinModel then
			require(script.Parent.SetDress).elevator(rigModel, cabinModel)
		end
	end)
	if not dressed then
		warn("[SUBSIDENCE 999] lobby dress failed: ", dressErr)
	end
	ElevatorSystem.bindDoorPieces()
	require(script.Parent.MatchService).build(lobby)
	for _, inst in ipairs(lobby:GetChildren()) do
		if inst:IsA("BasePart") and inst:GetAttribute("FloatPhase") ~= nil and string.sub(inst.Name, 1, 5) == "Match" then
			rememberFloat(inst, tonumber(inst:GetAttribute("FloatPhase")) or 0)
		end
	end

	return world
end

function WorldService.setSealVisible(visible: boolean)
	local seal = world and world:FindFirstChild("ShaftSeal")
	if seal and seal:IsA("BasePart") then
		seal.Transparency = if visible then 0 else 1
		seal.CanCollide = visible
		for _, gui in ipairs(seal:GetChildren()) do
			if gui:IsA("SurfaceGui") then
				gui.Enabled = visible
			end
		end
	end
end

function WorldService.floatLobby()
	if not world then
		return
	end
	local t = os.clock()
	for _, item in ipairs(floaters) do
		if item.part.Parent then
			local bob = math.sin(t * 1.35 + item.phase) * 0.07
			item.part.CFrame = item.base + Vector3.new(0, bob, 0)
		end
	end
end

function WorldService.flickerStep()
	if not world then
		return
	end
	for _, inst in ipairs(world:GetDescendants()) do
		if inst:IsA("BasePart") and inst:GetAttribute("Flicker") == true then
			local light = inst:FindFirstChildOfClass("PointLight") or inst:FindFirstChildOfClass("SpotLight")
			if light and math.random() < 0.11 then
				local previous = light.Brightness
				light.Brightness = previous * 0.15
				light.Enabled = math.random() > 0.25
				task.delay(0.04 + math.random() * 0.16, function()
					if light.Parent then
						light.Enabled = true
						light.Brightness = previous
					end
				end)
			end
		end
	end
end

return WorldService
