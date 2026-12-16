--[[
	DataConfig
	Player data layout, versioning and DataStore settings.
]]

local DataConfig = {}

DataConfig.DataStoreName = "EVERROOM_PlayerData"
DataConfig.CurrentVersion = 1

DataConfig.AutosaveInterval = 120 -- seconds
DataConfig.LoadRetries = 3
DataConfig.RetryDelay = 1.5 -- seconds between load attempts
DataConfig.SaveRetries = 2
DataConfig.RequestBudget = 60 -- used with DataStoreService:SetV2? not needed; documented only

-- Returns a fresh default profile for a new player.
function DataConfig.newProfile()
	return {
		version = DataConfig.CurrentVersion,
		starbits = 0,
		completed = {}, -- [roomId] = completion count
		memories = {}, -- [memoryId] = true
		collectibles = {}, -- [hiddenId] = true
		stars = {}, -- [roomId] = { [1] = true, [2] = true, [3] = true }
		upgrades = { entrance = true },
		cosmetics = {}, -- [cosmeticId] = true
		flags = {}, -- [flagName] = true / number / string
		replay = { day = "", earned = 0, rooms = {} }, -- rooms[roomId] = replays used today
		stats = { roomsCompleted = 0, hiddenFound = 0, playSeconds = 0 },
	}
end

-- Fill in any missing fields after loading older data.
-- Keeps every existing value so valid data is never replaced by defaults.
function DataConfig.reconcile(data)
	local defaults = DataConfig.newProfile()
	if type(data) ~= "table" then
		return defaults
	end

	for key, value in pairs(defaults) do
		if data[key] == nil or type(data[key]) ~= type(value) then
			data[key] = value
		end
	end

	-- Nested tables: make sure required fields exist.
	for _, key in ipairs({ "upgrades", "flags", "replay", "stats", "completed", "memories", "collectibles", "stars", "cosmetics" }) do
		if type(data[key]) ~= "table" then
			data[key] = defaults[key]
		end
	end
	if type(data.replay.rooms) ~= "table" then
		data.replay.rooms = {}
	end
	if type(data.replay.earned) ~= "number" then
		data.replay.earned = 0
	end
	if type(data.replay.day) ~= "string" then
		data.replay.day = ""
	end

	-- The entrance is always unlocked.
	data.upgrades.entrance = true

	-- Clamp numbers to safe values.
	if type(data.starbits) ~= "number" or data.starbits ~= data.starbits then
		data.starbits = 0
	end
	data.starbits = math.max(0, math.floor(data.starbits))

	return data
end

-- Migration hook. Each step upgrades data.version by one.
DataConfig.Migrations = {
	-- [1] = function(data) ... return data end, -- future migrations go here
}

function DataConfig.migrate(data)
	if type(data) ~= "table" then
		return DataConfig.newProfile()
	end
	local version = tonumber(data.version) or 0
	data.version = version
	while data.version < DataConfig.CurrentVersion do
		local nextVersion = data.version + 1
		local migrate = DataConfig.Migrations[data.version]
		if migrate then
			local ok, result = pcall(migrate, data)
			if ok and type(result) == "table" then
				data = result
			end
		end
		data.version = nextVersion
	end
	return DataConfig.reconcile(data)
end

return DataConfig
