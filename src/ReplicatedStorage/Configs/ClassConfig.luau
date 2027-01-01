local ClassConfig = {
	Default = "Hauler",
	Order = { "Engineer", "Hauler", "Sonar", "Medic" },
	Classes = {
		Engineer = {
			id = "Engineer",
			name = "Structural Engineer",
			nameZh = "结构工程师",
			blurb = "Lower stability loss when prying a column, and a small cable patch between floors.",
			haulBonus = 0.05,
			columnFactor = 0.7,
			reviveFactor = 1,
			cablePatch = 8,
			sonar = false,
		},
		Hauler = {
			id = "Hauler",
			name = "Heavy Hauler",
			nameZh = "重装搬运工",
			blurb = "Carry slowdown is halved, so heavy cargo still reaches the elevator.",
			haulBonus = 0.5,
			columnFactor = 1,
			reviveFactor = 1,
			cablePatch = 0,
			sonar = false,
		},
		Sonar = {
			id = "Sonar",
			name = "Sonar Scout",
			nameZh = "声呐侦察兵",
			blurb = "Sprint noise is lower, and the collapse window reveals the threat direction.",
			haulBonus = 0.1,
			columnFactor = 1,
			reviveFactor = 1,
			cablePatch = 0,
			sonar = true,
			sprintNoiseFactor = 0.35,
		},
		Medic = {
			id = "Medic",
			name = "Field Medic",
			nameZh = "战地医疗兵",
			blurb = "Revives faster, and field kits restore more health.",
			haulBonus = 0.08,
			columnFactor = 1,
			reviveFactor = 0.55,
			cablePatch = 0,
			sonar = false,
			healFactor = 1.35,
		},
	},
}

function ClassConfig.get(id: string)
	return ClassConfig.Classes[id] or ClassConfig.Classes[ClassConfig.Default]
end

return ClassConfig
