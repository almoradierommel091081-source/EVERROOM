--[[
	RoomConfig
	Single source of truth for the ten EVERROOM rooms.
	Every room defines its identity, objective, Memory, hidden collectible,
	access requirement and optional mastery challenge.

	Reward amounts live in RewardConfig. Upgrade costs live in ProgressionConfig.
]]

local RoomConfig = {}

-- Display order used by the Memory collection UI and the Memory Hall.
RoomConfig.Order = {
	"welcome_room",
	"cloud_kitchen",
	"upside_garden",
	"sleepy_giant",
	"bubble_bay",
	"toymaker_workshop",
	"starry_library",
	"tiny_train_station",
	"mirror_maze",
	"moonlight_attic",
}

RoomConfig.Rooms = {
	welcome_room = {
		id = "welcome_room",
		number = 1,
		name = "Welcome Room",
		floor = 1,
		requiredUpgrade = nil, -- ground floor rooms are always open
		description = "A cozy, star-filled room that feels like a warm hello.",
		memoryId = "welcome",
		memoryName = "Welcome Memory",
		memoryColor = Color3.fromRGB(255, 209, 102),
		hiddenId = "comet",
		hiddenName = "Tiny Comet",
		challengeType = "Collection",
		objective = "Find and collect the 3 glowing stars",
		total = 3,
		hint = "Look high and low. One star hides behind the big cushion.",
		mastery = { kind = "timeLimit", value = 75, label = "Finish within 75 seconds" },
		accent = Color3.fromRGB(255, 214, 140),
	},

	cloud_kitchen = {
		id = "cloud_kitchen",
		number = 2,
		name = "Cloud Kitchen",
		floor = 1,
		requiredUpgrade = nil,
		description = "A dreamy pastel kitchen floating among soft clouds.",
		memoryId = "cloud_cup",
		memoryName = "Cloud Cup",
		memoryColor = Color3.fromRGB(255, 183, 197),
		hiddenId = "sugar_spoon",
		hiddenName = "Sugar Spoon",
		challengeType = "Sequence",
		objective = "Place the 3 ingredients in the recipe order",
		total = 3,
		hint = "Read the recipe board: Moonmilk first, then Flour, then Berry.",
		mastery = { kind = "noMistakes", label = "Complete without a wrong ingredient" },
		accent = Color3.fromRGB(255, 196, 214),
	},

	upside_garden = {
		id = "upside_garden",
		number = 3,
		name = "Upside Garden",
		floor = 1,
		requiredUpgrade = nil,
		description = "A whimsical garden where plants float and grow toward the sky.",
		memoryId = "floating_flower",
		memoryName = "Floating Flower",
		memoryColor = Color3.fromRGB(168, 230, 207),
		hiddenId = "star_seed",
		hiddenName = "Star Seed",
		challengeType = "Interaction",
		objective = "Water the 3 special flowers",
		total = 3,
		hint = "Take the watering can first. One flower grows on a floating island.",
		mastery = { kind = "timeLimit", value = 90, label = "Finish within 90 seconds" },
		accent = Color3.fromRGB(168, 230, 207),
	},

	sleepy_giant = {
		id = "sleepy_giant",
		number = 4,
		name = "Sleepy Giant",
		floor = 1,
		requiredUpgrade = nil,
		description = "A cozy oversized bedroom with a very large, very sleepy giant.",
		memoryId = "sleepy_button",
		memoryName = "Sleepy Button",
		memoryColor = Color3.fromRGB(197, 180, 255),
		hiddenId = "pillow_feather",
		hiddenName = "Pillow Feather",
		challengeType = "Timing",
		objective = "Collect 3 keepsakes without waking the giant",
		total = 3,
		hint = "The giant snorts when awake. Move only while the gentle Zzz glow is on.",
		mastery = { kind = "noMistakes", label = "Never wake the giant" },
		accent = Color3.fromRGB(197, 180, 255),
	},

	bubble_bay = {
		id = "bubble_bay",
		number = 5,
		name = "Bubble Bay",
		floor = 2,
		requiredUpgrade = "floor2",
		description = "A pastel underwater bay full of coral, bubbles and soft light.",
		memoryId = "bubble_shell",
		memoryName = "Bubble Shell",
		memoryColor = Color3.fromRGB(134, 214, 255),
		hiddenId = "pearl",
		hiddenName = "Moon Pearl",
		challengeType = "Timing",
		objective = "Start the 3 bubble pumps and catch each bubble in its ring",
		total = 3,
		hint = "Watch each bubble rise. Touch the ring when the bubble is inside it.",
		mastery = { kind = "noMistakes", label = "Catch every bubble on the first try" },
		accent = Color3.fromRGB(134, 214, 255),
	},

	toymaker_workshop = {
		id = "toymaker_workshop",
		number = 6,
		name = "Toymaker's Workshop",
		floor = 2,
		requiredUpgrade = "floor2",
		description = "A cute magical workshop where toys and gears come to life.",
		memoryId = "golden_gear",
		memoryName = "Golden Gear",
		memoryColor = Color3.fromRGB(255, 196, 102),
		hiddenId = "wind_up_key",
		hiddenName = "Wind-up Key",
		challengeType = "Sequence",
		objective = "Wake the 3 gears in the right order",
		total = 3,
		hint = "The blueprint shows the order: Red gear, then Blue gear, then Yellow gear.",
		mastery = { kind = "noMistakes", label = "Wake the gears without a mistake" },
		accent = Color3.fromRGB(255, 196, 102),
	},

	starry_library = {
		id = "starry_library",
		number = 7,
		name = "Starry Library",
		floor = 2,
		requiredUpgrade = "floor2",
		description = "An enchanted library where stars drift between floating books.",
		memoryId = "star_book",
		memoryName = "Star Book",
		memoryColor = Color3.fromRGB(176, 164, 255),
		hiddenId = "bookmark",
		hiddenName = "Star Bookmark",
		challengeType = "Memory",
		objective = "Watch the glowing symbols and repeat each pattern",
		total = 3,
		hint = "Each round adds one more glow. Watch the books light up.",
		mastery = { kind = "noMistakes", label = "Repeat every pattern without a mistake" },
		accent = Color3.fromRGB(176, 164, 255),
	},

	tiny_train_station = {
		id = "tiny_train_station",
		number = 8,
		name = "Tiny Train Station",
		floor = 3,
		requiredUpgrade = "floor3",
		description = "A small dreamy railway station where a little train waits.",
		memoryId = "little_train",
		memoryName = "Little Train",
		memoryColor = Color3.fromRGB(255, 170, 150),
		hiddenId = "golden_ticket",
		hiddenName = "Golden Ticket",
		challengeType = "Spatial",
		objective = "Set the 3 track switches, then send the train to its station",
		total = 3,
		hint = "The route map says: Switch A right, Switch B left, Switch C right.",
		mastery = { kind = "noMistakes", label = "Send the train home on the first try" },
		accent = Color3.fromRGB(255, 170, 150),
	},

	mirror_maze = {
		id = "mirror_maze",
		number = 9,
		name = "Mirror Maze",
		floor = 3,
		requiredUpgrade = "floor3",
		description = "A beautiful crystal maze where one beam of light finds its way.",
		memoryId = "crystal_mirror",
		memoryName = "Crystal Mirror",
		memoryColor = Color3.fromRGB(170, 205, 255),
		hiddenId = "prism_shard",
		hiddenName = "Prism Shard",
		challengeType = "Spatial",
		objective = "Turn the 3 mirrors to guide the light beam to the crystal",
		total = 3,
		hint = "The beam must go east, then south, then east, then north.",
		mastery = { kind = "timeLimit", value = 100, label = "Guide the beam within 100 seconds" },
		accent = Color3.fromRGB(170, 205, 255),
	},

	moonlight_attic = {
		id = "moonlight_attic",
		number = 10,
		name = "Moonlight Attic",
		floor = 3,
		requiredUpgrade = "floor3",
		description = "A magical attic lit by moonlight, full of old secrets.",
		memoryId = "moonlight_memory",
		memoryName = "Moonlight Memory",
		memoryColor = Color3.fromRGB(238, 232, 200),
		hiddenId = "attic_star",
		hiddenName = "Hidden Star",
		challengeType = "Exploration + Memory",
		objective = "Find the 3 moon shards hidden in the attic",
		total = 3,
		hint = "Two shards glint near the old trunks. The third hides high among the rafters.",
		mastery = { kind = "noMistakes", label = "Solve the moon dial without a mistake" },
		accent = Color3.fromRGB(220, 215, 255),
	},
}

-- Dialogue lines for Mallow, the friendly caretaker.
RoomConfig.Mallow = {
	Welcome = {
		"Oh! Hello there. Welcome to EVERROOM.",
		"Every door in this old building leads to a different little world.",
		"Step into a room, finish its little challenge, and it gives back a Memory.",
		"Memories wake this building up. Let's bring the light back together.",
	},
	HintFirstRoom = {
		"Try the Welcome Room first. It is just behind you.",
		"Glowing stars are easy to spot. Walk up close and press E to pick them up.",
	},
	NeedStarbits = {
		"The Restoration Stand in the middle of the hall can wake this place up.",
		"Finish rooms to earn Starbits, then restore the staircase and the floors.",
	},
	AfterStaircase = {
		"Beautiful! The staircase remembers how to be a staircase.",
		"The Memory Hall is upstairs. Restore it to see your Memories shine.",
	},
	Floor2Unlocked = {
		"The second floor is awake now. Rooms five, six and seven are waiting.",
	},
	Floor3Unlocked = {
		"The third floor is open. Rooms eight, nine, ten... and the Moonlight Attic.",
	},
	AllRoomsDone = {
		"You did it. All ten Memories are home.",
		"But look up in the attic... one door is still asleep.",
		"Some doors open only for the next chapter. For now, rest. You earned it.",
	},
	CatchUp = {
		"Take your time. This building is not going anywhere.",
		"If you ever feel stuck, every room has a little hint crystal.",
	},
	InRoom = {
		"Take a look around. Every room has a hidden keepsake, too.",
	},
}

-- Text shown when the player inspects the mysterious drawing in the building.
RoomConfig.DrawingDefault = "A faded drawing of a quiet house with one dark window. It feels unfinished."
RoomConfig.DrawingComplete = "The drawing has changed! The house is glowing, and all ten windows shine with stars. Someone wrote below: 'Chapter One complete.'"

RoomConfig.FutureDoorText = "A round door with no handle and no keyhole. It hums softly. It is waiting for another chapter."
RoomConfig.SecretNookText = "Behind the bookshelf is a tiny hidden door. A note reads: 'Curiosity opens more doors than keys.'"

function RoomConfig.get(roomId)
	return RoomConfig.Rooms[roomId]
end

function RoomConfig.getByMemory(memoryId)
	for _, room in pairs(RoomConfig.Rooms) do
		if room.memoryId == memoryId then
			return room
		end
	end
	return nil
end

return RoomConfig
