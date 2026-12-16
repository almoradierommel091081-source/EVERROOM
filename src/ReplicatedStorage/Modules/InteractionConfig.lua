--[[
	InteractionConfig
	Tuning values for the shared interaction system (client detection
	and server validation).
]]

local InteractionConfig = {}

-- Client: how far away an interactable is highlighted / prompted.
InteractionConfig.DefaultRange = 9
InteractionConfig.MaxDetectRange = 14

-- Server: extra tolerance added to the range check to hide latency.
InteractionConfig.ServerRangeTolerance = 7

-- Anti-spam limits on the server.
InteractionConfig.MinInteractInterval = 0.15 -- seconds between accepted requests
InteractionConfig.MaxInteractsPerSecond = 10

-- Collection Service tag placed on every interactable part.
InteractionConfig.Tag = "Interactable"

-- Key prompt text.
InteractionConfig.KeyLabel = "E"

return InteractionConfig
