--[[
	RoomBuilder
	Creates the ten room areas far from the building, builds each room's
	geometry through its room module, and registers the room with
	RoomService.

	Each room module lives in ServerScriptService/World/Rooms and provides:
		build(b)                -- geometry + interactables
		start(ctx)              -- reset for a new visit
		interact(ctx, entry)    -- handle a room interaction
		onHidden(ctx, entry)    -- optional
		onLeave(ctx)            -- optional

	The builder object `b` gives room modules position helpers that are
	already offset by the room origin.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))
local InteractionConfig = require(Modules:WaitForChild("InteractionConfig"))
local PartKit = require(script.Parent:WaitForChild("PartKit"))
local Registry = require(script.Parent:WaitForChild("Registry"))
local RoomService = require(script.Parent.Parent:WaitForChild("RoomService"))
local RewardService = require(script.Parent.Parent:WaitForChild("RewardService"))

local RoomBuilder = {}

local ORIGIN_START = Vector3.new(600, 30, 0)
local SPACING = 260

local MODULE_NAMES = {
	"Room01Welcome",
	"Room02CloudKitchen",
	"Room03UpsideGarden",
	"Room04SleepyGiant",
	"Room05BubbleBay",
	"Room06ToymakerWorkshop",
	"Room07StarryLibrary",
	"Room08TinyTrainStation",
	"Room09MirrorMaze",
	"Room10MoonlightAttic",
}

local function copyTable(t)
	local out = {}
	for k, v in pairs(t or {}) do
		out[k] = v
	end
	return out
end

--[[
	Shared room shell: floor, foundation base and pastel walls.
	opts = {
		width, depth, height,
		wallColor, floorColor, trimColor, baseColor,
		open = { north = true, south = ..., east = ..., west = ... },
		noPosts = bool,
	}
]]
function RoomBuilder.shell(b, opts)
	opts = opts or {}
	local W = opts.width or 70
	local D = opts.depth or 60
	local H = opts.height or 12
	local wallColor = opts.wallColor or Color3.fromRGB(255, 246, 234)
	local floorColor = opts.floorColor or Color3.fromRGB(250, 238, 224)
	local trimColor = opts.trimColor or Color3.fromRGB(255, 200, 214)
	local baseColor = opts.baseColor or Color3.fromRGB(226, 238, 244)
	local open = opts.open or {}
	local t = 1.2

	b.part({ Name = "RoomFloor", Size = Vector3.new(W, 2, D), Position = Vector3.new(0, -1, 0), Color = floorColor })
	if not opts.noBase then
		b.part({ Name = "RoomBase", Size = Vector3.new(W + 14, 3, D + 14), Position = Vector3.new(0, -3.5, 0), Color = baseColor })
	end

	if not open.north then
		b.part({ Name = "WallNorth", Size = Vector3.new(W + t, H, t), Position = Vector3.new(0, H / 2, -D / 2), Color = wallColor })
		b.part({ Size = Vector3.new(W + t + 0.4, 0.5, t + 0.4), Position = Vector3.new(0, H + 0.25, -D / 2), Color = trimColor })
	end
	if not open.south then
		b.part({ Name = "WallSouth", Size = Vector3.new(W + t, H, t), Position = Vector3.new(0, H / 2, D / 2), Color = wallColor })
		b.part({ Size = Vector3.new(W + t + 0.4, 0.5, t + 0.4), Position = Vector3.new(0, H + 0.25, D / 2), Color = trimColor })
	end
	if not open.east then
		b.part({ Name = "WallEast", Size = Vector3.new(t, H, D + t), Position = Vector3.new(W / 2, H / 2, 0), Color = wallColor })
		b.part({ Size = Vector3.new(t + 0.4, 0.5, D + t + 0.4), Position = Vector3.new(W / 2, H + 0.25, 0), Color = trimColor })
	end
	if not open.west then
		b.part({ Name = "WallWest", Size = Vector3.new(t, H, D + t), Position = Vector3.new(-W / 2, H / 2, 0), Color = wallColor })
		b.part({ Size = Vector3.new(t + 0.4, 0.5, D + t + 0.4), Position = Vector3.new(-W / 2, H + 0.25, 0), Color = trimColor })
	end

	if not opts.noPosts then
		for _, cx in ipairs({ -W / 2, W / 2 }) do
			for _, cz in ipairs({ -D / 2, D / 2 }) do
				b.ball({ Diameter = 2, Position = Vector3.new(cx, H + 0.5, cz), Color = trimColor, CanCollide = false })
			end
		end
	end
end

-- Hide / disable the room's hidden collectible when the player already owns it.
function RoomBuilder.syncHidden(ctx)
	local entry = ctx.entry(ctx.cfg.hiddenId)
	if not entry then
		return
	end
	if RewardService.hasHidden(ctx.player, ctx.cfg.hiddenId) then
		entry.part.Transparency = 1
		ctx.setDisabled(entry.id, true)
	end
end

-- Shared "back to the building" door. Place it near the room spawn.
function RoomBuilder.addExit(b, x, y, z)
	local accent = b.cfg.accent:Lerp(Color3.new(1, 1, 1), 0.35)
	b.part({ Size = Vector3.new(1, 8, 1.2), Position = Vector3.new(x - 2.8, y + 4, z), Color = accent })
	b.part({ Size = Vector3.new(1, 8, 1.2), Position = Vector3.new(x + 2.8, y + 4, z), Color = accent })
	b.part({ Size = Vector3.new(6.6, 1, 1.2), Position = Vector3.new(x, y + 8.5, z), Color = accent })
	local slab = b.part({
		Name = "ExitDoor",
		Size = Vector3.new(4.6, 7.4, 0.5),
		Position = Vector3.new(x, y + 3.7, z + 0.35),
		Color = Color3.fromRGB(255, 216, 226),
	})
	b.ball({ Diameter = 1, Position = Vector3.new(x, y + 5.5, z + 0.72), Color = Color3.fromRGB(255, 236, 170), Material = Enum.Material.Neon, CanCollide = false })
	local plaque = b.part({ Size = Vector3.new(6.2, 1.3, 0.3), Position = Vector3.new(x, y + 9.6, z + 0.3), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(plaque, Enum.NormalId.Back, "BACK TO THE BUILDING", {
		CanvasSize = Vector2.new(620, 130),
		MaxTextSize = 60,
	})
	b.add(b.roomId .. "_exit", slab, { kind = "Exit", prompt = "Return to the Building", range = 11 })
	return slab
end

-- Shared hint crystal. Interacting with it shows the room hint.
function RoomBuilder.addHint(b, x, y, z)
	local cream = Color3.fromRGB(255, 250, 240)
	b.cyl({ Size = Vector3.new(1.8, 0.8, 1.8), Position = Vector3.new(x, y + 0.4, z), Color = cream })
	local crystal = b.ball({
		Diameter = 1.3,
		Position = Vector3.new(x, y + 2.1, z),
		Color = Color3.fromRGB(140, 224, 240),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(crystal, { Color = Color3.fromRGB(150, 226, 244), Brightness = 1.2, Range = 12 })
	b.particles(crystal, { Rate = 3, Size = NumberSequence.new(0.2), Colors = { Color3.fromRGB(160, 230, 250) } })
	local plaque = b.part({ Size = Vector3.new(3.6, 0.9, 0.25), Position = Vector3.new(x, y + 0.95, z + 1.05), Color = cream, CanCollide = false })
	b.label(plaque, Enum.NormalId.Back, "HINT", { CanvasSize = Vector2.new(360, 90), MaxTextSize = 64 })
	b.add(b.roomId .. "_hint", crystal, { kind = "Hint", prompt = "Ask for a Hint", range = 8 })
	return crystal
end

local function makeBuilder(roomId, cfg, origin, registry, roomRoot)
	local kit = PartKit.offsetFactory(origin)
	local folder = Instance.new("Folder")
	folder.Name = "Room_" .. roomId
	folder.Parent = roomRoot

	local b = {
		roomId = roomId,
		cfg = cfg,
		origin = origin,
		root = folder,
		registry = registry,
		entries = {},
		objects = {},
		bobbers = {},
		spawnCFrame = CFrame.new(origin + Vector3.new(0, 4, 25)),
	}

	local function withDefaults(props, defaultShapeFactory)
		local p = copyTable(props or {})
		if p.Parent == nil then
			p.Parent = folder
		end
		return defaultShapeFactory(p)
	end

	function b.part(props)
		return withDefaults(props, kit.part)
	end
	function b.ball(props)
		return withDefaults(props, kit.ball)
	end
	function b.cyl(props)
		return withDefaults(props, kit.cyl)
	end
	function b.wedge(props)
		return withDefaults(props, kit.wedge)
	end
	b.label = PartKit.surfaceLabel
	b.billboard = PartKit.billboard
	b.light = PartKit.light
	b.particles = PartKit.particles

	-- Register an interactable inside this room.
	function b.add(id, part, opts)
		opts = copyTable(opts or {})
		opts.roomId = roomId
		opts.range = opts.range or InteractionConfig.DefaultRange
		local entry = Registry.add(registry, id, part, opts)
		b.entries[id] = entry
		b.objects[id] = entry
		return entry
	end

	function b.setSpawn(x, z, lookAtX, lookAtZ)
		local position = origin + Vector3.new(x, 4, z)
		if lookAtX and lookAtZ then
			b.spawnCFrame = CFrame.lookAt(position, origin + Vector3.new(lookAtX, 4, lookAtZ))
		else
			b.spawnCFrame = CFrame.new(position)
		end
	end

	-- Register a gently bobbing part (one shared loop per room).
	function b.addBobber(part, amp, speed, phase)
		table.insert(b.bobbers, {
			part = part,
			base = part.Position,
			amp = amp or 0.25,
			speed = speed or 2,
			phase = phase or 0,
		})
	end

	return b
end

function RoomBuilder.build(roomRoot, registry)
	local rooms = {}
	local roomsFolder = script.Parent:WaitForChild("Rooms")

	for index, roomId in ipairs(RoomConfig.Order) do
		local cfg = RoomConfig.get(roomId)
		local origin = Vector3.new(ORIGIN_START.X + (index - 1) * SPACING, ORIGIN_START.Y, ORIGIN_START.Z)
		local moduleName = MODULE_NAMES[index]
		local roomModule = require(roomsFolder:WaitForChild(moduleName))
		local b = makeBuilder(roomId, cfg, origin, registry, roomRoot)

		local ok, err = pcall(roomModule.build, b)
		if not ok then
			warn("[EVERROOM] Room build failed (" .. roomId .. "): " .. tostring(err))
		end

		-- Bobbing loop for this room.
		if #b.bobbers > 0 then
			local bobbers = b.bobbers
			local roomFolder = b.root
			task.spawn(function()
				while roomFolder.Parent do
					local t = os.clock()
					for _, bob in ipairs(bobbers) do
						if bob.part and bob.part.Parent then
							bob.part.Position = bob.base + Vector3.new(0, math.sin(t * bob.speed + bob.phase) * bob.amp, 0)
						end
					end
					RunService.Heartbeat:Wait()
				end
			end)
		end

		local roomEntry = {
			id = roomId,
			module = roomModule,
			objects = b.objects,
			entries = b.entries,
			spawn = roomModule.spawnCFrame or b.spawnCFrame,
			origin = origin,
			root = b.root,
			cfg = cfg,
		}
		rooms[roomId] = roomEntry
		RoomService.registerRoom(roomId, roomEntry)
	end

	return rooms
end

return RoomBuilder
