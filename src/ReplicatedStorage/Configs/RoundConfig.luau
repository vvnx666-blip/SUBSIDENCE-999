local Constants = require(script.Parent.Parent.Shared.Constants)

-- Today's slice uses Demo. Full-game numbers stay here for later systems.
local RoundConfig = {
	Mode = "Demo",
	Exits = Constants.DemoExits,
	MaxFloor = Constants.DemoMaxFloor,
	AllowContinueAfterExtract = true,
	RequireAllReady = true,
	FriendlyFire = false,
	DataStoreEnabled = false,
}

function RoundConfig.exitsForMode(): number
	if RoundConfig.Mode == "Full" then
		return Constants.FullExitsPerSector
	end
	return RoundConfig.Exits
end

return RoundConfig
