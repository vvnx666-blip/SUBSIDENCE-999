local ClassConfig = {
	Default = "Hauler",
	Order = { "Engineer", "Hauler", "Sonar", "Medic" },
	Classes = {
		Engineer = {
			id = "Engineer",
			nameZh = "结构工程师",
			blurb = "撬承重时稳定度损失更低，整备时能小修缆绳。",
			haulBonus = 0.05,
			columnFactor = 0.7,
			reviveFactor = 1,
			cablePatch = 8,
			sonar = false,
		},
		Hauler = {
			id = "Hauler",
			nameZh = "重装搬运工",
			blurb = "负重减速减半，适合把重货搬回电梯。",
			haulBonus = 0.5,
			columnFactor = 1,
			reviveFactor = 1,
			cablePatch = 0,
			sonar = false,
		},
		Sonar = {
			id = "Sonar",
			nameZh = "声呐侦察兵",
			blurb = "冲刺噪音更低，坍塌时能感到威胁方位。",
			haulBonus = 0.1,
			columnFactor = 1,
			reviveFactor = 1,
			cablePatch = 0,
			sonar = true,
			sprintNoiseFactor = 0.35,
		},
		Medic = {
			id = "Medic",
			nameZh = "战地医疗兵",
			blurb = "拉人更快，急救包效果更好。",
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
