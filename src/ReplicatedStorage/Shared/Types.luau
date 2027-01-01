-- Shared type aliases. Runtime stays untyped tables for Studio compatibility.
export type Phase =
	"Lobby"
	| "Descent"
	| "RaidOpen"
	| "CollapseWarning"
	| "Extracting"
	| "Interfloor"
	| "Results"

export type Outcome = "None" | "Extracted" | "Failed" | "Victory"

export type ItemKind = "Loot" | "Supply" | "Tool"

export type ClassId = "Engineer" | "Hauler" | "Sonar" | "Medic"

return {}
