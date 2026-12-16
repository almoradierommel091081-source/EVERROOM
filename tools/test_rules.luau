--[[
	tools/test_rules.luau
	Checks the pure-Lua game rules without Roblox:
	  * Reward totals and restoration costs
	  * SequenceSystem
	  * TimingSystem
	  * SpatialSystem
	  * DataConfig new profile / migration

	Run:  lune run tools/test_rules.luau
]]

local process = require("@lune/process")
local root = process.args[1] or "src/ReplicatedStorage/Modules"

local passed = 0
local failed = 0

local function check(name, condition, detail)
	if condition then
		passed = passed + 1
		print("PASS  " .. name)
	else
		failed = failed + 1
		print("FAIL  " .. name .. (detail and ("  -> " .. tostring(detail)) or ""))
	end
end

-- Load library modules (Lune needs ./ or absolute-style paths relative to the script cwd).
local function loadModule(relative)
	local ok, result = pcall(require, "../../" .. root .. "/" .. relative)
	if ok then
		return result
	end
	-- fall back to a path relative to the current working directory
	return require("../" .. root .. "/" .. relative)
end

local SequenceSystem = loadModule("Systems/SequenceSystem")
local TimingSystem = loadModule("Systems/TimingSystem")
local SpatialSystem = loadModule("Systems/SpatialSystem")
local RewardConfig = loadModule("RewardConfig")
local ProgressionConfig = loadModule("ProgressionConfig")
local DataConfig = loadModule("DataConfig")
local TableUtil = loadModule("TableUtil")

-- 1. Rewards -------------------------------------------------------------
local total = 0
local roomCount = 0
for _, value in pairs(RewardConfig.RoomFirstReward) do
	total = total + value
	roomCount = roomCount + 1
end
check("ten rooms have first-completion rewards", roomCount == 10, roomCount)
check("first-completion rewards total 555", total == 555, total)
check("RewardConfig.TotalFirstCompletion is 555", RewardConfig.TotalFirstCompletion == 555)
check("hidden collectible bonus is 10", RewardConfig.HiddenCollectibleBonus == 10)
check("replay reward is smaller than every first reward", RewardConfig.ReplayReward < RewardConfig.getFirstReward("welcome_room"))

-- 2. Restoration costs ---------------------------------------------------
local costTotal = 0
for _, upgradeId in ipairs(ProgressionConfig.Order) do
	costTotal = costTotal + ProgressionConfig.getUpgrade(upgradeId).cost
end
check("restoration costs total 555", costTotal == 555, costTotal)
check("entrance is free", ProgressionConfig.getUpgrade("entrance").cost == 0)
check("staircase costs 100", ProgressionConfig.getUpgrade("staircase").cost == 100)
check("memory hall costs 125", ProgressionConfig.getUpgrade("memory_hall").cost == 125)
check("floor 2 costs 150", ProgressionConfig.getUpgrade("floor2").cost == 150)
check("floor 3 costs 180", ProgressionConfig.getUpgrade("floor3").cost == 180)

-- 3. SequenceSystem ------------------------------------------------------
local seq = SequenceSystem.new({ "milk", "flour", "berry" })
check("sequence first input progresses", seq:push("milk") == "progress")
check("sequence second input progresses", seq:push("flour") == "progress")
local wrong = seq:push("milk")
check("sequence wrong input fails", wrong == "wrong", wrong)
check("sequence wrong input resets only active input", #seq.input == 0 and seq.attempts == 1)
check("sequence expected order is kept", #seq.expected == 3 and seq.expected[1] == "milk")
check("sequence completes on full order", seq:push("milk") == "progress" and seq:push("flour") == "progress" and seq:push("berry") == "complete")
check("sequence matches helper", SequenceSystem.matches({ "a", "b" }, { "a", "b" }) and not SequenceSystem.matches({ "a" }, { "a", "b" }))

-- 4. TimingSystem --------------------------------------------------------
local timing = TimingSystem.new({ period = 14, windowStart = 0, windowEnd = 9, startTime = 0 })
check("timing open at cycle start", timing:isOpen(0))
check("timing open at 8.9s", timing:isOpen(8.9))
check("timing closed at 9.0s", not timing:isOpen(9.0))
check("timing closed at 13.9s", not timing:isOpen(13.9))
check("timing open again at 14.1s", timing:isOpen(14.1))
check("timing timeUntilOpen", math.abs(timing:timeUntilOpen(9.5) - 4.5) < 0.001, timing:timeUntilOpen(9.5))
check("timing timeUntilClose", math.abs(timing:timeUntilClose(8.0) - 1.0) < 0.001, timing:timeUntilClose(8.0))

local bubble = TimingSystem.new({ period = 7, windowStart = 2.55, windowEnd = 5.55, startTime = 0 })
check("bubble window closed at 2.4", not bubble:isOpen(2.4))
check("bubble window open at 2.6", bubble:isOpen(2.6))
check("bubble window open at 5.5", bubble:isOpen(5.5))
check("bubble window closed at 5.6", not bubble:isOpen(5.6))

-- 5. SpatialSystem -------------------------------------------------------
local spatial = SpatialSystem.new({ A = false, B = false, C = false }, function(states)
	return states.A == true and states.B == false and states.C == true
end)
check("spatial starts unsolved", not spatial:isSolved())
spatial:toggle("A")
spatial:toggle("C")
check("spatial solved after A and C", spatial:isSolved())
spatial:toggle("B")
check("spatial unsolved when B is wrong", not spatial:isSolved())
spatial:reset()
check("spatial reset returns to initial states", spatial.states.A == false and spatial.states.C == false)

local mirror = SpatialSystem.new({ m1 = 0, m2 = 0, m3 = 1 }, function(states)
	return (states.m1 % 2 == 1) and (states.m2 % 2 == 1) and (states.m3 % 2 == 0)
end)
mirror:rotate("m1", 4)
mirror:rotate("m2", 4)
mirror:rotate("m3", 4)
check("mirror rotate reaches solution", mirror:isSolved())
local afterOneTurn = mirror:rotate("m3", 4)
check("mirror rotate leaves the solution on the next turn", afterOneTurn == 3 and not mirror:isSolved())
local wrapped = mirror:rotate("m3", 4)
check("mirror rotate wraps at 4", wrapped == 0 and mirror:isSolved())

-- 6. DataConfig ----------------------------------------------------------
local profile = DataConfig.newProfile()
check("new profile version", profile.version == DataConfig.CurrentVersion)
check("new profile starts with 0 Starbits", profile.starbits == 0)
check("new profile has entrance restored", profile.upgrades.entrance == true)
check("new profile empty memories", next(profile.memories) == nil)

local merged = DataConfig.migrate({ version = 0, starbits = 120, completed = { welcome_room = 1 }, upgrades = {} })
check("migration keeps existing Starbits", merged.starbits == 120, merged.starbits)
check("migration keeps completed rooms", merged.completed.welcome_room == 1)
check("migration adds missing fields", type(merged.replay) == "table" and type(merged.stats) == "table")
check("migration restores free entrance", merged.upgrades.entrance == true)
check("migration clamps negative Starbits", DataConfig.migrate({ starbits = -50 }).starbits == 0)
check("migration recovers from non-table data", DataConfig.migrate("broken").starbits == 0)

-- 7. TableUtil -----------------------------------------------------------
local original = { a = 1, nested = { b = 2 } }
local copy = TableUtil.deepCopy(original)
copy.nested.b = 99
check("deepCopy does not share nested tables", original.nested.b == 2)
check("TableUtil.count", TableUtil.count({ x = 1, y = 2 }) == 2)

print(string.format("\n%d passed, %d failed.", passed, failed))
if failed > 0 then
	process.exit(1)
end
