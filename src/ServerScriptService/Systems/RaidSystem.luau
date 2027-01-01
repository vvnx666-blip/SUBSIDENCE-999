local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Rules = require(ReplicatedStorage.Shared.Rules)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local GameState = require(script.Parent.Parent.Core.GameStateService)
local Security = require(script.Parent.Parent.Core.Security)
local FloorGenSystem = require(script.Parent.FloorGenSystem)
local ThreatSystem = require(script.Parent.ThreatSystem)
local WorldService = require(script.Parent.WorldService)
local WorldKit = require(script.Parent.WorldKit)
local PlayerService = require(script.Parent.PlayerService)
local ElevatorSystem = require(script.Parent.ElevatorSystem)
local KarmaSystem = require(script.Parent.KarmaSystem)

local RaidSystem = {}

local raidStartedAt = 0
local collapseStartedAt = 0
local debrisToken = 0

function RaidSystem.begin()
	raidStartedAt = os.clock()
	collapseStartedAt = 0
	GameState.set("Stability", 100)
	GameState.set("Noise", 0)
	GameState.setPhase("RaidOpen", "The doors are open. Search, weigh cargo, and return before the floor alarm.")
	WorldService.applyRaidMood(false)
end

function RaidSystem.elapsed(): number
	return os.clock() - raidStartedAt
end

function RaidSystem.breakColumn(player: Player)
	local floor = FloorGenSystem.current()
	local column = floor and floor:FindFirstChild("SupportColumn")
	if not column or not column:IsA("BasePart") then
		return false
	end
	if column:GetAttribute("Broken") == true then
		return false
	end
	if not Security.near(player, column.Position, Constants.InteractRange) then
		return false
	end
	local classInfo = ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler"))
	FloorGenSystem.breakColumn()
	local hit = Constants.ColumnStabilityHit * (classInfo.columnFactor or 1)
	GameState.damageStability(hit)
	GameState.addNoise(28)
	KarmaSystem.add(player, "Chaos", 8)
	GameState.set("Message", player.DisplayName .. " removed a support column. Stability dropped.")
	return true
end

local function dropDebris()
	local floor = FloorGenSystem.current()
	if not floor then
		return
	end
	local x = math.random(-20, 30)
	local z = math.random(10, 90)
	local chunk = WorldKit.part(floor, "FallingDebris", Vector3.new(1.6, 1.1, 1.4), CFrame.new(x, 12, z), Color3.fromRGB(100, 94, 86), Enum.Material.Concrete, {
		Anchored = false,
		CanCollide = true,
	})
	chunk.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			PlayerService.hurt(player, Constants.DebrisDamage, true)
		end
	end)
	task.delay(6, function()
		if chunk.Parent then
			chunk:Destroy()
		end
	end)
end

function RaidSystem.beginCollapse()
	if GameState.phase() == "CollapseWarning" then
		return
	end
	collapseStartedAt = os.clock()
	GameState.setPhase("CollapseWarning", "The structure is failing. Return to the elevator and pull the lever.")
	GameState.set("Timer", Constants.CollapseSeconds)
	FloorGenSystem.setEmergency(true)
	WorldService.applyRaidMood(true)
	ThreatSystem.wake()
	local floor = FloorGenSystem.current()
	if floor then
		local dustAnchor = floor:FindFirstChild("Carpet")
		if dustAnchor and dustAnchor:IsA("BasePart") and not dustAnchor:FindFirstChild("CollapseDust") then
			local dust = Instance.new("ParticleEmitter")
			dust.Name = "CollapseDust"
			dust.Rate = 28
			dust.Lifetime = NumberRange.new(1.4, 2.4)
			dust.Speed = NumberRange.new(1, 3)
			dust.SpreadAngle = Vector2.new(40, 40)
			dust.Size = NumberSequence.new(0.4, 1.2)
			dust.Transparency = NumberSequence.new(0.35, 1)
			dust.Color = ColorSequence.new(Color3.fromRGB(120, 112, 100))
			dust.Parent = dustAnchor
		end
	end
	debrisToken += 1
	local token = debrisToken
	task.spawn(function()
		while token == debrisToken and GameState.phase() == "CollapseWarning" do
			dropDebris()
			task.wait(2.4)
		end
	end)
	local alarm = WorldKit.sound(workspace, "rbxasset://sounds/electronicpingshort.wav", 0.7, false, 0.6)
	alarm:Play()
end

function RaidSystem.tick()
	local phase = GameState.phase()
	if phase == "RaidOpen" then
		local stability = tonumber(GameState.getAttr("Stability")) or 100
		local noise = tonumber(GameState.getAttr("Noise")) or 0
		-- Slow structural fatigue so a stalled raid still turns.
		GameState.set("Stability", math.max(0, stability - 0.035))
		if Rules.shouldWarn(tonumber(GameState.getAttr("Stability")) or 100, noise, RaidSystem.elapsed()) then
			RaidSystem.beginCollapse()
		end
		-- Sprint noise
		for _, player in ipairs(Players:GetPlayers()) do
			local humanoid = Security.humanoid(player)
			local root = Security.root(player)
			if humanoid and root and humanoid.MoveDirection.Magnitude > 0.1 and humanoid.WalkSpeed > Constants.WalkSpeed + 1 then
				if not ElevatorSystem.isInside(root.Position) then
					local classInfo = ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler"))
					local factor = classInfo.sprintNoiseFactor or 1
					GameState.addNoise(Constants.SprintNoise * factor * 0.08)
				end
			end
		end
	elseif phase == "CollapseWarning" then
		local left = Constants.CollapseSeconds - (os.clock() - collapseStartedAt)
		GameState.set("Timer", math.max(0, math.ceil(left)))
		if left <= 0 then
			return "Timeout"
		end
	end
	return nil
end

function RaidSystem.stopDebris()
	debrisToken += 1
end

return RaidSystem
