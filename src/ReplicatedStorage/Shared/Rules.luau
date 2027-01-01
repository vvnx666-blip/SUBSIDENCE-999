-- Pure round math. Server uses these; no Roblox services.
local Constants = require(script.Parent.Constants)

local Rules = {}

function Rules.clamp(n: number, lo: number, hi: number): number
	if n < lo then
		return lo
	end
	if n > hi then
		return hi
	end
	return n
end

function Rules.safeLoadKg(): number
	return Constants.MaxLoadKg * Constants.SafeLoadRatio
end

function Rules.isOverweight(loadKg: number): boolean
	return loadKg > Rules.safeLoadKg()
end

function Rules.cableDrain(loadKg: number, dt: number, descending: boolean): number
	if not descending then
		return 0
	end
	local safe = Rules.safeLoadKg()
	if loadKg <= safe then
		return 0
	end
	local over = (loadKg - safe) / math.max(1, Constants.MaxLoadKg - safe)
	return Constants.OverloadCableDrainPerSecond * (0.45 + over) * dt
end

function Rules.carrySpeed(base: number, carriedKg: number, haulBonus: number): number
	local slow = carriedKg * Constants.CarrySlowPerKg * (1 - haulBonus)
	return math.max(Constants.MinWalkSpeed, base - slow)
end

function Rules.scoreForExtract(lootValue: number, floor: number, cable: number, survivors: number): number
	local floorBonus = floor * 40
	local cableBonus = math.floor(cable * 0.8)
	local crewBonus = survivors * 25
	return math.max(0, math.floor(lootValue + floorBonus + cableBonus + crewBonus))
end

function Rules.shouldWarn(stability: number, noise: number, raidElapsed: number): boolean
	return stability <= Constants.StabilityWarn
		or noise >= Constants.NoiseWake
		or raidElapsed >= Constants.RaidSoftSeconds
end

function Rules.demoFloorCap(): number
	return Constants.DemoMaxFloor
end

return Rules
