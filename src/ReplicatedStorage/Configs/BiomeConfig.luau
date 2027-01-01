-- Full biome table. Only AbandonedOffice is open in the current public release.
local BiomeConfig = {
	ActiveId = "AbandonedOffice",
	Biomes = {
		{
			id = "AbandonedOffice",
			nameZh = "废弃写字楼",
			floors = { 1, 99 },
			enabled = true,
			fogColor = { 0.38, 0.4, 0.42 },
			ambient = { 0.08, 0.09, 0.1 },
			threat = "NightClerk",
			notes = "剥落墙漆、生锈铁柜、闪烁冷白荧光。承重破坏会唤醒夜班职员。",
		},
		{
			id = "FloodedTransit",
			nameZh = "淹没地铁与排水层",
			floors = { 100, 199 },
			enabled = false,
			threat = "Undertow",
			notes = "浮力、漏电、涨潮。",
		},
		{
			id = "ColdStorage",
			nameZh = "工业冷库",
			floors = { 200, 299 },
			enabled = false,
			threat = "Frostbite",
			notes = "低摩擦冰面与体温流失。",
		},
		{
			id = "BoilerFoundry",
			nameZh = "高温冶炼与锅炉层",
			floors = { 300, 399 },
			enabled = false,
			threat = "PressureBurst",
			notes = "煤气罐、过热金属、蒸汽推力。",
		},
		{
			id = "FungalGreenhouse",
			nameZh = "真菌与温室层",
			floors = { 400, 499 },
			enabled = false,
			threat = "SporeHost",
			notes = "弹力菌垫、毒雾、藤蔓封门。",
		},
		{
			id = "ZeroGLab",
			nameZh = "无重力科研区",
			floors = { 500, 599 },
			enabled = false,
			threat = "SonicHound",
			notes = "间歇失重与声波猎犬。",
		},
		{
			id = "MirrorInversion",
			nameZh = "倒置镜像空间",
			floors = { 600, 699 },
			enabled = false,
			threat = "CeilingDrop",
			notes = "局部重力反转。",
		},
		{
			id = "NeonRuin",
			nameZh = "霓虹赛博废墟",
			floors = { 700, 799 },
			enabled = false,
			threat = "EmpWraith",
			notes = "电磁干扰，手电间歇失灵。",
		},
		{
			id = "CrystalMantle",
			nameZh = "晶化矿洞与地核边缘",
			floors = { 800, 899 },
			enabled = false,
			threat = "Quake",
			notes = "周期地震震飞未固定物资。",
		},
		{
			id = "AbyssSingularity",
			nameZh = "深渊奇点",
			floors = { 900, 999 },
			enabled = false,
			threat = "Composite",
			notes = "叠加前序灾难，999 层逃生井。",
		},
	},
}

function BiomeConfig.forFloor(floor: number)
	for _, biome in ipairs(BiomeConfig.Biomes) do
		if floor >= biome.floors[1] and floor <= biome.floors[2] then
			return biome
		end
	end
	return BiomeConfig.Biomes[1]
end

function BiomeConfig.active()
	for _, biome in ipairs(BiomeConfig.Biomes) do
		if biome.id == BiomeConfig.ActiveId then
			return biome
		end
	end
	return BiomeConfig.Biomes[1]
end

return BiomeConfig
