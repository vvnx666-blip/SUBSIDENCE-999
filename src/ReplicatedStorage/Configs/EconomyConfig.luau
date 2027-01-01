-- Monetization is designed, not live. Today's slice never prompts purchases.
local EconomyConfig = {
	LivePurchases = false,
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

return EconomyConfig
