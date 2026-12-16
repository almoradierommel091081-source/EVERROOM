--[[
	Registry
	Registers interactable parts. The registry is the single lookup table
	the server uses to validate interactions, and the attributes it writes
	onto each part are what the client interaction controller reads.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local InteractionConfig = require(Modules:WaitForChild("InteractionConfig"))

local Registry = {}

-- opts: { roomId, kind, prompt, range, data }
function Registry.add(registry, id, part, opts)
	opts = opts or {}
	assert(registry[id] == nil, "Duplicate interactable id: " .. tostring(id))
	local entry = {
		id = id,
		part = part,
		kind = opts.kind or "Interact",
		roomId = opts.roomId,
		prompt = opts.prompt or "Interact",
		range = opts.range or InteractionConfig.DefaultRange,
		disabled = false,
		data = opts.data or {},
	}
	registry[id] = entry

	CollectionService:AddTag(part, InteractionConfig.Tag)
	part:SetAttribute("InteractId", id)
	part:SetAttribute("Prompt", entry.prompt)
	part:SetAttribute("Range", entry.range)
	part:SetAttribute("Disabled", false)
	part:SetAttribute("InteractKind", entry.kind)
	if entry.roomId then
		part:SetAttribute("RoomId", entry.roomId)
	end
	return entry
end

return Registry
