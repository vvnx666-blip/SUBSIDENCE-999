-- Weight is kilograms. Value is settlement score, not Robux.
local ItemConfig = {
	Items = {
		binder = {
			id = "binder",
			name = "Damp Binder",
			nameZh = "受潮档案夹",
			kind = "Loot",
			weight = 4,
			value = 18,
			color = { 0.55, 0.42, 0.28 },
			size = { 1.4, 0.35, 1.8 },
			enabled = true,
		},
		copper = {
			id = "copper",
			name = "Copper Spool",
			nameZh = "铜线轴",
			kind = "Loot",
			weight = 16,
			value = 46,
			color = { 0.72, 0.42, 0.22 },
			size = { 1.5, 1.5, 1.5 },
			enabled = true,
		},
		blade = {
			id = "blade",
			name = "Server Blade",
			nameZh = "服务器刀片",
			kind = "Loot",
			weight = 28,
			value = 90,
			color = { 0.22, 0.24, 0.27 },
			size = { 2.4, 0.45, 1.6 },
			enabled = true,
		},
		drive = {
			id = "drive",
			name = "Blackbox Drive",
			nameZh = "黑匣硬盘",
			kind = "Loot",
			weight = 6,
			value = 120,
			color = { 0.12, 0.13, 0.15 },
			size = { 1.1, 0.4, 1.6 },
			enabled = true,
		},
		water = {
			id = "water",
			name = "Water Crate",
			nameZh = "饮用水箱",
			kind = "Loot",
			weight = 34,
			value = 40,
			color = { 0.28, 0.42, 0.55 },
			size = { 2.2, 1.8, 1.8 },
			enabled = true,
		},
		toolbox = {
			id = "toolbox",
			name = "Locked Toolbox",
			nameZh = "上锁工具箱",
			kind = "Loot",
			weight = 22,
			value = 70,
			color = { 0.55, 0.18, 0.14 },
			size = { 2.0, 1.1, 1.3 },
			enabled = true,
		},
		battery = {
			id = "battery",
			name = "Rig Battery",
			nameZh = "电梯电瓶",
			kind = "Supply",
			weight = 18,
			value = 30,
			powerRestore = 22,
			color = { 0.18, 0.46, 0.32 },
			size = { 1.6, 1.2, 1.1 },
			enabled = true,
		},
		medkit = {
			id = "medkit",
			name = "Field Medkit",
			nameZh = "战地急救包",
			kind = "Supply",
			weight = 5,
			value = 24,
			heal = 35,
			color = { 0.75, 0.78, 0.8 },
			size = { 1.5, 0.7, 1.1 },
			enabled = true,
		},
		prybar = {
			id = "prybar",
			name = "Hydraulic Prybar",
			nameZh = "液压撬棍",
			kind = "Tool",
			weight = 8,
			value = 0,
			color = { 0.35, 0.36, 0.38 },
			size = { 0.3, 0.3, 3.2 },
			enabled = false,
		},
		maggun = {
			id = "maggun",
			name = "Mag-Tether",
			nameZh = "磁力牵引枪",
			kind = "Tool",
			weight = 12,
			value = 0,
			color = { 0.2, 0.45, 0.7 },
			size = { 0.6, 0.6, 2.2 },
			enabled = false,
		},
	},
}

function ItemConfig.get(id: string)
	return ItemConfig.Items[id]
end

function ItemConfig.enabledLootIds(): { string }
	local ids = {}
	for id, item in pairs(ItemConfig.Items) do
		if item.enabled and item.kind ~= "Tool" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

return ItemConfig
