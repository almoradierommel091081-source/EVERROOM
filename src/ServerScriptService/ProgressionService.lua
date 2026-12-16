--[[
	ProgressionService
	Owns building restoration upgrades, floor access checks, progression
	flags and the public state snapshot sent to the client.

	Visual changes are applied by a callback registered by MainServer
	(BuildingBuilder.applyRestoration), so this module has no world code.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))
local RewardConfig = require(Modules:WaitForChild("RewardConfig"))
local ProgressionConfig = require(Modules:WaitForChild("ProgressionConfig"))
local TableUtil = require(Modules:WaitForChild("TableUtil"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local ProgressionService = {}

local visualApplier = nil -- function(profile)
local statePusher = nil -- function(player)

function ProgressionService.setVisualApplier(fn)
	visualApplier = fn
end

function ProgressionService.setStatePusher(fn)
	statePusher = fn
end

local function pushState(player)
	if statePusher then
		statePusher(player)
	end
end

-- Apply the building's visual restoration state for a player's profile.
function ProgressionService.applyVisualsFor(player)
	local profile = DataService.getProfile(player)
	if profile and visualApplier then
		local ok, err = pcall(visualApplier, profile)
		if not ok then
			warn("[EVERROOM] applyRestoration failed: " .. tostring(err))
		end
	end
end

-- Called when a player's data is ready. The entrance is always restored.
function ProgressionService.onPlayerReady(player)
	local profile = DataService.getProfile(player)
	if not profile then
		return
	end
	if not profile.upgrades.entrance then
		profile.upgrades.entrance = true
		DataService.markDirty(player)
	end
	ProgressionService.applyVisualsFor(player)
end

-- Check if a room can be entered (floor upgrade requirement).
-- Returns ok, reasonText.
function ProgressionService.canEnterRoom(player, roomId)
	local cfg = RoomConfig.get(roomId)
	if not cfg then
		return false, "Unknown room."
	end
	local profile = DataService.getProfile(player)
	if not profile then
		return false, "Your data is still loading. Try again in a moment."
	end
	if cfg.requiredUpgrade and not profile.upgrades[cfg.requiredUpgrade] then
		local upgrade = ProgressionConfig.getUpgrade(cfg.requiredUpgrade)
		return false, "locked:" .. (upgrade and upgrade.name or cfg.requiredUpgrade)
	end
	return true
end

--[[
	Restore one building upgrade for a player.
	Returns ok, message, upgrade.
]]
function ProgressionService.restore(player, upgradeId)
	local profile = DataService.getProfile(player)
	if not profile then
		return false, "Your data is still loading. Try again in a moment."
	end
	local upgrade = ProgressionConfig.getUpgrade(upgradeId)
	if not upgrade then
		return false, "Unknown restoration."
	end
	if profile.upgrades[upgradeId] then
		return false, upgrade.name .. " is already restored."
	end
	if upgrade.cost > profile.starbits then
		local missing = upgrade.cost - profile.starbits
		return false, string.format("You need %d more Starbits for %s.", missing, upgrade.name)
	end

	profile.starbits = profile.starbits - upgrade.cost
	profile.upgrades[upgradeId] = true
	DataService.markDirty(player)
	DataService.savePlayer(player, "restore")
	ProgressionService.applyVisualsFor(player)
	pushState(player)
	return true, upgrade.name .. " restored!", upgrade
end

function ProgressionService.hasUpgrade(player, upgradeId)
	local profile = DataService.getProfile(player)
	return profile ~= nil and profile.upgrades[upgradeId] == true
end

function ProgressionService.getFlag(player, flagName)
	local profile = DataService.getProfile(player)
	return profile ~= nil and profile.flags[flagName] or nil
end

function ProgressionService.setFlag(player, flagName, value)
	local profile = DataService.getProfile(player)
	if not profile then
		return
	end
	profile.flags[flagName] = value == nil and true or value
	DataService.markDirty(player)
end

--[[
	Build the public state snapshot for one player.
	The client only ever sees this read-only copy.
]]
function ProgressionService.buildBaseState(player)
	local profile = DataService.getProfile(player)
	if not profile then
		return nil
	end
	local completedRooms = 0
	for roomId in pairs(RoomConfig.Rooms) do
		if profile.completed[roomId] then
			completedRooms = completedRooms + 1
		end
	end
	local memoriesCount = 0
	for _ in pairs(profile.memories) do
		memoriesCount = memoriesCount + 1
	end
	local replayEarned = 0
	if profile.replay.day == RewardConfig.dayString() then
		replayEarned = math.min(profile.replay.earned or 0, RewardConfig.ReplayDailyLimit)
	end
	return {
		starbits = profile.starbits,
		completed = TableUtil.deepCopy(profile.completed),
		memories = TableUtil.deepCopy(profile.memories),
		collectibles = TableUtil.deepCopy(profile.collectibles),
		stars = TableUtil.deepCopy(profile.stars),
		upgrades = TableUtil.deepCopy(profile.upgrades),
		cosmetics = TableUtil.deepCopy(profile.cosmetics),
		flags = TableUtil.deepCopy(profile.flags),
		replay = {
			earned = replayEarned,
			limit = RewardConfig.ReplayDailyLimit,
			reward = RewardConfig.ReplayReward,
		},
		completedRooms = completedRooms,
		totalRooms = #RoomConfig.Order,
		memoriesCount = memoriesCount,
		allRoomsComplete = completedRooms >= #RoomConfig.Order,
		fallbackSession = DataService.isFallback(player),
	}
end

ProgressionService.Config = ProgressionConfig

return ProgressionService
