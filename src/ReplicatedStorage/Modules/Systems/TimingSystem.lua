--[[
	TimingSystem
	Reusable timing window helper (pure Lua, no Roblox dependencies).
	A timing object repeats a cycle of `period` seconds. Inside every cycle
	there is an open window from windowStart to windowEnd (seconds into
	the cycle) where a player action succeeds.

	Used by Sleepy Giant (awake / asleep cycle) and Bubble Bay (ring catch).

	Usage:
		local timing = TimingSystem.new({ period = 12, windowStart = 0, windowEnd = 7 })
		timing:isOpen(now)  -- now in seconds (e.g. os.clock())
]]

local TimingSystem = {}
TimingSystem.__index = TimingSystem

function TimingSystem.new(opts)
	local self = setmetatable({}, TimingSystem)
	self.period = opts.period or 6
	self.windowStart = opts.windowStart or 0
	self.windowEnd = opts.windowEnd or (self.period * 0.5)
	self.startTime = opts.startTime or 0
	assert(self.period > 0, "TimingSystem period must be positive")
	assert(self.windowEnd > self.windowStart, "TimingSystem window must be positive")
	assert(self.windowEnd <= self.period, "TimingSystem window must fit inside period")
	return self
end

-- Seconds inside the current cycle.
function TimingSystem:phase(now)
	local t = (now - self.startTime) % self.period
	if t < 0 then
		t = t + self.period
	end
	return t
end

-- 0..1 progress through the whole cycle.
function TimingSystem:cycleProgress(now)
	return self:phase(now) / self.period
end

-- True while the action window is open.
function TimingSystem:isOpen(now)
	local t = self:phase(now)
	return t >= self.windowStart and t < self.windowEnd
end

-- Seconds until the window next opens (0 when already open).
function TimingSystem:timeUntilOpen(now)
	local t = self:phase(now)
	if t >= self.windowStart and t < self.windowEnd then
		return 0
	end
	if t < self.windowStart then
		return self.windowStart - t
	end
	return (self.period - t) + self.windowStart
end

-- Seconds until the open window closes (0 when closed).
function TimingSystem:timeUntilClose(now)
	local t = self:phase(now)
	if t >= self.windowStart and t < self.windowEnd then
		return self.windowEnd - t
	end
	return 0
end

-- 0..1 position inside the open window (0 when closed).
function TimingSystem:windowProgress(now)
	local t = self:phase(now)
	if t < self.windowStart or t >= self.windowEnd then
		return 0
	end
	return (t - self.windowStart) / (self.windowEnd - self.windowStart)
end

return TimingSystem
