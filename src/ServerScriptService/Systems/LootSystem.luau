local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)
local Constants = require(ReplicatedStorage.Shared.Constants)
local Security = require(script.Parent.Parent.Core.Security)
local GameState = require(script.Parent.Parent.Core.GameStateService)
local WorldKit = require(script.Parent.WorldKit)
local ElevatorSystem = require(script.Parent.ElevatorSystem)
local FloorGenSystem = require(script.Parent.FloorGenSystem)

local LootSystem = {}

local live: { Model } = {}
local carryWeld: { [Player]: WeldConstraint } = {}

local function colorOf(item): Color3
	return Color3.new(item.color[1], item.color[2], item.color[3])
end

local function sizeOf(item): Vector3
	return Vector3.new(item.size[1], item.size[2], item.size[3])
end

local dressLoot: (Model, BasePart, string) -> ()

function LootSystem.clear()
	for _, model in ipairs(live) do
		if model.Parent then
			model:Destroy()
		end
	end
	table.clear(live)
	for player, weld in pairs(carryWeld) do
		if weld.Parent then
			weld:Destroy()
		end
		carryWeld[player] = nil
		player:SetAttribute("Carrying", "")
		player:SetAttribute("CarriedWeight", 0)
	end
end

function LootSystem.spawnFromFloor()
	LootSystem.clear()
	local floor = FloorGenSystem.current()
	if not floor then
		return
	end
	local markers = floor:FindFirstChild("LootMarkers")
	if not markers then
		return
	end
	for _, marker in ipairs(markers:GetChildren()) do
		if marker:IsA("BasePart") then
			local id = marker:GetAttribute("ItemId")
			if typeof(id) == "string" then
				LootSystem.spawn(id, marker.Position)
			end
		end
	end
end

function LootSystem.spawn(itemId: string, position: Vector3): Model?
	local item = ItemConfig.get(itemId)
	if not item then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = item.name
	model:SetAttribute("ItemId", item.id)
	model:SetAttribute("Weight", item.weight)
	model:SetAttribute("Value", item.value)
	model:SetAttribute("Kind", item.kind)
	model:SetAttribute("Stowed", false)
	model:SetAttribute("CarriedBy", 0)

	local size = sizeOf(item)
	local floorY = 0.6 + size.Y * 0.5 + 0.02
	local body = WorldKit.part(model, "Body", size, CFrame.new(position.X, floorY, position.Z), colorOf(item), Enum.Material.Metal)
	body.Anchored = true
	if item.id == "blade" or item.id == "drive" or item.id == "water" or item.id == "toolbox" or item.id == "battery" or item.id == "medkit" then
		body.Material = Enum.Material.Metal
	elseif item.id == "copper" then
		body.Material = Enum.Material.Foil
	elseif item.id == "binder" then
		body.Material = Enum.Material.Cardboard
	end
	dressLoot(model, body, item.id)
	local glow = WorldKit.pointLight(body, colorOf(item), 0.28, 5)
	glow.Shadows = false
	local label = WorldKit.billboard(body, item.name, Color3.fromRGB(230, 220, 190), Vector2.new(2.8, 0.85))
	label.MaxDistance = 10
	label:SetAttribute("UsePrompt", true)
	label.AlwaysOnTop = false
	model.PrimaryPart = body
	model.Parent = FloorGenSystem.current() or workspace
	table.insert(live, model)
	return model
end

local function addDetail(model: Model, body: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
	local piece = WorldKit.part(model, name, size, body.CFrame * offset, color, material, { CanCollide = false })
	piece.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = piece
	weld.Parent = piece
	return piece
end

function dressLoot(model: Model, body: BasePart, itemId: string)
	if itemId == "binder" then
		addDetail(model, body, "Pages", Vector3.new(1.2, 0.22, 1.55), CFrame.new(0, 0.22, 0), Color3.fromRGB(214, 206, 184), Enum.Material.Cardboard)
		addDetail(model, body, "Spine", Vector3.new(0.16, 0.42, 1.8), CFrame.new(-0.62, 0.08, 0), Color3.fromRGB(92, 58, 36), Enum.Material.Wood)
	elseif itemId == "copper" then
		addDetail(model, body, "Coil", Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 0.1, 0), Color3.fromRGB(184, 108, 52), Enum.Material.Foil)
		addDetail(model, body, "Hub", Vector3.new(0.35, 1.35, 0.35), CFrame.new(0, 0.1, 0), Color3.fromRGB(70, 52, 36), Enum.Material.Wood)
	elseif itemId == "water" then
		addDetail(model, body, "Cap", Vector3.new(0.7, 0.22, 0.7), CFrame.new(0.4, 1.0, 0), Color3.fromRGB(40, 70, 96), Enum.Material.SmoothPlastic)
		addDetail(model, body, "Label", Vector3.new(1.4, 0.7, 0.06), CFrame.new(0, 0.1, -0.92), Color3.fromRGB(210, 224, 230), Enum.Material.SmoothPlastic)
	elseif itemId == "toolbox" then
		addDetail(model, body, "Handle", Vector3.new(0.9, 0.16, 0.16), CFrame.new(0, 0.68, 0), Color3.fromRGB(40, 40, 42), Enum.Material.Metal)
		addDetail(model, body, "Latch", Vector3.new(0.28, 0.22, 0.12), CFrame.new(0, 0.1, -0.7), Color3.fromRGB(180, 160, 70), Enum.Material.Metal)
	elseif itemId == "blade" then
		addDetail(model, body, "Face", Vector3.new(2.1, 0.08, 1.3), CFrame.new(0, 0.28, 0), Color3.fromRGB(48, 54, 58), Enum.Material.Metal)
		addDetail(model, body, "Led", Vector3.new(0.16, 0.16, 0.16), CFrame.new(0.9, 0.3, 0.5), Color3.fromRGB(40, 180, 90), Enum.Material.Neon)
	elseif itemId == "drive" then
		addDetail(model, body, "Plate", Vector3.new(0.8, 0.06, 1.1), CFrame.new(0, 0.24, 0), Color3.fromRGB(70, 74, 78), Enum.Material.Metal)
		addDetail(model, body, "Port", Vector3.new(0.35, 0.12, 0.18), CFrame.new(0.3, 0, -0.8), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic)
	elseif itemId == "battery" then
		addDetail(model, body, "TerminalA", Vector3.new(0.28, 0.22, 0.28), CFrame.new(-0.4, 0.7, 0), Color3.fromRGB(180, 60, 48), Enum.Material.Metal)
		addDetail(model, body, "TerminalB", Vector3.new(0.28, 0.22, 0.28), CFrame.new(0.4, 0.7, 0), Color3.fromRGB(40, 40, 42), Enum.Material.Metal)
		addDetail(model, body, "Stripe", Vector3.new(1.5, 0.18, 1.12), CFrame.new(0, 0.1, 0), Color3.fromRGB(30, 90, 60), Enum.Material.SmoothPlastic)
	elseif itemId == "medkit" then
		addDetail(model, body, "CrossV", Vector3.new(0.18, 0.08, 0.55), CFrame.new(0, 0.4, 0), Color3.fromRGB(180, 40, 40), Enum.Material.SmoothPlastic)
		addDetail(model, body, "CrossH", Vector3.new(0.55, 0.08, 0.18), CFrame.new(0, 0.4, 0), Color3.fromRGB(180, 40, 40), Enum.Material.SmoothPlastic)
	end
end

local function findModelFromPart(part: BasePart): Model?
	local current: Instance? = part
	while current do
		if current:IsA("Model") and current:GetAttribute("ItemId") ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

function LootSystem.nearest(player: Player, range: number): Model?
	local root = Security.root(player)
	if not root then
		return nil
	end
	local best: Model? = nil
	local bestDist = range
	for _, model in ipairs(live) do
		if model.Parent and model.PrimaryPart and model:GetAttribute("Stowed") ~= true and (model:GetAttribute("CarriedBy") or 0) == 0 then
			local dist = (model.PrimaryPart.Position - root.Position).Magnitude
			if dist < bestDist then
				bestDist = dist
				best = model
			end
		end
	end
	return best
end

function LootSystem.drop(player: Player)
	local carrying = player:GetAttribute("Carrying")
	if typeof(carrying) ~= "string" or carrying == "" then
		return
	end
	local root = Security.root(player)
	local weld = carryWeld[player]
	if weld then
		weld:Destroy()
		carryWeld[player] = nil
	end
	for _, model in ipairs(live) do
		if model:GetAttribute("CarriedBy") == player.UserId then
			model:SetAttribute("CarriedBy", 0)
			local body = model.PrimaryPart
			if body and root then
				for _, piece in ipairs(model:GetDescendants()) do
					if piece:IsA("BasePart") then
						piece.Anchored = true
						piece.Massless = false
						piece.CanCollide = piece == body
					end
				end
				model:PivotTo(CFrame.new(root.Position + root.CFrame.LookVector * 3 + Vector3.new(0, 0.2, 0)))
			end
		end
	end
	player:SetAttribute("Carrying", "")
	player:SetAttribute("CarriedWeight", 0)
	ElevatorSystem.refreshLoad()
end

function LootSystem.pickup(player: Player, model: Model): boolean
	if player:GetAttribute("Downed") == true then
		return false
	end
	local current = player:GetAttribute("Carrying")
	if typeof(current) == "string" and current ~= "" then
		return false
	end
	if model:GetAttribute("Stowed") == true or (model:GetAttribute("CarriedBy") or 0) ~= 0 then
		return false
	end
	local root = Security.root(player)
	local body = model.PrimaryPart
	if not root or not body then
		return false
	end
	if (body.Position - root.Position).Magnitude > Constants.PickupRange then
		return false
	end

	for _, piece in ipairs(model:GetDescendants()) do
		if piece:IsA("BasePart") then
			piece.Anchored = false
			piece.CanCollide = false
			piece.Massless = true
		end
	end
	model:PivotTo(root.CFrame * CFrame.new(0, 0.4, -2.1))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = body
	weld.Parent = body
	carryWeld[player] = weld
	model:SetAttribute("CarriedBy", player.UserId)
	player:SetAttribute("Carrying", model:GetAttribute("ItemId"))
	player:SetAttribute("CarriedWeight", model:GetAttribute("Weight") or 0)
	ElevatorSystem.refreshLoad()
	return true
end

function LootSystem.tryStow(player: Player): boolean
	local carryingId = player:GetAttribute("Carrying")
	if typeof(carryingId) ~= "string" or carryingId == "" then
		return false
	end
	local root = Security.root(player)
	if not root or not ElevatorSystem.isInside(root.Position) then
		return false
	end
	local carried: Model? = nil
	for _, model in ipairs(live) do
		if model:GetAttribute("CarriedBy") == player.UserId then
			carried = model
			break
		end
	end
	if not carried then
		return false
	end
	local weld = carryWeld[player]
	if weld then
		weld:Destroy()
		carryWeld[player] = nil
	end
	player:SetAttribute("Carrying", "")
	player:SetAttribute("CarriedWeight", 0)

	local item = ItemConfig.get(carryingId)
	if item and item.kind == "Supply" then
		if item.powerRestore then
			ElevatorSystem.restorePower(item.powerRestore)
			GameState.set("Message", player.DisplayName .. " connected the elevator battery.")
		end
		if item.heal then
			local humanoid = Security.humanoid(player)
			if humanoid then
				local factor = 1
				humanoid.Health = math.min(Constants.MaxHealth, humanoid.Health + item.heal * factor)
			end
		end
		carried:Destroy()
		for i, model in ipairs(live) do
			if model == carried then
				table.remove(live, i)
				break
			end
		end
		ElevatorSystem.refreshLoad()
		return true
	end

	ElevatorSystem.stow(carried)
	GameState.set("Message", player.DisplayName .. " secured the cargo in the hold.")
	return true
end

function LootSystem.forgetPlayer(player: Player)
	LootSystem.drop(player)
	carryWeld[player] = nil
end

function LootSystem.bindGlass()
	local floor = FloorGenSystem.current()
	if not floor then
		return
	end
	for _, inst in ipairs(floor:GetDescendants()) do
		if inst:IsA("BasePart") and inst:GetAttribute("Glass") == true then
			inst.Touched:Connect(function(hit)
				local character = hit.Parent
				local player = character and game:GetService("Players"):GetPlayerFromCharacter(character)
				if player and Security.alive(player) then
					if inst:GetAttribute("Cracked") ~= true then
						inst:SetAttribute("Cracked", true)
						GameState.addNoise(Constants.GlassNoise)
						local snd = WorldKit.sound(inst, "rbxasset://sounds/glassbreak.wav", 0.7, false, 1)
						snd:Play()
					end
				end
			end)
		end
	end
end

return LootSystem
