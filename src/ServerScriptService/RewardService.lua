--[[
	RewardService
	The only place that awards Starbits, Memories, stars and hidden
	collectibles. Everything here is server-authoritative.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))
local RewardConfig = require(Modules:WaitForChild("RewardConfig"))
local TableUtil = require(Modules:WaitForChild("TableUtil"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local RewardService = {}

local function ensureStars(profile, roomId)
	if type(profile.stars[roomId]) ~= "table" then
		profile.stars[roomId] = {}
	end
	return profile.stars[roomId]
end

local function setStar(profile, roomId, starIndex)
	local stars = ensureStars(profile, roomId)
	if stars[starIndex] then
		return false -- already earned
	end
	stars[starIndex] = true
	return true
end

-- Reset the daily replay counter when the UTC day changes.
local function ensureReplayDay(profile)
	local today = RewardConfig.dayString()
	if profile.replay.day ~= today then
		profile.replay.day = today
		profile.replay.earned = 0
		profile.replay.rooms = {}
	end
end

local function countCompletedRooms(profile)
	local total = 0
	for roomId in pairs(RoomConfig.Rooms) do
		if profile.completed[roomId] then
			total = total + 1
		end
	end
	return total
end
RewardService.countCompletedRooms = countCompletedRooms

function RewardService.getStars(profile, roomId)
	return TableUtil.shallowCopy(profile.stars[roomId] or {})
end

function RewardService.getReplayEarnedToday(profile)
	if profile.replay.day ~= RewardConfig.dayString() then
		return 0
	end
	return math.min(profile.replay.earned, RewardConfig.ReplayDailyLimit)
end

--[[
	Award a completed room.
	context = { masteryAchieved = bool, elapsed = number }
	Returns nil when the player's data is not ready, otherwise a result table:
	{
		isFirstCompletion, rewardFirst, rewardReplay, starbits, replayCapped,
		memoryId, memoryName, memoryNew, masteryAchieved, masteryNew,
		stars = { [1] = bool, [2] = bool, [3] = bool },
		memoriesCount, completedRooms,
	}
]]
function RewardService.awardRoomComplete(player, roomId, context)
	local profile = DataService.getProfile(player)
	local cfg = RoomConfig.get(roomId)
	if not profile or not cfg then
		return nil
	end
	context = context or {}
	ensureReplayDay(profile)

	local result = {
		isFirstCompletion = false,
		rewardFirst = 0,
		rewardReplay = 0,
		starbits = 0,
		replayCapped = false,
		memoryId = cfg.memoryId,
		memoryName = cfg.memoryName,
		memoryNew = false,
		masteryAchieved = context.masteryAchieved == true,
		masteryNew = false,
		memoriesCount = 0,
		completedRooms = 0,
	}

	local isFirst = profile.completed[roomId] == nil
	if isFirst then
		result.isFirstCompletion = true
		profile.completed[roomId] = 1
		profile.stats.roomsCompleted = countCompletedRooms(profile)

		-- First-completion Starbits (once per room).
		local reward = RewardConfig.getFirstReward(roomId)
		profile.starbits = profile.starbits + reward
		result.rewardFirst = reward
		result.starbits = reward

		-- Memory (once per room).
		if not profile.memories[cfg.memoryId] then
			profile.memories[cfg.memoryId] = true
			result.memoryNew = true
		end

		-- Star 1: complete the room.
		setStar(profile, roomId, RewardConfig.StarComplete)
	else
		profile.completed[roomId] = (profile.completed[roomId] or 0) + 1

		-- Small replay reward, capped per day.
		if profile.replay.earned < RewardConfig.ReplayDailyLimit then
			profile.replay.earned = profile.replay.earned + 1
			profile.replay.rooms[roomId] = (profile.replay.rooms[roomId] or 0) + 1
			profile.starbits = profile.starbits + RewardConfig.ReplayReward
			result.rewardReplay = RewardConfig.ReplayReward
			result.starbits = RewardConfig.ReplayReward
		else
			result.replayCapped = true
		end
	end

	-- Star 3: optional mastery (can also be earned on a replay).
	if result.masteryAchieved then
		if setStar(profile, roomId, RewardConfig.StarMastery) then
			result.masteryNew = true
		end
	end

	-- Chapter flags.
	result.completedRooms = countCompletedRooms(profile)
	if result.completedRooms >= #RoomConfig.Order then
		profile.flags.allRoomsComplete = true
		if profile.completed.moonlight_attic then
			profile.flags.chapter1Complete = true
		end
	end

	result.memoriesCount = TableUtil.count(profile.memories)
	result.stars = RewardService.getStars(profile, roomId)

	DataService.markDirty(player)
	DataService.savePlayer(player, "room_complete")
	return result
end

--[[
	Award a hidden collectible.
	Returns { new = bool, starbits = number, stars = {...} } or nil when not ready.
]]
function RewardService.awardHidden(player, roomId)
	local profile = DataService.getProfile(player)
	local cfg = RoomConfig.get(roomId)
	if not profile or not cfg then
		return nil
	end
	if profile.collectibles[cfg.hiddenId] then
		return { new = false, starbits = 0, stars = RewardService.getStars(profile, roomId) }
	end
	profile.collectibles[cfg.hiddenId] = true
	profile.stats.hiddenFound = (profile.stats.hiddenFound or 0) + 1
	profile.starbits = profile.starbits + RewardConfig.HiddenCollectibleBonus
	setStar(profile, roomId, RewardConfig.StarHidden)

	-- The hidden star in the Moonlight Attic is also a special discovery.
	if cfg.hiddenId == "attic_star" then
		profile.flags.foundAtticStar = true
	end

	DataService.markDirty(player)
	DataService.savePlayer(player, "hidden_collectible")
	return {
		new = true,
		starbits = RewardConfig.HiddenCollectibleBonus,
		stars = RewardService.getStars(profile, roomId),
	}
end

function RewardService.hasHidden(player, hiddenId)
	local profile = DataService.getProfile(player)
	return profile ~= nil and profile.collectibles[hiddenId] == true
end

-- Used by the client for the replay counter in the HUD/menus.
RewardService.Players = Players

return RewardService
