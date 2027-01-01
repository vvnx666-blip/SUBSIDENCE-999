-- Kinematic clerk. Anchored motion avoids custom-rig physics failures in an unplayed Studio build.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Security = require(script.Parent.Parent.Core.Security)
local GameState = require(script.Parent.Parent.Core.GameStateService)
local WorldKit = require(script.Parent.WorldKit)
local ElevatorSystem = require(script.Parent.ElevatorSystem)
local FloorGenSystem = require(script.Parent.FloorGenSystem)
local PlayerService = require(script.Parent.PlayerService)
local LootSystem = require(script.Parent.LootSystem)

local ThreatSystem = {}

local model: Model?
local awake = false
local firstHit: { [number]: boolean } = {}
local chaseToken = 0
local hitClock: { [number]: number } = {}

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function buildClerk(position: Vector3): Model
	local clerk = Instance.new("Model")
	clerk.Name = "NightClerk"

	local root = WorldKit.part(clerk, "HumanoidRootPart", Vector3.new(1.6, 2, 1), CFrame.new(position), Color3.fromRGB(16, 16, 18), Enum.Material.SmoothPlastic, {
		Transparency = 1,
		CanCollide = false,
	})
	local torso = WorldKit.part(clerk, "Torso", Vector3.new(2.1, 2.6, 1.1), CFrame.new(position + Vector3.new(0, 0.4, 0)), Color3.fromRGB(22, 22, 24), Enum.Material.Fabric, { CanCollide = false })
	local head = WorldKit.part(clerk, "Head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(position + Vector3.new(0, 2.2, 0)), Color3.fromRGB(186, 176, 164), Enum.Material.SmoothPlastic, { CanCollide = false })
	local armL = WorldKit.part(clerk, "ArmL", Vector3.new(0.55, 2.8, 0.55), CFrame.new(position + Vector3.new(-1.4, 0.2, 0)), Color3.fromRGB(20, 20, 22), Enum.Material.Fabric, { CanCollide = false })
	local armR = WorldKit.part(clerk, "ArmR", Vector3.new(0.55, 2.8, 0.55), CFrame.new(position + Vector3.new(1.4, 0.2, 0)), Color3.fromRGB(20, 20, 22), Enum.Material.Fabric, { CanCollide = false })
	local legL = WorldKit.part(clerk, "LegL", Vector3.new(0.7, 2.2, 0.7), CFrame.new(position + Vector3.new(-0.45, -1.8, 0)), Color3.fromRGB(18, 18, 20), Enum.Material.Fabric, { CanCollide = false })
	local legR = WorldKit.part(clerk, "LegR", Vector3.new(0.7, 2.2, 0.7), CFrame.new(position + Vector3.new(0.45, -1.8, 0)), Color3.fromRGB(18, 18, 20), Enum.Material.Fabric, { CanCollide = false })
	local eyeL = WorldKit.part(clerk, "EyeL", Vector3.new(0.22, 0.18, 0.12), CFrame.new(position + Vector3.new(-0.28, 2.3, -0.62)), Color3.fromRGB(255, 60, 40), Enum.Material.Neon, { CanCollide = false })
	local eyeR = WorldKit.part(clerk, "EyeR", Vector3.new(0.22, 0.18, 0.12), CFrame.new(position + Vector3.new(0.28, 2.3, -0.62)), Color3.fromRGB(255, 60, 40), Enum.Material.Neon, { CanCollide = false })
	WorldKit.pointLight(eyeL, Color3.fromRGB(255, 50, 30), 0.9, 10)

	weld(root, torso)
	weld(root, head)
	weld(root, armL)
	weld(root, armR)
	weld(root, legL)
	weld(root, legR)
	weld(head, eyeL)
	weld(head, eyeR)

	clerk.PrimaryPart = root
	clerk.Parent = FloorGenSystem.current() or workspace
	return clerk
end

function ThreatSystem.clear()
	chaseToken += 1
	awake = false
	GameState.set("ThreatAwake", false)
	if model then
		model:Destroy()
		model = nil
	end
	table.clear(firstHit)
	table.clear(hitClock)
end

function ThreatSystem.spawnDormant()
	ThreatSystem.clear()
	local nest = Vector3.new(8, 3.2, 92)
	local floor = FloorGenSystem.current()
	local marker = floor and floor:FindFirstChild("ThreatNest")
	if marker and marker:IsA("BasePart") then
		nest = marker.Position + Vector3.new(0, 3, 0)
	end
	model = buildClerk(nest)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Transparency = 0.45
		end
	end
end

local function nearestTarget(): (Player?, BasePart?)
	local clerk = model
	local primary = clerk and clerk.PrimaryPart
	if not clerk or not primary then
		return nil, nil
	end
	local best: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDist = 80
	for _, player in ipairs(Players:GetPlayers()) do
		if Security.alive(player) then
			local root = Security.root(player)
			if root and not ElevatorSystem.isInside(root.Position) then
				local dist = (root.Position - primary.Position).Magnitude
				if dist < bestDist then
					bestDist = dist
					best = player
					bestRoot = root
				end
			end
		end
	end
	return best, bestRoot
end

local function strike(player: Player)
	local now = os.clock()
	if hitClock[player.UserId] and now - hitClock[player.UserId] < 1.4 then
		return
	end
	hitClock[player.UserId] = now
	local root = Security.root(player)
	if not firstHit[player.UserId] then
		firstHit[player.UserId] = true
		PlayerService.hurt(player, Constants.FirstHitDamage, true)
		LootSystem.drop(player)
		GameState.set("Message", "The night clerk caught you. Sprint free and run back to the elevator.")
		if root and model and model.PrimaryPart then
			local away = root.Position - model.PrimaryPart.Position
			if away.Magnitude > 0.1 then
				root.AssemblyLinearVelocity = away.Unit * 38 + Vector3.new(0, 16, 0)
			end
		end
	else
		PlayerService.hurt(player, Constants.ChaseHitDamage, true)
	end
end

function ThreatSystem.wake()
	if awake or not model or not model.PrimaryPart then
		return
	end
	awake = true
	GameState.set("ThreatAwake", true)
	if GameState.phase() ~= "CollapseWarning" then
		GameState.set("Message", "The floor is creaking. The night clerk is awake.")
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Transparency = 0
		end
	end
	local snd = WorldKit.sound(model.PrimaryPart, "rbxasset://sounds/HalloweenGhost.wav", 0.75, false, 0.7)
	snd:Play()

	chaseToken += 1
	local token = chaseToken
	task.spawn(function()
		while token == chaseToken and awake do
			local dt = RunService.Heartbeat:Wait()
			local clerk = model
			local primary = clerk and clerk.PrimaryPart
			if not clerk or not primary then
				break
			end
			local _, targetRoot = nearestTarget()
			local goal = if targetRoot then targetRoot.Position else Vector3.new(0, 3.2, 8)
			-- Stop at the elevator mouth. The cabin stays safe.
			if goal.Z < 3 then
				goal = Vector3.new(goal.X, 3.2, 3.2)
			end
			local pos = primary.Position
			local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
			if flat.Magnitude > 0.4 then
				local step = math.min(flat.Magnitude, Constants.ThreatChaseSpeed * dt)
				local nextPos = pos + flat.Unit * step
				local look = CFrame.lookAt(Vector3.new(nextPos.X, 3.2, nextPos.Z), Vector3.new(goal.X, 3.2, goal.Z))
				if clerk.Parent and clerk.PrimaryPart then
					clerk:PivotTo(look)
				end
			end
			if targetRoot and clerk.PrimaryPart and (targetRoot.Position - clerk.PrimaryPart.Position).Magnitude < 4.2 then
				local player = Players:GetPlayerFromCharacter(targetRoot.Parent)
				if player then
					strike(player)
				end
			end
		end
	end)
end

function ThreatSystem.isAwake(): boolean
	return awake
end

return ThreatSystem
