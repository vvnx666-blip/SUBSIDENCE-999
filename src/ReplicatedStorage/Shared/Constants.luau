-- Shared tunables for the public release and the full-game framework.
local Constants = {
	GameName = "SUBSIDENCE 999",
	GameNameZh = "沉降大楼：999层深渊",

	MaxPlayers = 4,
	MinPlayersToStart = 1,

	-- Full game: 10 exits per 99-floor sector. The public release currently opens 3 exits and floors 1-3.
	FullExitsPerSector = 10,
	OpenExits = 3,
	OpenMaxFloor = 3,
	SectorSize = 99,
	CheckpointEvery = 100,

	MaxLoadKg = 420,
	SafeLoadRatio = 0.82,
	PlayerMassKg = 72,

	StartPower = 100,
	StartCable = 100,
	DescentPowerCost = 7,
	RaidPowerDrainPerSecond = 0.12,
	OverloadCableDrainPerSecond = 1.6,

	WalkSpeed = 14,
	SprintSpeed = 22,
	CarrySlowPerKg = 0.045,
	MinWalkSpeed = 8,

	InteractRange = 12,
	PickupRange = 10,
	ReviveRange = 8,
	ReviveSeconds = 3.2,

	LobbyCountdown = 0,
	DescentSeconds = 8,
	RaidSoftSeconds = 150,
	CollapseSeconds = 45,
	InterfloorSeconds = 18,
	DownedSeconds = 22,
	FirstHitIFrames = 2.4,
	FirstHitDamage = 22,
	ChaseHitDamage = 16,
	DebrisDamage = 12,

	StabilityWarn = 30,
	ColumnStabilityHit = 38,
	GlassNoise = 14,
	SprintNoise = 3,
	NoiseWake = 72,
	NoiseDecayPerSecond = 6,

	ThreatWalkSpeed = 11,
	ThreatChaseSpeed = 17.5,
	ThreatSight = 46,

	MaxHealth = 100,
	ReviveHealth = 48,
}

return Constants
