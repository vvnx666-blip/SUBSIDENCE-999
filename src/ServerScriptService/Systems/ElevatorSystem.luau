local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Rules = require(ReplicatedStorage.Shared.Rules)
local GameState = require(script.Parent.Parent.Core.GameStateService)
local WorldKit = require(script.Parent.WorldKit)

local ElevatorSystem = {}

local rig: Model
local cabin: Model
local leftDoor: BasePart
local rightDoor: BasePart
local cargoPad: BasePart
local lever: BasePart
local cable: BasePart
local doorsOpen = false
local deposited: { Model } = {}
local occupantsInside = false

local CABIN_ORIGIN = CFrame.new(0, 0, -8)

function ElevatorSystem.model(): Model
	return rig
end

function ElevatorSystem.cabin(): Model
	return cabin
end

function ElevatorSystem.cargoPad(): BasePart
	return cargoPad
end

function ElevatorSystem.lever(): BasePart
	return lever
end

function ElevatorSystem.isOpen(): boolean
	return doorsOpen
end

function ElevatorSystem.isInside(position: Vector3): boolean
	-- Cabin volume, slightly inset from the door plane.
	return position.X > -6.4
		and position.X < 6.4
		and position.Z > -15.2
		and position.Z < -1.2
		and position.Y > -1
		and position.Y < 12
end

function ElevatorSystem.build(parent: Instance)
	rig = Instance.new("Model")
	rig.Name = "TheRig"
	rig.Parent = parent

	cabin = Instance.new("Model")
	cabin.Name = "Cabin"
	cabin.Parent = rig

	local steel = Color3.fromRGB(118, 122, 126)
	local dark = Color3.fromRGB(72, 74, 78)
	local rust = Color3.fromRGB(138, 86, 52)
	local grate = Color3.fromRGB(96, 98, 102)

	WorldKit.part(cabin, "Floor", Vector3.new(14, 0.6, 15), CFrame.new(0, 0.3, -8), grate, Enum.Material.DiamondPlate)
	WorldKit.part(cabin, "Ceiling", Vector3.new(14, 0.5, 15), CFrame.new(0, 11.4, -8), dark, Enum.Material.Metal)
	WorldKit.part(cabin, "BackWall", Vector3.new(14, 11, 0.5), CFrame.new(0, 5.8, -15.4), steel, Enum.Material.Metal)
	WorldKit.part(cabin, "LeftWall", Vector3.new(0.5, 11, 15), CFrame.new(-7, 5.8, -8), steel, Enum.Material.Metal)
	WorldKit.part(cabin, "RightWall", Vector3.new(0.5, 11, 15), CFrame.new(7, 5.8, -8), steel, Enum.Material.Metal)
	WorldKit.part(cabin, "Header", Vector3.new(14, 2.2, 0.6), CFrame.new(0, 10.2, -0.7), rust, Enum.Material.CorrodedMetal)
	WorldKit.part(cabin, "Sill", Vector3.new(14, 0.4, 1.2), CFrame.new(0, 0.5, -0.4), dark, Enum.Material.Metal)

	-- Door frames
	WorldKit.part(cabin, "FrameL", Vector3.new(1.1, 9.2, 0.7), CFrame.new(-6.4, 5.1, -0.7), rust, Enum.Material.CorrodedMetal)
	WorldKit.part(cabin, "FrameR", Vector3.new(1.1, 9.2, 0.7), CFrame.new(6.4, 5.1, -0.7), rust, Enum.Material.CorrodedMetal)

	leftDoor = WorldKit.part(rig, "DoorL", Vector3.new(6.2, 9, 0.35), CFrame.new(-3.15, 5.05, -0.55), Color3.fromRGB(132, 136, 140), Enum.Material.Metal)
	rightDoor = WorldKit.part(rig, "DoorR", Vector3.new(6.2, 9, 0.35), CFrame.new(3.15, 5.05, -0.55), Color3.fromRGB(132, 136, 140), Enum.Material.Metal)
	local panelL = WorldKit.part(rig, "DoorPanelL", Vector3.new(4.4, 6.2, 0.08), CFrame.new(-3.15, 5.2, -0.74), Color3.fromRGB(132, 126, 116), Enum.Material.Metal, { CanCollide = false })
	local panelR = WorldKit.part(rig, "DoorPanelR", Vector3.new(4.4, 6.2, 0.08), CFrame.new(3.15, 5.2, -0.74), Color3.fromRGB(132, 126, 116), Enum.Material.Metal, { CanCollide = false })
	panelL.Anchored = false
	panelR.Anchored = false
	panelL.Massless = true
	panelR.Massless = true
	local weldL = Instance.new("WeldConstraint")
	weldL.Part0 = leftDoor
	weldL.Part1 = panelL
	weldL.Parent = panelL
	local weldR = Instance.new("WeldConstraint")
	weldR.Part0 = rightDoor
	weldR.Part1 = panelR
	weldR.Parent = panelR
	WorldKit.part(leftDoor, "SlitL", Vector3.new(1.4, 2.2, 0.08), leftDoor.CFrame * CFrame.new(1.4, 1.4, -0.18), Color3.fromRGB(18, 22, 24), Enum.Material.Glass, { Transparency = 0.35, CanCollide = false })
	-- slit as sibling so door tween stays simple
	local slitL = WorldKit.part(rig, "DoorSlitL", Vector3.new(1.3, 2.1, 0.08), CFrame.new(-1.7, 6.4, -0.74), Color3.fromRGB(20, 28, 30), Enum.Material.Glass, { Transparency = 0.4, CanCollide = false })
	local slitR = WorldKit.part(rig, "DoorSlitR", Vector3.new(1.3, 2.1, 0.08), CFrame.new(1.7, 6.4, -0.74), Color3.fromRGB(20, 28, 30), Enum.Material.Glass, { Transparency = 0.4, CanCollide = false })
	slitL.CanCollide = false
	slitR.CanCollide = false
	slitL:SetAttribute("DoorFollow", "L")
	slitR:SetAttribute("DoorFollow", "R")

	-- Rails and cargo
	WorldKit.part(cabin, "RailL", Vector3.new(0.18, 0.18, 12), CFrame.new(-6.4, 3.4, -8), Color3.fromRGB(150, 140, 110), Enum.Material.Metal)
	WorldKit.part(cabin, "RailR", Vector3.new(0.18, 0.18, 12), CFrame.new(6.4, 3.4, -8), Color3.fromRGB(150, 140, 110), Enum.Material.Metal)
	cargoPad = WorldKit.part(cabin, "CargoPad", Vector3.new(8, 0.12, 5), CFrame.new(0, 0.66, -11.2), Color3.fromRGB(70, 58, 28), Enum.Material.DiamondPlate)
	WorldKit.surfaceText(cargoPad, Enum.NormalId.Top, "CARGO", Color3.fromRGB(230, 200, 90))

	lever = WorldKit.part(cabin, "Lever", Vector3.new(0.4, 1.6, 0.4), CFrame.new(5.6, 3.6, -13.6), Color3.fromRGB(180, 48, 36), Enum.Material.Metal)
	WorldKit.part(cabin, "Panel", Vector3.new(1.6, 2.4, 0.2), CFrame.new(5.6, 5.4, -14.9), Color3.fromRGB(24, 26, 28), Enum.Material.Metal)
	local leverLabel = WorldKit.billboard(lever, "Pull the lever to extract", Color3.fromRGB(255, 210, 120), Vector2.new(4.2, 1.05))
	leverLabel.AlwaysOnTop = false
	leverLabel.MaxDistance = 9
	leverLabel.StudsOffset = Vector3.new(0, 1.5, 0)
	leverLabel:SetAttribute("UsePrompt", true)

	local lamp = WorldKit.part(cabin, "CabinLamp", Vector3.new(4.4, 0.24, 0.7), CFrame.new(0, 11.05, -8), Color3.fromRGB(236, 228, 210), Enum.Material.SmoothPlastic)
	WorldKit.softGlow(cabin, "CabinLampGlow", Vector3.new(4.0, 0.05, 0.46), CFrame.new(0, 10.9, -8), Color3.fromRGB(246, 238, 220))
	WorldKit.pointLight(lamp, Color3.fromRGB(246, 236, 216), 0.48, 18)
	WorldKit.spot(lamp, Enum.NormalId.Bottom, Color3.fromRGB(244, 232, 208), 0.26, 16, 70)
	lamp:SetAttribute("Flicker", true)
	local sparkAnchor = WorldKit.part(cabin, "SparkAnchor", Vector3.new(6, 2.4, 6), CFrame.new(0, 6.2, -8), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
		Transparency = 1,
		CanCollide = false,
	})
	WorldKit.sparks(sparkAnchor, 3)

	local status = WorldKit.part(cabin, "StatusPlate", Vector3.new(4.6, 1.4, 0.12), CFrame.new(-4.4, 7.2, -15.05), Color3.fromRGB(10, 12, 14), Enum.Material.Metal)
	WorldKit.surfaceText(status, Enum.NormalId.Front, "THE RIG", Color3.fromRGB(244, 234, 210), Color3.fromRGB(42, 40, 36))

	cable = WorldKit.part(rig, "Cable", Vector3.new(0.35, 28, 0.35), CFrame.new(0, 25, -8), Color3.fromRGB(40, 40, 42), Enum.Material.Metal)
	WorldKit.part(rig, "CableClamp", Vector3.new(1.6, 0.6, 1.6), CFrame.new(0, 12.1, -8), rust, Enum.Material.CorrodedMetal)

	-- Shaft dressing behind / above
	-- Shaft walls sit outside the parked doors so an open leaf stays visible from the floor.
	WorldKit.part(rig, "ShaftL", Vector3.new(1, 40, 18), CFrame.new(-13.05, 16, -8), Color3.fromRGB(32, 33, 35), Enum.Material.Concrete)
	WorldKit.part(rig, "ShaftR", Vector3.new(1, 40, 18), CFrame.new(13.05, 16, -8), Color3.fromRGB(32, 33, 35), Enum.Material.Concrete)
	local doorGlow = WorldKit.part(cabin, "DoorFill", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 7.2, -2.4), Color3.fromRGB(40, 42, 40), Enum.Material.SmoothPlastic, {
		Transparency = 1,
		CanCollide = false,
	})
	local doorLight = WorldKit.pointLight(doorGlow, Color3.fromRGB(242, 232, 210), 0.42, 14)
	doorLight.Shadows = false

	local hum = WorldKit.sound(cargoPad, "rbxasset://sounds/bass.wav", 0.055, true, 0.45)
	hum:Play()

	leftDoor.Transparency = 0
	rightDoor.Transparency = 0
	doorsOpen = false
	ElevatorSystem.closeDoors(true)
	ElevatorSystem.bindDoorPieces()
	return rig
end

local doorFollowers: { { part: BasePart, door: BasePart, offset: CFrame } } = {}

local function tweenDoor(door: BasePart, cf: CFrame, instant: boolean)
	if instant then
		door.CFrame = cf
	else
		TweenService:Create(door, TweenInfo.new(1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = cf }):Play()
	end
	for _, follower in ipairs(doorFollowers) do
		if follower.door == door and follower.part.Parent then
			local nextCf = cf * follower.offset
			if instant then
				follower.part.CFrame = nextCf
			else
				TweenService:Create(follower.part, TweenInfo.new(1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = nextCf }):Play()
			end
		end
	end
end

function ElevatorSystem.bindDoorPieces()
	table.clear(doorFollowers)
	if not rig or not leftDoor or not rightDoor then
		return
	end
	local function belongs(part: BasePart, door: BasePart): boolean
		if part == door then
			return false
		end
		if part.Name == "DoorPanelL" or part.Name == "DoorSlitL" or string.sub(part.Name, 1, 5) == "DoorL" then
			return door == leftDoor
		end
		if part.Name == "DoorPanelR" or part.Name == "DoorSlitR" or string.sub(part.Name, 1, 5) == "DoorR" then
			return door == rightDoor
		end
		return part:IsDescendantOf(door)
	end
	for _, inst in ipairs(rig:GetDescendants()) do
		if inst:IsA("BasePart") then
			local door = if belongs(inst, leftDoor) then leftDoor elseif belongs(inst, rightDoor) then rightDoor else nil
			if door then
				for _, weld in ipairs(inst:GetChildren()) do
					if weld:IsA("WeldConstraint") then
						weld:Destroy()
					end
				end
				inst.Anchored = true
				inst.CanCollide = false
				table.insert(doorFollowers, {
					part = inst,
					door = door,
					offset = door.CFrame:ToObjectSpace(inst.CFrame),
				})
			end
		end
	end
end

function ElevatorSystem.openDoors(instant: boolean?)
	doorsOpen = true
	leftDoor.Transparency = 0
	rightDoor.Transparency = 0
	leftDoor.CanCollide = false
	rightDoor.CanCollide = false
	tweenDoor(leftDoor, CFrame.new(-9.15, 5.05, -0.55), instant == true)
	tweenDoor(rightDoor, CFrame.new(9.15, 5.05, -0.55), instant == true)
	local snd = WorldKit.sound(leftDoor, "rbxasset://sounds/switch.wav", 0.5, false, 0.7)
	snd:Play()
end

function ElevatorSystem.closeDoors(instant: boolean?)
	doorsOpen = false
	leftDoor.Transparency = 0
	rightDoor.Transparency = 0
	tweenDoor(leftDoor, CFrame.new(-3.15, 5.05, -0.55), instant == true)
	tweenDoor(rightDoor, CFrame.new(3.15, 5.05, -0.55), instant == true)
	task.delay(if instant then 0 else 1.1, function()
		if not doorsOpen then
			leftDoor.CanCollide = true
			rightDoor.CanCollide = true
		end
	end)
	local snd = WorldKit.sound(rightDoor, "rbxasset://sounds/switch.wav", 0.55, false, 0.55)
	snd:Play()
end

function ElevatorSystem.clearCargo()
	for _, model in ipairs(deposited) do
		if model.Parent then
			model:Destroy()
		end
	end
	table.clear(deposited)
	GameState.set("Load", ElevatorSystem.computeLoad())
	GameState.set("LootValue", 0)
end

function ElevatorSystem.depositedModels(): { Model }
	return deposited
end

function ElevatorSystem.stow(model: Model)
	local index = #deposited
	local col = index % 3
	local row = math.floor(index / 3)
	local cf = cargoPad.CFrame * CFrame.new(-2.2 + col * 2.2, 1.1 + row * 0.05, -1.2 + (row % 2) * 1.6)
	model:PivotTo(cf)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.Massless = true
		end
	end
	model:SetAttribute("Stowed", true)
	model:SetAttribute("CarriedBy", 0)
	table.insert(deposited, model)
	model.Parent = rig
	ElevatorSystem.refreshLoad()
end

function ElevatorSystem.computeLoad(): number
	local Players = game:GetService("Players")
	local loadKg = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and ElevatorSystem.isInside(root.Position) then
			loadKg += Constants.PlayerMassKg
			local carried = player:GetAttribute("CarriedWeight")
			if typeof(carried) == "number" then
				loadKg += carried
			end
		end
	end
	for _, model in ipairs(deposited) do
		local w = model:GetAttribute("Weight")
		if typeof(w) == "number" then
			loadKg += w
		end
	end
	return math.floor(loadKg + 0.5)
end

function ElevatorSystem.lootValue(): number
	local value = 0
	for _, model in ipairs(deposited) do
		local v = model:GetAttribute("Value")
		if typeof(v) == "number" then
			value += v
		end
	end
	return value
end

function ElevatorSystem.refreshLoad()
	local loadKg = ElevatorSystem.computeLoad()
	GameState.set("Load", loadKg)
	GameState.set("LootValue", ElevatorSystem.lootValue())
	-- Keep the walkable cabin still. Load and cable read through the status lamp and cable color.
	if cable then
		local cableHealth = tonumber(GameState.getAttr("Cable")) or 100
		cable.Color = Color3.fromRGB(40 + (100 - cableHealth) * 1.4, 36, 38)
	end
	local lamp = cabin and cabin:FindFirstChild("CabinLamp")
	if lamp and lamp:IsA("BasePart") then
		local power = tonumber(GameState.getAttr("Power")) or 100
		lamp.Color = Color3.fromRGB(140 + power, 150 + power * 0.6, 120)
		local light = lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = 0.4 + (power / 100) * 1.4
		end
	end
end

function ElevatorSystem.tick(dt: number, descending: boolean)
	local loadKg = ElevatorSystem.computeLoad()
	GameState.set("Load", loadKg)
	local power = tonumber(GameState.getAttr("Power")) or 0
	local phase = GameState.phase()
	if phase == "RaidOpen" or phase == "CollapseWarning" then
		power -= Constants.RaidPowerDrainPerSecond * dt
	end
	GameState.set("Power", Rules.clamp(power, 0, 100))

	local cableHealth = tonumber(GameState.getAttr("Cable")) or 100
	cableHealth -= Rules.cableDrain(loadKg, dt, descending)
	if power <= 0.5 then
		cableHealth -= 0.35 * dt
	end
	GameState.set("Cable", Rules.clamp(cableHealth, 0, 100))

	local noise = tonumber(GameState.getAttr("Noise")) or 0
	if noise > 0 and (phase == "RaidOpen" or phase == "CollapseWarning") then
		GameState.set("Noise", math.max(0, noise - Constants.NoiseDecayPerSecond * dt))
	end

	ElevatorSystem.refreshLoad()
end

function ElevatorSystem.spendDescentPower()
	local power = tonumber(GameState.getAttr("Power")) or 0
	GameState.set("Power", Rules.clamp(power - Constants.DescentPowerCost, 0, 100))
	local loadKg = ElevatorSystem.computeLoad()
	if Rules.isOverweight(loadKg) then
		local cableHealth = tonumber(GameState.getAttr("Cable")) or 100
		GameState.set("Cable", Rules.clamp(cableHealth - 6, 0, 100))
		GameState.set("Message", "Overweight descent: the cable is screaming.")
	end
end

function ElevatorSystem.restorePower(amount: number)
	local power = tonumber(GameState.getAttr("Power")) or 0
	GameState.set("Power", Rules.clamp(power + amount, 0, 100))
end

function ElevatorSystem.patchCable(amount: number)
	local cableHealth = tonumber(GameState.getAttr("Cable")) or 100
	GameState.set("Cable", Rules.clamp(cableHealth + amount, 0, 100))
end

function ElevatorSystem.allLivingInside(players: { Player }): boolean
	local any = false
	for _, player in ipairs(players) do
		if player:GetAttribute("Downed") == true then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not (root and root:IsA("BasePart") and ElevatorSystem.isInside(root.Position)) then
				return false
			end
			any = true
		else
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				any = true
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not (root and root:IsA("BasePart") and ElevatorSystem.isInside(root.Position)) then
					return false
				end
			end
		end
	end
	return any
end

return ElevatorSystem
