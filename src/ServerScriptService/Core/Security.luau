local Security = {}

local stamps: { [string]: number } = {}

function Security.rateLimit(player: Player, key: string, cooldown: number): boolean
	local id = tostring(player.UserId) .. ":" .. key
	local now = os.clock()
	local last = stamps[id]
	if last and now - last < cooldown then
		return false
	end
	stamps[id] = now
	return true
end

function Security.root(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

function Security.humanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid
end

function Security.near(player: Player, position: Vector3, maxDist: number): boolean
	local root = Security.root(player)
	if not root then
		return false
	end
	return (root.Position - position).Magnitude <= maxDist
end

function Security.alive(player: Player): boolean
	local humanoid = Security.humanoid(player)
	return humanoid ~= nil and humanoid.Health > 0 and player:GetAttribute("Downed") ~= true
end

function Security.clear(player: Player)
	local prefix = tostring(player.UserId) .. ":"
	for key in pairs(stamps) do
		if string.sub(key, 1, #prefix) == prefix then
			stamps[key] = nil
		end
	end
end

return Security
