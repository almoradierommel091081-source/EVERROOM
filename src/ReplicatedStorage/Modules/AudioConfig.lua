--[[
	AudioConfig
	Audio catalogue for EVERROOM.

	IMPORTANT: Every assetId below is an EMPTY PLACEHOLDER. No real Roblox
	audio asset IDs are invented here. The audio system skips entries with
	an empty assetId, so the game runs silently until you paste real IDs.

	How to fill them in:
	  1. Open Roblox Studio -> Toolbox -> Audio (or Creator Store) and pick a
	     sound you have rights to use.
	  2. Copy its Asset ID (the number in https://www.roblox.com/library/ID).
	  3. Paste it here as "rbxassetid://<ID>".
	See docs/ASSET_SETUP.md for a full list of recommended sounds.
]]

local AudioConfig = {}

AudioConfig.DefaultVolumes = {
	Music = 0.5,
	SFX = 0.7,
}

-- Optional global fade time when switching music/ambience.
AudioConfig.FadeTime = 1.2

-- kind = "Music" | "SFX" ; looped = true for beds.
AudioConfig.Sounds = {
	-- Building music and room ambience
	music_building = { assetId = "", volume = 0.55, looped = true, kind = "Music", description = "Gentle cozy music for the EVERROOM building." },

	ambience_welcome_room = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Soft twinkling star ambience." },
	ambience_cloud_kitchen = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Warm cloudy kitchen hum." },
	ambience_upside_garden = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Wind and leaves, playful birds." },
	ambience_sleepy_giant = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Gentle giant snoring and lullaby pad." },
	ambience_bubble_bay = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Underwater bubbles and soft waves." },
	ambience_toymaker_workshop = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Ticking gears and music box." },
	ambience_starry_library = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Quiet pages and shimmering chimes." },
	ambience_tiny_train_station = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Distant train whistle and soft breeze." },
	ambience_mirror_maze = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Crystal resonance tones." },
	ambience_moonlight_attic = { assetId = "", volume = 0.4, looped = true, kind = "Music", description = "Night wind and a lonely music box." },

	-- Interface sounds
	ui_click = { assetId = "", volume = 0.6, looped = false, kind = "SFX", description = "Soft button click." },
	ui_open = { assetId = "", volume = 0.5, looped = false, kind = "SFX", description = "Panel opens." },
	ui_close = { assetId = "", volume = 0.5, looped = false, kind = "SFX", description = "Panel closes." },

	-- Gameplay sounds
	interact = { assetId = "", volume = 0.6, looped = false, kind = "SFX", description = "Generic object interaction." },
	door_open = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Cozy door opens." },
	door_locked = { assetId = "", volume = 0.6, looped = false, kind = "SFX", description = "Locked door rattle." },
	collect = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Collectible picked up." },
	hidden_find = { assetId = "", volume = 0.8, looped = false, kind = "SFX", description = "Secret keepsake found sparkle." },
	puzzle_success = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Correct step in a puzzle." },
	puzzle_fail = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Gentle wrong-answer sound." },
	bubble_pop = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Bubble pops into a ring." },
	train_whistle = { assetId = "", volume = 0.7, looped = false, kind = "SFX", description = "Toy train whistle." },
	memory_reveal = { assetId = "", volume = 0.8, looped = false, kind = "SFX", description = "Memory is revealed." },
	room_complete = { assetId = "", volume = 0.8, looped = false, kind = "SFX", description = "Room completion chime." },
	restore = { assetId = "", volume = 0.8, looped = false, kind = "SFX", description = "Building restoration sparkle." },
	giant_snore = { assetId = "", volume = 0.6, looped = false, kind = "SFX", description = "Short giant snore." },
}

function AudioConfig.get(soundName)
	return AudioConfig.Sounds[soundName]
end

-- True when an asset ID has been configured (not an empty placeholder).
function AudioConfig.isConfigured(soundName)
	local entry = AudioConfig.Sounds[soundName]
	return entry ~= nil and type(entry.assetId) == "string" and entry.assetId ~= ""
end

return AudioConfig
