--[[
	RewardConfig
	All Starbit reward rules. The server (RewardService) is the only
	place that applies these rewards.
]]

local RewardConfig = {}

-- First-completion rewards (each awarded exactly once per player).
RewardConfig.RoomFirstReward = {
	welcome_room = 30,
	cloud_kitchen = 35,
	upside_garden = 40,
	sleepy_giant = 45,
	bubble_bay = 50,
	toymaker_workshop = 55,
	starry_library = 60,
	tiny_train_station = 65,
	mirror_maze = 75,
	moonlight_attic = 100,
}

-- Total possible first-completion reward: 555 Starbits.
RewardConfig.TotalFirstCompletion = 555

-- Hidden collectible bonus (awarded once per collectible).
RewardConfig.HiddenCollectibleBonus = 10

-- Replay rewards: smaller than the first clear, with a daily cap.
RewardConfig.ReplayReward = 10
RewardConfig.ReplayDailyLimit = 20

-- Stars per room: 1 = complete, 2 = hidden collectible, 3 = mastery.
RewardConfig.StarComplete = 1
RewardConfig.StarHidden = 2
RewardConfig.StarMastery = 3

function RewardConfig.getFirstReward(roomId)
	return RewardConfig.RoomFirstReward[roomId] or 0
end

-- Day key used for daily replay limits (UTC date, e.g. "2026-12-16").
function RewardConfig.dayString()
	return os.date("!%Y-%m-%d")
end

return RewardConfig
