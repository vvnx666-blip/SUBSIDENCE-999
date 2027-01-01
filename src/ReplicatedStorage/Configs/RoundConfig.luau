local Constants = require(script.Parent.Parent.Shared.Constants)

-- Public release currently opens floors 1-3. Full-game numbers stay here for later floors.
local RoundConfig = {
	Mode = "Open",
	Exits = Constants.OpenExits,
	MaxFloor = Constants.OpenMaxFloor,
	AllowContinueAfterExtract = true,
	RequireAllReady = true,
	FriendlyFire = false,
	DataStoreEnabled = true,
}

function RoundConfig.exitsForMode(): number
	if RoundConfig.Mode == "Full" then
		return Constants.FullExitsPerSector
	end
	return RoundConfig.Exits
end

return RoundConfig
