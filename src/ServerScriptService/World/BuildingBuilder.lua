--[[
	BuildingBuilder
	Builds the EVERROOM home building from Roblox parts:

	  Ground floor : entrance, Mallow, dirs for Rooms 1-4, Restoration Stand,
	                 bookshelf discovery, mysterious drawing, staircase.
	  Second floor : doors for Rooms 5-7, Memory Hall, staircase.
	  Third floor  : doors for Rooms 8-10 (Room 10 = Moonlight Attic),
	                 the mysterious locked future door.

	`applyRestoration(profile)` updates the visuals for a player's upgrade
	state: lights, dust, plants, staircase barriers, door locks, Memory
	displays and the mysterious drawing.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))

local PartKit = require(script.Parent:WaitForChild("PartKit"))
local Registry = require(script.Parent:WaitForChild("Registry"))

local BuildingBuilder = {}

-- Layout constants
local FLOOR2_Y = 14
local FLOOR3_Y = 28
local INNER_NORTH_Z = -34.25 -- inner face of the north wall
local LOBBY_SPAWN = CFrame.new(0, 3.7, 27)

local COLORS = {
	cream = Color3.fromRGB(250, 240, 226),
	wall = Color3.fromRGB(255, 245, 232),
	groundFloor = Color3.fromRGB(244, 226, 214),
	floor2 = Color3.fromRGB(230, 222, 248),
	floor3 = Color3.fromRGB(214, 228, 248),
	roof = Color3.fromRGB(222, 210, 242),
	pink = Color3.fromRGB(255, 190, 205),
	blue = Color3.fromRGB(178, 222, 255),
	lavender = Color3.fromRGB(211, 196, 255),
	mint = Color3.fromRGB(186, 236, 214),
	gold = Color3.fromRGB(255, 203, 112),
	goldDeep = Color3.fromRGB(214, 160, 80),
	navy = Color3.fromRGB(58, 62, 104),
	dust = Color3.fromRGB(160, 156, 172),
	leaf = Color3.fromRGB(158, 214, 172),
	pot = Color3.fromRGB(230, 182, 164),
	locked = Color3.fromRGB(255, 150, 158),
	open = Color3.fromRGB(140, 230, 214),
}

local function makePart(props)
	return PartKit.part(props)
end

-- Small helper for temporarily hiding decorative parts (plants / dust).
local function setPartsHidden(parts, hidden)
	for _, part in ipairs(parts) do
		local base = part:GetAttribute("BaseTransparency") or 0
		part.Transparency = hidden and 1 or base
		part.CanCollide = (not hidden) and (part:GetAttribute("BaseCollide") == true)
	end
end

--[[
	build(parent, registry)
	Returns the building handle used by MainServer and ProgressionService.
]]
function BuildingBuilder.build(parent, registry)
	local building = {
		lobbySpawn = LOBBY_SPAWN,
		doors = {},
		memoryDisplays = {},
	}

	local lights = {} -- list of { upgrade, lights = {}, bulbs = {}, onBrightness, offBrightness, colorOn, colorOff }
	local dustGroups = {} -- [upgrade] = { parts }
	local plantGroups = {} -- [upgrade] = { parts }
	local stairBarriers = {} -- [upgrade] = { part = part, gui = gui, label = label }
	local drawing = {}
	local shelfModel = nil
	local shelfParts = {}
	local shelfRevealed = false

	----------------------------------------------------------------------
	-- Lighting and atmosphere
	----------------------------------------------------------------------
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 15.5
	Lighting.GeographicLatitude = 40
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(126, 120, 168)
	Lighting.OutdoorAmbient = Color3.fromRGB(152, 144, 188)
	Lighting.FogColor = Color3.fromRGB(206, 196, 235)
	Lighting.FogStart = 200
	Lighting.FogEnd = 1500
	local atmosphere = Lighting:FindFirstChild("EverroomAtmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "EverroomAtmosphere"
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = 0.22
	atmosphere.Offset = 0.12
	atmosphere.Color = Color3.fromRGB(230, 218, 255)
	atmosphere.Decay = Color3.fromRGB(160, 150, 222)
	atmosphere.Glare = 0.08
	atmosphere.Haze = 1.5

	----------------------------------------------------------------------
	-- Outer shell
	----------------------------------------------------------------------
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	shell.Parent = parent

	local shellColor = COLORS.cream
	makePart({ Name = "WallNorth", Size = Vector3.new(93, 43, 1.5), Position = Vector3.new(0, 20.5, -35), Color = shellColor, Parent = shell })
	makePart({ Name = "WallSouth", Size = Vector3.new(93, 43, 1.5), Position = Vector3.new(0, 20.5, 35), Color = shellColor, Parent = shell })
	makePart({ Name = "WallEast", Size = Vector3.new(1.5, 43, 71.5), Position = Vector3.new(45, 20.5, 0), Color = shellColor, Parent = shell })
	makePart({ Name = "WallWest", Size = Vector3.new(1.5, 43, 71.5), Position = Vector3.new(-45, 20.5, 0), Color = shellColor, Parent = shell })

	-- Roofline trim
	makePart({ Name = "Roof", Size = Vector3.new(93.5, 1, 72), Position = Vector3.new(0, 41.5, 0), Color = COLORS.roof, Parent = shell })
	makePart({ Name = "RoofTrim", Size = Vector3.new(95, 0.6, 73.5), Position = Vector3.new(0, 42.3, 0), Color = COLORS.pink, Parent = shell })

	----------------------------------------------------------------------
	-- Floor slabs (with stairwell openings)
	----------------------------------------------------------------------
	local floors = Instance.new("Folder")
	floors.Name = "Floors"
	floors.Parent = parent

	-- Ground floor
	makePart({ Name = "GroundSlab", Size = Vector3.new(92, 1, 71.5), Position = Vector3.new(0, -0.5, 0), Color = COLORS.groundFloor, Parent = floors })

	-- Second floor: hole at x[-42,-32], z[15.2,31.2] for the first staircase flight
	makePart({ Name = "F2North", Size = Vector3.new(92, 1, 49.7), Position = Vector3.new(0, FLOOR2_Y - 0.5, -9.65), Color = COLORS.floor2, Parent = floors })
	makePart({ Name = "F2South", Size = Vector3.new(92, 1, 3.3), Position = Vector3.new(0, FLOOR2_Y - 0.5, 32.85), Color = COLORS.floor2, Parent = floors })
	makePart({ Name = "F2East", Size = Vector3.new(76.5, 1, 16), Position = Vector3.new(6.25, FLOOR2_Y - 0.5, 23.2), Color = COLORS.floor2, Parent = floors })
	makePart({ Name = "F2West", Size = Vector3.new(2.5, 1, 16), Position = Vector3.new(-43.25, FLOOR2_Y - 0.5, 23.2), Color = COLORS.floor2, Parent = floors })

	-- Third floor: hole at x[-42,-32], z[-2,15] for the second staircase flight
	makePart({ Name = "F3North", Size = Vector3.new(92, 1, 32.5), Position = Vector3.new(0, FLOOR3_Y - 0.5, -18.25), Color = COLORS.floor3, Parent = floors })
	makePart({ Name = "F3South", Size = Vector3.new(92, 1, 19.5), Position = Vector3.new(0, FLOOR3_Y - 0.5, 24.75), Color = COLORS.floor3, Parent = floors })
	makePart({ Name = "F3East", Size = Vector3.new(76.5, 1, 17), Position = Vector3.new(6.25, FLOOR3_Y - 0.5, 6.5), Color = COLORS.floor3, Parent = floors })
	makePart({ Name = "F3West", Size = Vector3.new(2.5, 1, 17), Position = Vector3.new(-43.25, FLOOR3_Y - 0.5, 6.5), Color = COLORS.floor3, Parent = floors })

	-- Cozy trim strips on the wall edges of each floor
	for _, y in ipairs({ 0, FLOOR2_Y, FLOOR3_Y }) do
		makePart({ Size = Vector3.new(89.5, 0.5, 0.3), Position = Vector3.new(0, y + 0.25, -34.05), Color = COLORS.pink, Parent = floors, CanCollide = false })
		makePart({ Size = Vector3.new(0.3, 0.5, 69), Position = Vector3.new(44.05, y + 0.25, 0), Color = COLORS.lavender, Parent = floors, CanCollide = false })
	end

	----------------------------------------------------------------------
	-- Staircase (two flights)
	----------------------------------------------------------------------
	local stairsFolder = Instance.new("Folder")
	stairsFolder.Name = "Staircase"
	stairsFolder.Parent = parent

	for i = 1, 20 do
		local topY = 0.7 * i
		local zMin = 15.2 + (i - 1) * 0.8
		makePart({
			Name = "StepA" .. i,
			Size = Vector3.new(8, 0.7, 0.82),
			Position = Vector3.new(-37, topY - 0.35, zMin + 0.4),
			Color = (i % 2 == 0) and COLORS.cream or COLORS.pink,
			Parent = stairsFolder,
		})
	end
	for i = 1, 20 do
		local topY = FLOOR2_Y + 0.7 * i
		local zMax = 14 - (i - 1) * 0.8
		makePart({
			Name = "StepB" .. i,
			Size = Vector3.new(8, 0.7, 0.82),
			Position = Vector3.new(-37, topY - 0.35, zMax - 0.4),
			Color = (i % 2 == 0) and COLORS.cream or COLORS.blue,
			Parent = stairsFolder,
		})
	end

	-- Stair barriers (removed by restoration)
	local function makeBarrier(upgradeId, position, size, text)
		local barrier = makePart({
			Name = "Barrier_" .. upgradeId,
			Size = size,
			Position = position,
			Color = Color3.fromRGB(255, 170, 180),
			Material = Enum.Material.ForceField,
			Transparency = 0.35,
			CanCollide = true,
			CanQuery = false,
			Parent = stairsFolder,
		})
		local gui, label = PartKit.surfaceLabel(barrier, Enum.NormalId.Back, text, {
			CanvasSize = Vector2.new(600, 220),
			TextColor = COLORS.navy,
			BackgroundColor = COLORS.cream,
			BackgroundTransparency = 0.1,
			MaxTextSize = 70,
		})
		stairBarriers[upgradeId] = { part = barrier, gui = gui, label = label }
	end
	makeBarrier("staircase", Vector3.new(-37, 3.2, 15.0), Vector3.new(8.6, 6.4, 0.4), "Restore the staircase\nto go upstairs")
	makeBarrier("floor3", Vector3.new(-37, FLOOR2_Y + 3.2, 13.8), Vector3.new(8.6, 6.4, 0.4), "Unlock the third floor\nto go higher")

	----------------------------------------------------------------------
	-- Lamps (light groups toggled by restoration)
	----------------------------------------------------------------------
	local lampsFolder = Instance.new("Folder")
	lampsFolder.Name = "Lamps"
	lampsFolder.Parent = parent

	local function addLightGroup(upgradeId, bulbPositions, opts)
		opts = opts or {}
		local group = {
			upgrade = upgradeId,
			lights = {},
			bulbs = {},
			onBrightness = opts.onBrightness or 2.2,
			offBrightness = opts.offBrightness or 0,
			colorOn = opts.colorOn or Color3.fromRGB(255, 228, 180),
			colorOff = opts.colorOff or Color3.fromRGB(120, 118, 140),
			range = opts.range or 34,
		}
		for _, pos in ipairs(bulbPositions) do
			local ceilingY = pos.Y + 0.35
			-- fixture plate
			makePart({ Size = Vector3.new(2.6, 0.25, 2.6), Position = Vector3.new(pos.X, ceilingY + 0.25, pos.Z), Color = COLORS.cream, CanCollide = false, Parent = lampsFolder })
			local bulb = PartKit.ball({
				Diameter = 1.2,
				Position = Vector3.new(pos.X, ceilingY, pos.Z),
				Color = group.colorOff,
				Material = opts.baseDim and Enum.Material.Neon or Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = lampsFolder,
			})
			local light = PartKit.light(bulb, {
				Color = group.colorOn,
				Brightness = opts.baseDim and 0.5 or 0,
				Range = group.range,
			})
			table.insert(group.bulbs, bulb)
			table.insert(group.lights, light)
		end
		table.insert(lights, group)
	end

	-- Always-on dim base lamps (the building feels dim until restored).
	addLightGroup(nil, {
		Vector3.new(24, 12.5, 4),
		Vector3.new(-24, 12.5, -16),
		Vector3.new(24, 12.5, -22),
		Vector3.new(-24, FLOOR2_Y + 12.2, -2),
		Vector3.new(12, FLOOR2_Y + 12.2, 14),
		Vector3.new(-14, FLOOR3_Y + 12.2, 16),
		Vector3.new(14, FLOOR3_Y + 12.2, 22),
	}, { baseDim = true, colorOn = Color3.fromRGB(220, 210, 240) })

	-- Entrance lights (free restoration)
	addLightGroup("entrance", {
		Vector3.new(0, 12.5, 27),
		Vector3.new(0, 12.5, 14),
		Vector3.new(0, 12.5, 1),
		Vector3.new(10, 12.5, 18),
	}, { colorOn = Color3.fromRGB(255, 226, 170) })

	-- Staircase lights
	addLightGroup("staircase", {
		Vector3.new(-37, 12.3, 20),
		Vector3.new(-37, 12.3, 27),
		Vector3.new(-37, FLOOR2_Y + 12.2, 10),
		Vector3.new(-37, FLOOR2_Y + 12.2, 1),
	}, { colorOn = Color3.fromRGB(255, 218, 190), range = 26 })

	-- Second floor corridor lights
	addLightGroup("floor2", {
		Vector3.new(-24, FLOOR2_Y + 12.2, -22),
		Vector3.new(0, FLOOR2_Y + 12.2, -24),
		Vector3.new(-24, FLOOR2_Y + 12.2, -4),
		Vector3.new(5, FLOOR2_Y + 12.2, 8),
	}, { colorOn = Color3.fromRGB(226, 214, 255) })

	-- Memory Hall lights
	addLightGroup("memory_hall", {
		Vector3.new(32, FLOOR2_Y + 12.2, -18),
		Vector3.new(32, FLOOR2_Y + 12.2, 0),
		Vector3.new(32, FLOOR2_Y + 12.2, 18),
	}, { colorOn = Color3.fromRGB(255, 228, 168) })

	-- Third floor lights
	addLightGroup("floor3", {
		Vector3.new(-15, FLOOR3_Y + 12.2, -26),
		Vector3.new(4, FLOOR3_Y + 12.2, -26),
		Vector3.new(22, FLOOR3_Y + 12.2, -26),
		Vector3.new(36, FLOOR3_Y + 12.2, -22),
		Vector3.new(-12, FLOOR3_Y + 12.2, -4),
		Vector3.new(18, FLOOR3_Y + 12.2, 2),
	}, { colorOn = Color3.fromRGB(206, 226, 255) })

	----------------------------------------------------------------------
	-- Dust patches (hidden by restoration)
	----------------------------------------------------------------------
	local dustFolder = Instance.new("Folder")
	dustFolder.Name = "Dust"
	dustFolder.Parent = parent

	local function addDust(upgradeId, positions)
		dustGroups[upgradeId] = dustGroups[upgradeId] or {}
		for _, pos in ipairs(positions) do
			local part = makePart({
				Size = Vector3.new(11, 0.08, 7),
				Position = pos,
				Color = COLORS.dust,
				Transparency = 0.45,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = dustFolder,
			})
			table.insert(dustGroups[upgradeId], part)
		end
	end
	addDust("entrance", { Vector3.new(6, 0.06, 27), Vector3.new(-8, 0.06, 19), Vector3.new(12, 0.06, 13) })
	addDust("staircase", { Vector3.new(-37, 0.06, 20), Vector3.new(-37, FLOOR2_Y + 0.06, 30), Vector3.new(-37, FLOOR2_Y + 0.06, 8) })
	addDust("memory_hall", { Vector3.new(32, FLOOR2_Y + 0.06, -12), Vector3.new(32, FLOOR2_Y + 0.06, 12), Vector3.new(27, FLOOR2_Y + 0.06, 0) })
	addDust("floor2", { Vector3.new(0, FLOOR2_Y + 0.06, -22), Vector3.new(-26, FLOOR2_Y + 0.06, -8), Vector3.new(8, FLOOR2_Y + 0.06, 10) })
	addDust("floor3", { Vector3.new(-15, FLOOR3_Y + 0.06, -24), Vector3.new(5, FLOOR3_Y + 0.06, -14), Vector3.new(25, FLOOR3_Y + 0.06, -24), Vector3.new(36, FLOOR3_Y + 0.06, -10) })

	----------------------------------------------------------------------
	-- Plants (appear with restoration)
	----------------------------------------------------------------------
	local plantsFolder = Instance.new("Folder")
	plantsFolder.Name = "Plants"
	plantsFolder.Parent = parent

	local function makePlant(pos, leafColor)
		local parts = {}
		local function add(part)
			part.CanCollide = false
			part:SetAttribute("BaseTransparency", 0)
			table.insert(parts, part)
			return part
		end
		add(PartKit.cyl({ Size = Vector3.new(1.6, 1.1, 1.6), Position = Vector3.new(pos.X, pos.Y + 0.55, pos.Z), Color = COLORS.pot, Parent = plantsFolder }))
		add(PartKit.cyl({ Size = Vector3.new(0.4, 1.8, 0.4), Position = Vector3.new(pos.X, pos.Y + 1.9, pos.Z), Color = Color3.fromRGB(150, 200, 160), Parent = plantsFolder }))
		for i = 1, 4 do
			local angle = (i / 4) * math.pi * 2
			add(PartKit.ball({
				Diameter = 1.5,
				Position = Vector3.new(pos.X + math.cos(angle) * 0.8, pos.Y + 2.6 + (i % 2) * 0.5, pos.Z + math.sin(angle) * 0.8),
				Color = leafColor or COLORS.leaf,
				Parent = plantsFolder,
			}))
		end
		return parts
	end

	local function addPlants(upgradeId, positions, leafColor)
		plantGroups[upgradeId] = plantGroups[upgradeId] or {}
		for _, pos in ipairs(positions) do
			for _, part in ipairs(makePlant(pos, leafColor)) do
				table.insert(plantGroups[upgradeId], part)
			end
		end
	end
	addPlants("entrance", { Vector3.new(-13, 0, 31), Vector3.new(13, 0, 31) }, Color3.fromRGB(170, 226, 186))
	addPlants("staircase", { Vector3.new(-30.5, 0, 13.5), Vector3.new(-30.5, FLOOR3_Y, -5) }, Color3.fromRGB(170, 226, 186))
	addPlants("memory_hall", { Vector3.new(22.5, FLOOR2_Y, -12), Vector3.new(22.5, FLOOR2_Y, 12), Vector3.new(42, FLOOR2_Y, -28), Vector3.new(42, FLOOR2_Y, 28) }, Color3.fromRGB(255, 214, 150))
	addPlants("floor2", { Vector3.new(-31, FLOOR2_Y, -31), Vector3.new(31, FLOOR2_Y, -31) }, Color3.fromRGB(200, 190, 255))
	addPlants("floor3", { Vector3.new(-31, FLOOR3_Y, -31), Vector3.new(42, FLOOR3_Y, -30) }, Color3.fromRGB(168, 214, 255))

	----------------------------------------------------------------------
	-- Spawn area (entrance)
	----------------------------------------------------------------------
	local entrance = Instance.new("Folder")
	entrance.Name = "Entrance"
	entrance.Parent = parent

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "LobbySpawn"
	spawnLocation.Size = Vector3.new(9, 0.4, 9)
	spawnLocation.Position = Vector3.new(0, 0.2, 27)
	spawnLocation.Anchored = true
	spawnLocation.CanCollide = true
	spawnLocation.Color = COLORS.mint
	spawnLocation.Material = Enum.Material.SmoothPlastic
	spawnLocation.TopSurface = Enum.SurfaceType.Smooth
	spawnLocation.Duration = 0
	spawnLocation.Neutral = true
	spawnLocation.Parent = entrance

	makePart({ Name = "Rug", Size = Vector3.new(16, 0.08, 16), Shape = Enum.PartType.Ball, Position = Vector3.new(0, -0.5, 26), Color = COLORS.pink, CanCollide = false, Parent = entrance, Transparency = 0.1 })
	-- Welcome mat in front of the spawn
	makePart({ Name = "Mat", Size = Vector3.new(8, 0.08, 4), Position = Vector3.new(0, 0.05, 20.8), Color = Color3.fromRGB(255, 226, 234), CanCollide = false, Parent = entrance })

	-- Sign post near the spawn
	local signPost = makePart({ Name = "SignPost", Size = Vector3.new(0.5, 5.2, 0.5), Position = Vector3.new(-7, 2.6, 19.5), Color = COLORS.goldDeep, CanCollide = false, Parent = entrance })
	local signBoard = makePart({ Name = "SignBoard", Size = Vector3.new(9, 2.8, 0.3), Position = Vector3.new(-7, 5.6, 19.5), Color = COLORS.cream, CanCollide = false, Parent = entrance })
	PartKit.surfaceLabel(signBoard, Enum.NormalId.Back, "EVERROOM\nOne door. A thousand little wonders.", {
		CanvasSize = Vector2.new(700, 240),
		TextColor = COLORS.navy,
		MaxTextSize = 60,
	})
	PartKit.surfaceLabel(signBoard, Enum.NormalId.Front, "Talk to Mallow, then step into a glowing door.", {
		CanvasSize = Vector2.new(700, 240),
		TextColor = COLORS.navy,
		MaxTextSize = 48,
	})

	-- Big title on the south wall (behind the spawn)
	local titleBoard = makePart({ Name = "TitleBoard", Size = Vector3.new(26, 3.4, 0.4), Position = Vector3.new(0, 10.4, 34.0), Color = COLORS.gold, CanCollide = false, Parent = entrance })
	PartKit.surfaceLabel(titleBoard, Enum.NormalId.Front, "EVERROOM", {
		CanvasSize = Vector2.new(1000, 200),
		TextColor = COLORS.navy,
		MaxTextSize = 150,
	})

	-- Bench near Mallow
	makePart({ Name = "BenchSeat", Size = Vector3.new(6, 0.5, 1.8), Position = Vector3.new(14, 1.4, 29.5), Color = COLORS.lavender, Parent = entrance })
	makePart({ Name = "BenchBack", Size = Vector3.new(6, 2.2, 0.4), Position = Vector3.new(14, 2.6, 30.2), Color = COLORS.lavender, Parent = entrance })
	makePart({ Name = "BenchLegL", Size = Vector3.new(0.4, 1.2, 1.6), Position = Vector3.new(11.4, 0.6, 29.5), Color = COLORS.cream, Parent = entrance })
	makePart({ Name = "BenchLegR", Size = Vector3.new(0.4, 1.2, 1.6), Position = Vector3.new(16.6, 0.6, 29.5), Color = COLORS.cream, Parent = entrance })

	----------------------------------------------------------------------
	-- Mallow the caretaker
	----------------------------------------------------------------------
	local mallow = Instance.new("Folder")
	mallow.Name = "Mallow"
	mallow.Parent = parent
	local MX, MZ = 8, 21
	local mallowBody = PartKit.ball({ Name = "Body", Diameter = 3.4, Position = Vector3.new(MX, 1.9, MZ), Color = Color3.fromRGB(255, 224, 224), Parent = mallow })
	PartKit.ball({ Name = "Belly", Diameter = 2.3, Position = Vector3.new(MX, 1.75, MZ + 0.6), Color = Color3.fromRGB(255, 244, 238), Parent = mallow })
	PartKit.ball({ Name = "Head", Diameter = 2.8, Position = Vector3.new(MX, 4.3, MZ), Color = Color3.fromRGB(255, 236, 232), Parent = mallow })
	PartKit.ball({ Name = "EarL", Diameter = 1.1, Position = Vector3.new(MX - 0.95, 5.75, MZ), Color = Color3.fromRGB(255, 190, 205), Parent = mallow })
	PartKit.ball({ Name = "EarR", Diameter = 1.1, Position = Vector3.new(MX + 0.95, 5.75, MZ), Color = Color3.fromRGB(255, 190, 205), Parent = mallow })
	PartKit.ball({ Name = "EyeL", Diameter = 0.44, Position = Vector3.new(MX - 0.55, 4.4, MZ + 1.28), Color = Color3.fromRGB(44, 44, 72), CanCollide = false, Parent = mallow })
	PartKit.ball({ Name = "EyeR", Diameter = 0.44, Position = Vector3.new(MX + 0.55, 4.4, MZ + 1.28), Color = Color3.fromRGB(44, 44, 72), CanCollide = false, Parent = mallow })
	PartKit.ball({ Name = "CheekL", Diameter = 0.5, Position = Vector3.new(MX - 1.02, 4.0, MZ + 1.1), Color = Color3.fromRGB(255, 170, 190), Transparency = 0.25, CanCollide = false, Parent = mallow })
	PartKit.ball({ Name = "CheekR", Diameter = 0.5, Position = Vector3.new(MX + 1.02, 4.0, MZ + 1.1), Color = Color3.fromRGB(255, 170, 190), Transparency = 0.25, CanCollide = false, Parent = mallow })
	local mallowCore = PartKit.ball({ Name = "Core", Diameter = 0.95, Position = Vector3.new(MX, 2.6, MZ + 1.55), Color = Color3.fromRGB(255, 222, 140), Material = Enum.Material.Neon, CanCollide = false, Parent = mallow })
	PartKit.light(mallowCore, { Color = Color3.fromRGB(255, 222, 150), Brightness = 1.3, Range = 12 })
	PartKit.ball({ Name = "FootL", Diameter = 0.95, Position = Vector3.new(MX - 0.9, 0.48, MZ + 0.5), Color = Color3.fromRGB(255, 236, 232), Parent = mallow })
	PartKit.ball({ Name = "FootR", Diameter = 0.95, Position = Vector3.new(MX + 0.9, 0.48, MZ + 0.5), Color = Color3.fromRGB(255, 236, 232), Parent = mallow })

	Registry.add(registry, "bld_mallow", mallowBody, {
		kind = "Mallow",
		prompt = "Talk to Mallow",
		range = 10,
	})

	-- Gentle bobbing animation (a few anchored parts, cheap to move).
	task.spawn(function()
		local runService = game:GetService("RunService")
		local basePivot = nil
		while mallow.Parent do
			if not basePivot then
				basePivot = mallow:GetPivot()
			end
			local t = os.clock()
			if basePivot then
				local ok = pcall(function()
					mallow:PivotTo(basePivot + Vector3.new(0, math.sin(t * 2) * 0.22, 0))
				end)
				if not ok then
					basePivot = nil
				end
			end
			runService.Heartbeat:Wait()
		end
	end)

	----------------------------------------------------------------------
	-- Doors
	----------------------------------------------------------------------
	local doorsFolder = Instance.new("Folder")
	doorsFolder.Name = "Doors"
	doorsFolder.Parent = parent

	local DOOR_LAYOUT = {
		{ id = "welcome_room", x = -27, y = 0 },
		{ id = "cloud_kitchen", x = -9, y = 0 },
		{ id = "upside_garden", x = 9, y = 0 },
		{ id = "sleepy_giant", x = 27, y = 0 },
		{ id = "bubble_bay", x = -24, y = FLOOR2_Y },
		{ id = "toymaker_workshop", x = -3, y = FLOOR2_Y },
		{ id = "starry_library", x = 16, y = FLOOR2_Y },
		{ id = "tiny_train_station", x = -15, y = FLOOR3_Y },
		{ id = "mirror_maze", x = 3, y = FLOOR3_Y },
		{ id = "moonlight_attic", x = 21, y = FLOOR3_Y },
	}

	local function buildDoor(cfg, x, yBase)
		local wallZ = INNER_NORTH_Z
		local accent = cfg.accent
		local folder = Instance.new("Folder")
		folder.Name = "Door" .. cfg.number .. "_" .. cfg.id
		folder.Parent = doorsFolder

		-- Frame
		makePart({ Size = Vector3.new(0.9, 10.6, 1.4), Position = Vector3.new(x - 3.5, yBase + 5.3, wallZ + 0.5), Color = COLORS.cream, Parent = folder })
		makePart({ Size = Vector3.new(0.9, 10.6, 1.4), Position = Vector3.new(x + 3.5, yBase + 5.3, wallZ + 0.5), Color = COLORS.cream, Parent = folder })
		makePart({ Size = Vector3.new(7.9, 1.1, 1.4), Position = Vector3.new(x, yBase + 10.9, wallZ + 0.5), Color = COLORS.cream, Parent = folder })

		-- Door slab (interactable)
		local slab = makePart({
			Name = "DoorSlab",
			Size = Vector3.new(6, 9.6, 0.5),
			Position = Vector3.new(x, yBase + 4.8, wallZ + 0.45),
			Color = accent,
			Parent = folder,
		})
		-- Round window
		local window = PartKit.ball({
			Name = "Window",
			Diameter = 1.8,
			Position = Vector3.new(x, yBase + 6.9, wallZ + 0.72),
			Color = Color3.fromRGB(255, 244, 210),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = folder,
		})
		-- Knob
		PartKit.ball({
			Diameter = 0.45,
			Position = Vector3.new(x + 2.1, yBase + 4.4, wallZ + 0.78),
			Color = COLORS.gold,
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = folder,
		})
		-- Floor mat in front of the door
		makePart({
			Size = Vector3.new(7, 0.08, 3),
			Position = Vector3.new(x, yBase + 0.05, wallZ + 2.6),
			Color = accent:Lerp(Color3.new(1, 1, 1), 0.35),
			CanCollide = false,
			Parent = folder,
		})

		-- Name plaque above the door
		local plaque = makePart({
			Name = "Plaque",
			Size = Vector3.new(7.6, 1.9, 0.35),
			Position = Vector3.new(x, yBase + 12.4, wallZ + 0.75),
			Color = COLORS.cream,
			CanCollide = false,
			Parent = folder,
		})
		PartKit.surfaceLabel(plaque, Enum.NormalId.Back, string.format("%d  ·  %s", cfg.number, cfg.name), {
			CanvasSize = Vector2.new(760, 190),
			TextColor = COLORS.navy,
			MaxTextSize = 84,
		})
		-- Lock status strip
		local lockPart = makePart({
			Name = "LockStrip",
			Size = Vector3.new(4.4, 0.6, 0.2),
			Position = Vector3.new(x, yBase + 11.0, wallZ + 1.25),
			Color = COLORS.locked,
			CanCollide = false,
			Parent = folder,
		})
		local _, lockLabel = PartKit.surfaceLabel(lockPart, Enum.NormalId.Back, "LOCKED", {
			CanvasSize = Vector2.new(440, 60),
			TextColor = COLORS.white,
			MaxTextSize = 46,
			BackgroundTransparency = 1,
		})

		Registry.add(registry, "door_" .. cfg.id, slab, {
			kind = "Door",
			prompt = "Enter " .. cfg.name,
			range = 11,
			data = { roomId = cfg.id },
		})

		building.doors[cfg.id] = {
			requiredUpgrade = cfg.requiredUpgrade,
			slab = slab,
			window = window,
			lockPart = lockPart,
			lockLabel = lockLabel,
			accent = accent,
		}
	end

	for _, item in ipairs(DOOR_LAYOUT) do
		local cfg = RoomConfig.get(item.id)
		if cfg then
			buildDoor(cfg, item.x, item.y)
		end
	end

	----------------------------------------------------------------------
	-- The mysterious future door (third floor, east side)
	----------------------------------------------------------------------
	local futureFolder = Instance.new("Folder")
	futureFolder.Name = "FutureDoor"
	futureFolder.Parent = doorsFolder
	local FX = 37
	local FY = FLOOR3_Y
	makePart({ Size = Vector3.new(1.2, 11.4, 1.5), Position = Vector3.new(FX - 4.2, FY + 5.7, INNER_NORTH_Z + 0.6), Color = COLORS.gold, Parent = futureFolder })
	makePart({ Size = Vector3.new(1.2, 11.4, 1.5), Position = Vector3.new(FX + 4.2, FY + 5.7, INNER_NORTH_Z + 0.6), Color = COLORS.gold, Parent = futureFolder })
	makePart({ Size = Vector3.new(9.6, 1.3, 1.5), Position = Vector3.new(FX, FY + 11.9, INNER_NORTH_Z + 0.6), Color = COLORS.gold, Parent = futureFolder })
	local futureSlab = makePart({
		Name = "FutureSlab",
		Size = Vector3.new(7, 10.4, 0.6),
		Position = Vector3.new(FX, FY + 5.2, INNER_NORTH_Z + 0.5),
		Color = Color3.fromRGB(64, 72, 130),
		Parent = futureFolder,
	})
	local futureRing = PartKit.cyl({
		Size = Vector3.new(5, 0.25, 5),
		Position = Vector3.new(FX, FY + 6.4, INNER_NORTH_Z + 0.85),
		Rotation = Vector3.new(90, 0, 0),
		Color = COLORS.gold,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = futureFolder,
	})
	futureRing.CanCollide = false
	PartKit.ball({ Diameter = 0.9, Position = Vector3.new(FX, FY + 6.4, INNER_NORTH_Z + 1.0), Color = Color3.fromRGB(200, 196, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = futureFolder })
	local futurePlaque = makePart({ Size = Vector3.new(8.4, 1.8, 0.35), Position = Vector3.new(FX, FY + 12.9, INNER_NORTH_Z + 0.75), Color = Color3.fromRGB(64, 72, 130), CanCollide = false, Parent = futureFolder })
	PartKit.surfaceLabel(futurePlaque, Enum.NormalId.Back, "???  ·  Coming in a later chapter", {
		CanvasSize = Vector2.new(840, 180),
		TextColor = COLORS.gold,
		MaxTextSize = 70,
	})
	Registry.add(registry, "bld_future_door", futureSlab, {
		kind = "FutureDoor",
		prompt = "Inspect the Mysterious Door",
		range = 11,
	})

	----------------------------------------------------------------------
	-- Memory Hall (second floor, east side)
	----------------------------------------------------------------------
	local hallFolder = Instance.new("Folder")
	hallFolder.Name = "MemoryHall"
	hallFolder.Parent = parent

	local HALL_X = 20.5
	-- Partition walls with a wide opening in the middle
	makePart({ Size = Vector3.new(0.8, 12, 28.25), Position = Vector3.new(HALL_X, FLOOR2_Y + 6, -20.125), Color = Color3.fromRGB(252, 240, 226), Parent = hallFolder })
	makePart({ Size = Vector3.new(0.8, 12, 28.25), Position = Vector3.new(HALL_X, FLOOR2_Y + 6, 20.125), Color = Color3.fromRGB(252, 240, 226), Parent = hallFolder })
	makePart({ Size = Vector3.new(0.9, 2, 12), Position = Vector3.new(HALL_X, FLOOR2_Y + 11, 0), Color = COLORS.gold, Parent = hallFolder })
	makePart({ Size = Vector3.new(24.3, 0.05, 68.4), Position = Vector3.new(32.2, FLOOR2_Y + 0.03, 0), Color = Color3.fromRGB(252, 238, 214), CanCollide = false, Parent = hallFolder })

	local hallSign = makePart({
		Name = "MemoryHallSign",
		Size = Vector3.new(0.4, 2.4, 10),
		Position = Vector3.new(HALL_X - 0.55, FLOOR2_Y + 9.2, 0),
		Color = COLORS.gold,
		CanCollide = false,
		Parent = hallFolder,
	})
	PartKit.surfaceLabel(hallSign, Enum.NormalId.Left, "MEMORY HALL", {
		CanvasSize = Vector2.new(760, 180),
		TextColor = COLORS.navy,
		MaxTextSize = 110,
	})
	Registry.add(registry, "bld_memory_hall", hallSign, {
		kind = "MemoryHall",
		prompt = "View the Memory Hall",
		range = 11,
	})

	-- Ten Memory displays (two rows of five)
	local pedestalX = { 26.5, 37 }
	local pedestalZ = { -26, -13, 0, 13, 26 }
	for index, roomId in ipairs(RoomConfig.Order) do
		local cfg = RoomConfig.get(roomId)
		local col = (index - 1) % 5
		local row = math.floor((index - 1) / 5)
		local px = pedestalX[row + 1]
		local pz = pedestalZ[col + 1]

		PartKit.cyl({ Size = Vector3.new(2.4, 1.5, 2.4), Position = Vector3.new(px, FLOOR2_Y + 0.75, pz), Color = COLORS.cream, Parent = hallFolder })
		PartKit.cyl({ Size = Vector3.new(2.8, 0.3, 2.8), Position = Vector3.new(px, FLOOR2_Y + 1.65, pz), Color = COLORS.gold, Parent = hallFolder })
		local orb = PartKit.ball({
			Name = "MemoryOrb_" .. cfg.memoryId,
			Diameter = 1.6,
			Position = Vector3.new(px, FLOOR2_Y + 3.4, pz),
			Color = Color3.fromRGB(120, 116, 150),
			CanCollide = false,
			Parent = hallFolder,
		})
		local light = PartKit.light(orb, { Color = cfg.memoryColor, Brightness = 0, Range = 14 })
		local cloth = PartKit.ball({
			Name = "Cover_" .. cfg.memoryId,
			Diameter = 2.3,
			Position = Vector3.new(px, FLOOR2_Y + 3.4, pz),
			Color = COLORS.dust,
			CanCollide = false,
			Parent = hallFolder,
		})
		local _, billboardLabel = PartKit.billboard(orb, "? ? ?", {
			Size = UDim2.fromOffset(230, 56),
			Offset = Vector3.new(0, 1.7, 0),
			MaxDistance = 42,
			TextColor = COLORS.navy,
			BackgroundColor = COLORS.cream,
			BackgroundTransparency = 0.15,
		})
		table.insert(building.memoryDisplays, {
			roomId = roomId,
			memoryId = cfg.memoryId,
			memoryName = cfg.memoryName,
			memoryColor = cfg.memoryColor,
			orb = orb,
			light = light,
			cloth = cloth,
			label = billboardLabel,
		})
	end

	----------------------------------------------------------------------
	-- Bookshelf secret (ground floor, east wall)
	----------------------------------------------------------------------
	shelfModel = Instance.new("Folder")
	shelfModel.Name = "Bookshelf"
	shelfModel.Parent = parent

	local shelfFrame = makePart({
		Name = "ShelfFrame",
		Size = Vector3.new(2.5, 7, 6),
		Position = Vector3.new(43.0, 3.5, -8),
		Color = Color3.fromRGB(206, 178, 150),
		Parent = shelfModel,
	})
	table.insert(shelfParts, shelfFrame)
	local bookColors = { COLORS.pink, COLORS.blue, COLORS.mint, COLORS.lavender, COLORS.gold }
	for shelfIndex = 0, 3 do
		local shelfBoard = makePart({
			Size = Vector3.new(0.5, 0.25, 5.4),
			Position = Vector3.new(41.65, 1.35 + shelfIndex * 1.55, -8),
			Color = COLORS.cream,
			Parent = shelfModel,
		})
		table.insert(shelfParts, shelfBoard)
		for bookIndex = 1, 5 do
			local book = makePart({
				Size = Vector3.new(0.55, 1.1, 0.6),
				Position = Vector3.new(41.55, 1.98 + shelfIndex * 1.55, -10.3 + bookIndex * 0.95),
				Color = bookColors[((shelfIndex + bookIndex) % #bookColors) + 1],
				Parent = shelfModel,
			})
			table.insert(shelfParts, book)
		end
	end
	Registry.add(registry, "bld_bookshelf", shelfFrame, {
		kind = "Bookshelf",
		prompt = "Inspect the Bookshelf",
		range = 10,
	})

	-- The hidden nook door behind the bookshelf
	local nookDoor = makePart({
		Name = "NookDoor",
		Size = Vector3.new(0.4, 5.4, 3.2),
		Position = Vector3.new(43.9, 2.8, -8),
		Color = Color3.fromRGB(64, 72, 130),
		CanCollide = false,
		Parent = parent,
	})
	local nookStar = PartKit.ball({
		Diameter = 0.7,
		Position = Vector3.new(43.6, 3.4, -8),
		Color = COLORS.gold,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = parent,
	})
	PartKit.light(nookStar, { Color = COLORS.gold, Brightness = 1.2, Range = 12 })

	function building.revealBookshelf()
		if shelfRevealed then
			return
		end
		shelfRevealed = true
		local info = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, part in ipairs(shelfParts) do
			local target = part.Position + Vector3.new(0, 0, 4.6)
			TweenService:Create(part, info, { Position = target }):Play()
		end
	end

	----------------------------------------------------------------------
	-- The mysterious drawing (ground floor, west wall)
	----------------------------------------------------------------------
	local frame = makePart({ Name = "DrawingFrame", Size = Vector3.new(0.5, 7.2, 10.2), Position = Vector3.new(-44.1, 6.5, 4), Color = COLORS.gold, CanCollide = false, Parent = parent })
	local canvas = makePart({ Name = "DrawingCanvas", Size = Vector3.new(0.25, 5.6, 8.6), Position = Vector3.new(-43.9, 6.5, 4), Color = Color3.fromRGB(150, 146, 168), CanCollide = false, Parent = parent })
	local _, canvasLabel = PartKit.surfaceLabel(canvas, Enum.NormalId.Right, "~ a quiet\nhouse ~", {
		CanvasSize = Vector2.new(620, 420),
		TextColor = COLORS.navy,
		MaxTextSize = 96,
	})
	local canvasLight = PartKit.light(canvas, { Color = COLORS.gold, Brightness = 0, Range = 16 })
	Registry.add(registry, "bld_drawing", canvas, {
		kind = "Drawing",
		prompt = "Look at the Drawing",
		range = 10,
	})
	drawing = { frame = frame, canvas = canvas, label = canvasLabel, light = canvasLight }

	----------------------------------------------------------------------
	-- Restoration Stand (ground floor center-west)
	----------------------------------------------------------------------
	local standFolder = Instance.new("Folder")
	standFolder.Name = "RestorationStand"
	standFolder.Parent = parent
	local SX, SZ = -16, 4
	PartKit.cyl({ Size = Vector3.new(4.4, 0.5, 4.4), Position = Vector3.new(SX, 0.25, SZ), Color = COLORS.cream, Parent = standFolder })
	PartKit.cyl({ Size = Vector3.new(1.6, 2.6, 1.6), Position = Vector3.new(SX, 1.8, SZ), Color = COLORS.lavender, Parent = standFolder })
	local standOrb = PartKit.ball({
		Name = "StandOrb",
		Diameter = 2.2,
		Position = Vector3.new(SX, 4.4, SZ),
		Color = COLORS.gold,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = standFolder,
	})
	PartKit.light(standOrb, { Color = COLORS.gold, Brightness = 1.6, Range = 22 })
	PartKit.particles(standOrb, { Rate = 6, Size = NumberSequence.new(0.22), Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.4, 1.1), Colors = { COLORS.gold, Color3.fromRGB(255, 244, 210) } })
	local standPlaque = makePart({
		Size = Vector3.new(6.4, 1.5, 0.35),
		Position = Vector3.new(SX, 1.3, SZ + 2.5),
		Color = COLORS.cream,
		CanCollide = false,
		Parent = standFolder,
	})
	PartKit.surfaceLabel(standPlaque, Enum.NormalId.Back, "RESTORATION STAND\nSpend Starbits to wake the building", {
		CanvasSize = Vector2.new(700, 180),
		TextColor = COLORS.navy,
		MaxTextSize = 58,
	})
	Registry.add(registry, "bld_restoration_stand", standOrb, {
		kind = "RestorationStand",
		prompt = "Open the Restoration Stand",
		range = 11,
	})

	----------------------------------------------------------------------
	-- Exterior: floating pastel island + soft clouds
	----------------------------------------------------------------------
	local exterior = Instance.new("Folder")
	exterior.Name = "Exterior"
	exterior.Parent = parent
	PartKit.cyl({ Name = "Island", Size = Vector3.new(250, 3, 250), Position = Vector3.new(0, -3, 0), Color = Color3.fromRGB(226, 240, 226), CanCollide = true, Parent = exterior })
	local cloudPositions = {
		Vector3.new(85, 12, -40), Vector3.new(-95, 22, 20), Vector3.new(30, 34, 100),
		Vector3.new(-60, 40, -95), Vector3.new(110, 28, 55), Vector3.new(-120, 16, -30),
		Vector3.new(0, 52, -120), Vector3.new(70, 46, 20),
	}
	for _, pos in ipairs(cloudPositions) do
		local cloud = Instance.new("Folder")
		cloud.Name = "Cloud"
		cloud.Parent = exterior
		for i = 1, 3 do
			PartKit.ball({
				Diameter = 16 - i * 2.5,
				Position = pos + Vector3.new((i - 2) * 7, (i % 2) * 2.2, (i - 2) * 3),
				Color = Color3.fromRGB(255, 250, 255),
				Transparency = 0.25,
				CanCollide = false,
				CastShadow = false,
				Parent = cloud,
			})
		end
	end

	----------------------------------------------------------------------
	-- Restoration visuals
	----------------------------------------------------------------------
	local function applyRestoration(profile)
		local upgrades = profile.upgrades or {}
		local flags = profile.flags or {}
		local memories = profile.memories or {}

		-- Lights
		for _, group in ipairs(lights) do
			if group.upgrade then
				local on = upgrades[group.upgrade] == true
				for _, bulb in ipairs(group.bulbs) do
					if on then
						bulb.Color = group.colorOn
						bulb.Material = Enum.Material.Neon
					else
						bulb.Color = group.colorOff
						bulb.Material = Enum.Material.SmoothPlastic
					end
				end
				for _, light in ipairs(group.lights) do
					light.Color = group.colorOn
					light.Brightness = on and group.onBrightness or group.offBrightness
				end
			end
		end

		-- Dust
		for upgradeId, parts in pairs(dustGroups) do
			local cleaned = upgrades[upgradeId] == true
			for _, part in ipairs(parts) do
				part.Transparency = cleaned and 1 or 0.45
			end
		end

		-- Plants
		for upgradeId, parts in pairs(plantGroups) do
			local restored = upgrades[upgradeId] == true
			for _, part in ipairs(parts) do
				part.Transparency = restored and 0 or 1
			end
		end

		-- Stair barriers
		for upgradeId, barrier in pairs(stairBarriers) do
			local open = upgrades[upgradeId] == true
			barrier.part.CanCollide = not open
			barrier.part.Transparency = open and 1 or 0.35
			barrier.gui.Enabled = not open
		end

		-- Door locks
		for roomId, door in pairs(building.doors) do
			local locked = door.requiredUpgrade ~= nil and upgrades[door.requiredUpgrade] ~= true
			if locked then
				door.slab.Color = door.accent:Lerp(Color3.fromRGB(150, 148, 165), 0.55)
				door.window.Color = Color3.fromRGB(170, 168, 184)
				door.window.Material = Enum.Material.SmoothPlastic
				door.lockPart.Color = COLORS.locked
				door.lockLabel.Text = "LOCKED"
			else
				door.slab.Color = door.accent
				door.window.Color = Color3.fromRGB(255, 244, 210)
				door.window.Material = Enum.Material.Neon
				door.lockPart.Color = COLORS.open
				door.lockLabel.Text = "ENTER"
			end
		end

		-- Memory Hall displays
		local hallRestored = upgrades.memory_hall == true
		for _, display in ipairs(building.memoryDisplays) do
			local collected = memories[display.memoryId] == true
			if hallRestored then
				display.cloth.Transparency = 1
				display.orb.Material = collected and Enum.Material.Neon or Enum.Material.SmoothPlastic
				display.orb.Color = collected and display.memoryColor or Color3.fromRGB(120, 116, 150)
				display.orb.Transparency = 0
				display.light.Color = display.memoryColor
				display.light.Brightness = collected and 1.6 or 0
				display.label.Text = collected and display.memoryName or "? ? ?"
				display.label.TextColor3 = collected and COLORS.navy or Color3.fromRGB(120, 116, 150)
			else
				display.cloth.Transparency = 0
				display.orb.Transparency = 1
				display.light.Brightness = 0
				display.label.Text = "? ? ?"
				display.label.TextColor3 = Color3.fromRGB(120, 116, 150)
			end
		end

		-- Mysterious drawing
		if flags.allRoomsComplete == true then
			drawing.canvas.Color = Color3.fromRGB(255, 236, 190)
			drawing.canvas.Material = Enum.Material.Neon
			drawing.label.Text = "✦ ten windows\nshine ✦"
			drawing.label.TextColor3 = COLORS.navy
			drawing.light.Brightness = 1.4
		else
			drawing.canvas.Color = Color3.fromRGB(150, 146, 168)
			drawing.canvas.Material = Enum.Material.SmoothPlastic
			drawing.label.Text = "~ a quiet\nhouse ~"
			drawing.label.TextColor3 = COLORS.navy
			drawing.light.Brightness = 0
		end

		-- Bookshelf discovery already found by this player
		if flags.discoveryBookshelf == true then
			building.revealBookshelf()
		end
	end

	building.applyRestoration = applyRestoration

	-- Start in the "abandoned" look until a player's data applies restoration.
	applyRestoration({ upgrades = {}, flags = {}, memories = {} })

	return building
end

return BuildingBuilder
