--[[
	SpatialSystem
	Reusable state puzzle helper (pure Lua, no Roblox dependencies).
	Holds one state per object (switch, mirror, etc.), lets the player
	change states, and validates the configuration with a supplied
	function.

	Used by Tiny Train Station (track switches) and Mirror Maze (mirrors).

	Usage:
		local spatial = SpatialSystem.new({ A = false, B = false, C = false }, function(states)
			return states.A == true and states.B == false and states.C == true
		end)
		spatial:toggle("A")      -- returns the new state value
		spatial:isSolved()       -- boolean
]]

local SpatialSystem = {}
SpatialSystem.__index = SpatialSystem

function SpatialSystem.new(initialStates, validator)
	local self = setmetatable({}, SpatialSystem)
	self.states = {}
	self.initial = {}
	for key, value in pairs(initialStates) do
		self.states[key] = value
		self.initial[key] = value
	end
	self.validator = validator
	self.changes = 0
	return self
end

function SpatialSystem:get(key)
	return self.states[key]
end

function SpatialSystem:set(key, value)
	self.states[key] = value
	self.changes = self.changes + 1
	return value
end

-- Toggle a boolean state. Returns the new value.
function SpatialSystem:toggle(key)
	local newValue = not self.states[key]
	self.states[key] = newValue
	self.changes = self.changes + 1
	return newValue
end

-- Rotate a numeric state by 1 (wraps at `count`). Returns the new value.
function SpatialSystem:rotate(key, count)
	local value = (self.states[key] or 0) + 1
	if count and value >= count then
		value = 0
	end
	self.states[key] = value
	self.changes = self.changes + 1
	return value
end

function SpatialSystem:isSolved()
	if not self.validator then
		return false
	end
	return self.validator(self.states) == true
end

function SpatialSystem:reset()
	-- sets every state back to its creation value
	self.states = {}
	for key, value in pairs(self.initial or {}) do
		self.states[key] = value
	end
	self.changes = 0
end

return SpatialSystem
