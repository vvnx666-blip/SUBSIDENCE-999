-- Hidden karma. Recorded now, endings resolve in later slices.
local KarmaSystem = {}

local data: { [number]: { Humanity: number, Corruption: number, Chaos: number } } = {}

local function bag(player: Player)
	local row = data[player.UserId]
	if not row then
		row = { Humanity = 50, Corruption = 0, Chaos = 0 }
		data[player.UserId] = row
	end
	return row
end

function KarmaSystem.ensure(player: Player)
	local row = bag(player)
	player:SetAttribute("Humanity", row.Humanity)
	player:SetAttribute("Corruption", row.Corruption)
	player:SetAttribute("Chaos", row.Chaos)
end

function KarmaSystem.add(player: Player, key: string, amount: number)
	local row = bag(player)
	if key == "Humanity" or key == "Corruption" or key == "Chaos" then
		row[key] = math.clamp(row[key] + amount, 0, 100)
		player:SetAttribute(key, row[key])
	end
end

function KarmaSystem.snapshot(player: Player)
	return bag(player)
end

function KarmaSystem.resolveEnding(reachedFloor: number, player: Player): string
	local row = bag(player)
	if reachedFloor >= 999 and row.Humanity >= 70 then
		return "A_DawnElevator"
	end
	if row.Corruption >= 80 then
		return "B_AbyssClaim"
	end
	if row.Humanity <= 25 and reachedFloor >= 999 then
		return "C_LoneSurvivor"
	end
	return "None"
end

return KarmaSystem
