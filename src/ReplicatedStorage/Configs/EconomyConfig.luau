-- Points buy characters. Robux products stay off.
local EconomyConfig = {
	LivePurchases = false,
	StartingPoints = 60,
	ClassPrices = {
		Hauler = 0,
		Engineer = 80,
		Medic = 100,
		Sonar = 140,
	},
	Products = {
		RescueTether = { robux = 79, enabled = false },
		ExtraExit = { robux = 79, enabled = false },
		MagSalvage = { robux = 49, enabled = false },
	},
	Gamepasses = {
		HeavyEngineerVip = { robux = 399, enabled = false },
		RigLivery = { robux = 149, enabled = false },
	},
}

function EconomyConfig.priceOf(classId: string): number
	return EconomyConfig.ClassPrices[classId] or 0
end

function EconomyConfig.payout(outcome: string, score: number): number
	if outcome == "Victory" or outcome == "Extracted" then
		return 20 + math.floor(math.max(0, score) / 4)
	end
	return 8
end

return EconomyConfig
