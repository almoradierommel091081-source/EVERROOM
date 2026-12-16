--[[
	ProgressionConfig
	Building restoration upgrades and room access rules.

	Total restoration cost: 100 + 125 + 150 + 180 = 555 Starbits.
	The Entrance is always free.
]]

local ProgressionConfig = {}

ProgressionConfig.Order = { "entrance", "staircase", "memory_hall", "floor2", "floor3" }

ProgressionConfig.Upgrades = {
	entrance = {
		id = "entrance",
		name = "Entrance",
		cost = 0,
		order = 1,
		description = "Sweep the dust and light the welcome area.",
	},
	staircase = {
		id = "staircase",
		name = "Restore Staircase",
		cost = 100,
		order = 2,
		description = "Repair the grand staircase so you can walk up to the second floor.",
	},
	memory_hall = {
		id = "memory_hall",
		name = "Restore Memory Hall",
		cost = 125,
		order = 3,
		description = "Uncover the Memory displays and fill the hall with soft light.",
	},
	floor2 = {
		id = "floor2",
		name = "Unlock Second Floor",
		cost = 150,
		order = 4,
		description = "Open the doors of Rooms 5, 6 and 7.",
	},
	floor3 = {
		id = "floor3",
		name = "Unlock Third Floor",
		cost = 180,
		order = 5,
		description = "Open the doors of Rooms 8, 9 and 10, and the Moonlight Attic door.",
	},
}

ProgressionConfig.TotalCost = 555

-- Floor access: ground floor is always open. Floor 2 and 3 need an upgrade.
ProgressionConfig.FloorUpgrade = {
	[1] = nil,
	[2] = "floor2",
	[3] = "floor3",
}

-- Removed barriers: stairs to floor 2 need the staircase; stairs to floor 3 need floor3.
ProgressionConfig.StairUpgrade = {
	[2] = "staircase",
	[3] = "floor3",
}

function ProgressionConfig.getUpgrade(upgradeId)
	return ProgressionConfig.Upgrades[upgradeId]
end

function ProgressionConfig.getFloorUpgrade(floor)
	return ProgressionConfig.FloorUpgrade[floor]
end

return ProgressionConfig
