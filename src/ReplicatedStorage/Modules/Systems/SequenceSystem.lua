--[[
	SequenceSystem
	Reusable sequence puzzle logic (pure Lua, no Roblox dependencies).
	Used by Cloud Kitchen, Toymaker's Workshop, Starry Library and the
	Moonlight Attic moon dial.

	Usage:
		local seq = SequenceSystem.new({"milk", "flour", "berry"})
		local result = seq:push("milk") -- "progress" | "complete" | "wrong"
	A wrong input resets only the active sequence, keeps the expected
	order, and increments seq.attempts.
]]

local SequenceSystem = {}
SequenceSystem.__index = SequenceSystem

local function copyList(list)
	local out = {}
	for i = 1, #list do
		out[i] = list[i]
	end
	return out
end

function SequenceSystem.new(expected, opts)
	assert(type(expected) == "table" and #expected > 0, "SequenceSystem.new needs a non-empty expected list")
	local self = setmetatable({}, SequenceSystem)
	self.expected = copyList(expected)
	self.input = {}
	self.attempts = 0
	self.opts = opts or {}
	return self
end

function SequenceSystem.matches(input, expected)
	if #input ~= #expected then
		return false
	end
	for i = 1, #expected do
		if input[i] ~= expected[i] then
			return false
		end
	end
	return true
end

-- Push one player input.
-- Returns "complete", "progress" or "wrong".
-- On "wrong", the input list is cleared and attempts is increased.
function SequenceSystem:push(value)
	local index = #self.input + 1
	if self.expected[index] == value then
		table.insert(self.input, value)
		if #self.input == #self.expected then
			return "complete"
		end
		return "progress"
	end
	self.input = {}
	self.attempts = self.attempts + 1
	return "wrong"
end

function SequenceSystem:reset()
	self.input = {}
end

function SequenceSystem:getNextIndex()
	return #self.input + 1
end

function SequenceSystem:getProgress()
	return #self.input, #self.expected
end

return SequenceSystem
