--[[
	TableUtil
	Small table helpers shared by server and client code.
]]

local TableUtil = {}

-- Recursive copy for plain tables (profile data, state snapshots).
function TableUtil.deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, item in pairs(value) do
		if type(item) == "table" then
			out[key] = TableUtil.deepCopy(item)
		else
			out[key] = item
		end
	end
	return out
end

function TableUtil.shallowCopy(value)
	local out = {}
	if type(value) == "table" then
		for key, item in pairs(value) do
			out[key] = item
		end
	end
	return out
end

function TableUtil.count(value)
	local total = 0
	if type(value) == "table" then
		for _ in pairs(value) do
			total = total + 1
		end
	end
	return total
end

return TableUtil
