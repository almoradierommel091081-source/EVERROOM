--[[
	ROOM 9 — MIRROR MAZE
	Theme : beautiful reflective crystal maze
	Task  : turn three mirrors so the light beam reaches the crystal
	Uses  : SpatialSystem (mirror rotation states + solution check)

	Puzzle grid (1 grid unit = 1.5 studs, +x east, +z south):
		Emitter at (0, 0) heading east.
		M1 at (16, 0)  -- must be "\"  (east -> south)
		M2 at (16, 16) -- must be "\"  (south -> east)
		M3 at (34, 16) -- must be "/"  (east -> north)
		Crystal target at (34, 2).
	Mirror states 0..3 rotate 90 degrees each turn:
		even state (0, 2) = "/" mirror, odd state (1, 3) = "\" mirror.
	Initial states: m1 = 0, m2 = 0, m3 = 1  (each needs one turn).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpatialSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SpatialSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local MIRROR_IDS = {
	m1 = "mirror_maze_mirror_1",
	m2 = "mirror_maze_mirror_2",
	m3 = "mirror_maze_mirror_3",
}
local MIRROR_LIST = {
	{ key = "m1", gx = 16, gz = 0 },
	{ key = "m2", gx = 16, gz = 16 },
	{ key = "m3", gx = 34, gz = 16 },
}
local TARGET = { gx = 34, gz = 2 }
local INITIAL = { m1 = 0, m2 = 0, m3 = 1 }
local HIDDEN_ID = "prism_shard"

local BEAM_Y = 2.6
local GRID_UNIT = 1.5
local GRID0_X = -24 -- world x of grid x = 0
local GRID0_Z = -14 -- world z of grid z = 0
local MAX_SEGMENTS = 10

local REFLECT = {
	["/"] = { E = "N", N = "E", W = "S", S = "W" },
	["\\"] = { E = "S", S = "E", W = "N", N = "W" },
}

local V = {
	origin = Vector3.zero,
	panes = {}, -- [key] = mirror pane part
	beamParts = {},
	target = nil,
}

local function g2w(gx, gz)
	return Vector3.new(GRID0_X + gx * GRID_UNIT, BEAM_Y, GRID0_Z + gz * GRID_UNIT)
end

local function paneCF(mirror, state)
	local w = g2w(mirror.gx, mirror.gz)
	return CFrame.new(w.X, 2.9, w.Z) * CFrame.Angles(0, math.rad(-45 + state * 90), 0)
end

-- Trace the light beam. Returns segments { {gx1, gz1, gx2, gz2}, ... } and hitTarget.
local function simulate(states)
	local segments = {}
	local curX, curZ = 0, 0
	local dir = "E"
	local hitTarget = false
	local hitMirrors = {}

	for _ = 1, MAX_SEGMENTS do
		local best = nil
		local function consider(gx, gz, kind, key)
			local dx, dz = gx - curX, gz - curZ
			local dist = nil
			if dir == "E" then
				if dz == 0 and dx > 0 then dist = dx end
			elseif dir == "W" then
				if dz == 0 and dx < 0 then dist = -dx end
			elseif dir == "S" then
				if dx == 0 and dz > 0 then dist = dz end
			elseif dir == "N" then
				if dx == 0 and dz < 0 then dist = -dz end
			end
			if dist and dist > 0 and (best == nil or dist < best.dist) then
				best = { gx = gx, gz = gz, kind = kind, key = key, dist = dist }
			end
		end

		for _, mirror in ipairs(MIRROR_LIST) do
			if not hitMirrors[mirror.key] then
				consider(mirror.gx, mirror.gz, "mirror", mirror.key)
			end
		end
		consider(TARGET.gx, TARGET.gz, "target", "target")

		if best then
			table.insert(segments, { curX, curZ, best.gx, best.gz })
			if best.kind == "target" then
				hitTarget = true
				break
			end
			hitMirrors[best.key] = true
			local state = states[best.key] or 0
			local mirrorType = (state % 2 == 0) and "/" or "\\"
			dir = REFLECT[mirrorType][dir]
			curX, curZ = best.gx, best.gz
		else
			-- Beam leaves the room.
			local endX, endZ = curX, curZ
			if dir == "E" then
				endX = 44
			elseif dir == "W" then
				endX = -44
			elseif dir == "S" then
				endZ = 44
			else
				endZ = -44
			end
			table.insert(segments, { curX, curZ, endX, endZ })
			break
		end
	end

	return segments, hitTarget
end

local function matchesTarget(states)
	local count = 0
	if (states.m1 or 0) % 2 == 1 then
		count = count + 1
	end
	if (states.m2 or 0) % 2 == 1 then
		count = count + 1
	end
	if (states.m3 or 0) % 2 == 0 then
		count = count + 1
	end
	return count
end

local function drawBeam(states)
	local segments, hitTarget = simulate(states)
	local origin = V.origin or Vector3.zero
	for i, part in ipairs(V.beamParts) do
		local seg = segments[i]
		if seg then
			local a = origin + g2w(seg[1], seg[2])
			local b = origin + g2w(seg[3], seg[4])
			local delta = b - a
			local length = delta.Magnitude
			if length > 0.05 then
				part.Size = Vector3.new(0.3, 0.3, length)
				part.CFrame = CFrame.lookAt((a + b) * 0.5, b)
				part.Transparency = 0.08
			else
				part.Transparency = 1
			end
		else
			part.Transparency = 1
		end
	end

	local target = V.target
	if target then
		if hitTarget then
			target.crystal.Material = Enum.Material.Neon
			target.crystal.Color = Color3.fromRGB(196, 232, 255)
			target.light.Brightness = 2.4
			for _, bead in ipairs(target.beads) do
				bead.Material = Enum.Material.Neon
				bead.Color = Color3.fromRGB(255, 236, 170)
			end
		else
			target.crystal.Material = Enum.Material.SmoothPlastic
			target.crystal.Color = Color3.fromRGB(150, 170, 220)
			target.light.Brightness = 0
			for _, bead in ipairs(target.beads) do
				bead.Material = Enum.Material.SmoothPlastic
				bead.Color = Color3.fromRGB(150, 162, 196)
			end
		end
	end
	return hitTarget
end

local function resetRoom(ctx)
	for _, mirror in ipairs(MIRROR_LIST) do
		local pane = V.panes[mirror.key]
		if pane then
			pane.CFrame = (V.origin or Vector3.zero) + paneCF(mirror, INITIAL[mirror.key] or 0)
		end
		ctx.setDisabled(MIRROR_IDS[mirror.key], false)
	end
	drawBeam(INITIAL)
end

function Room.build(b)
	V.origin = b.origin
	RoomBuilder.shell(b, {
		width = 68,
		depth = 66,
		height = 12,
		wallColor = Color3.fromRGB(112, 126, 190),
		floorColor = Color3.fromRGB(150, 164, 210),
		trimColor = Color3.fromRGB(196, 214, 255),
		baseColor = Color3.fromRGB(176, 190, 236),
	})

	-- Glowing floor circle in the middle
	b.cyl({ Size = Vector3.new(28, 0.08, 28), Position = Vector3.new(0, 0.05, -2), Color = Color3.fromRGB(176, 190, 236), CanCollide = false })
	b.cyl({ Size = Vector3.new(20, 0.1, 20), Position = Vector3.new(0, 0.06, -2), Color = Color3.fromRGB(206, 220, 250), CanCollide = false })

	-- Crystal pillars around the edges (decor)
	local crystalColors = {
		Color3.fromRGB(176, 214, 255), Color3.fromRGB(214, 196, 255), Color3.fromRGB(190, 236, 240),
		Color3.fromRGB(255, 206, 226), Color3.fromRGB(206, 226, 255),
	}
	local pillarSpots = {
		Vector3.new(-31, 0, -29), Vector3.new(31, 0, -29), Vector3.new(-31, 0, 29), Vector3.new(31, 0, 29),
		Vector3.new(-31, 0, 0), Vector3.new(31, 0, 2), Vector3.new(0, 0, 29), Vector3.new(18, 0, 29),
		Vector3.new(-18, 0, -29),
	}
	for index, pos in ipairs(pillarSpots) do
		local h = 5 + (index % 3) * 2
		local color = crystalColors[(index % #crystalColors) + 1]
		b.cyl({ Size = Vector3.new(1.8, h, 1.8), Position = pos + Vector3.new(0, h / 2, 0), Color = color, Material = Enum.Material.Glass, Transparency = 0.25 })
		b.ball({ Diameter = 1.6, Position = pos + Vector3.new(0, h + 0.7, 0), Color = color, Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false })
	end
	-- Floating crystal shards
	for index, pos in ipairs({
		Vector3.new(-20, 8.5, 10), Vector3.new(14, 9.2, -6), Vector3.new(-6, 9.6, 18),
		Vector3.new(24, 8.8, 16), Vector3.new(-24, 8.2, -18),
	}) do
		local shard = b.ball({ Diameter = 1.4, Position = pos, Color = crystalColors[(index % #crystalColors) + 1], Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
		b.addBobber(shard, 0.4, 0.9, index)
	end

	-- Light emitter at grid (0, 0) = world (-24, 2.6, -14)
	local emitterPos = Vector3.new(GRID0_X - 2.0, 2.6, GRID0_Z)
	b.part({ Size = Vector3.new(3.0, 3.0, 3.0), Position = emitterPos, Color = Color3.fromRGB(255, 214, 130) })
	b.cyl({ Size = Vector3.new(2.4, 1.0, 2.4), Position = Vector3.new(emitterPos.X, 0.5, emitterPos.Z), Color = Color3.fromRGB(255, 240, 220) })
	local lens = b.ball({ Diameter = 1.4, Position = Vector3.new(GRID0_X - 0.3, 2.6, GRID0_Z), Color = Color3.fromRGB(255, 244, 200), Material = Enum.Material.Neon, CanCollide = false })
	b.light(lens, { Color = Color3.fromRGB(255, 236, 170), Brightness = 1.6, Range = 16 })
	local emitterSign = b.part({ Size = Vector3.new(6.2, 1.2, 0.3), Position = Vector3.new(emitterPos.X, 5.0, GRID0_Z), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(emitterSign, Enum.NormalId.Back, "LIGHT SOURCE", { CanvasSize = Vector2.new(620, 120), MaxTextSize = 74 })

	-- Three rotatable mirrors
	for index, mirror in ipairs(MIRROR_LIST) do
		local w = g2w(mirror.gx, mirror.gz)
		b.cyl({ Size = Vector3.new(2.6, 0.5, 2.6), Position = Vector3.new(w.X, 0.25, w.Z), Color = Color3.fromRGB(255, 240, 220) })
		b.cyl({ Size = Vector3.new(0.6, 1.2, 0.6), Position = Vector3.new(w.X, 0.9, w.Z), Color = Color3.fromRGB(255, 214, 130) })
		local pane = b.part({
			Name = MIRROR_IDS[mirror.key],
			Size = Vector3.new(0.35, 3.8, 5.4),
			CFrame = paneCF(mirror, INITIAL[mirror.key] or 0),
			Color = Color3.fromRGB(206, 228, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			Reflectance = 0.25,
		})
		b.ball({ Diameter = 0.7, Position = Vector3.new(w.X, 5.1, w.Z), Color = Color3.fromRGB(255, 224, 150), Material = Enum.Material.Neon, CanCollide = false })
		b.add(MIRROR_IDS[mirror.key], pane, { kind = "Mirror", prompt = "Turn Mirror " .. index, range = 11 })
		local _, tag = b.billboard(pane, "MIRROR " .. index, {
			Size = UDim2.fromOffset(180, 46),
			Offset = Vector3.new(0, 3.0, 0),
			MaxDistance = 42,
			BackgroundColor = Color3.fromRGB(255, 250, 240),
			BackgroundTransparency = 0.15,
			MaxTextSize = 38,
		})
		V.panes[mirror.key] = pane
	end

	-- Target crystal at grid (34, 2)
	local tw = g2w(TARGET.gx, TARGET.gz)
	b.cyl({ Size = Vector3.new(3.0, 1.0, 3.0), Position = Vector3.new(tw.X, 0.5, tw.Z), Color = Color3.fromRGB(255, 240, 220) })
	local crystal = b.ball({
		Name = "TargetCrystal",
		Diameter = 2.6,
		Position = Vector3.new(tw.X, 2.9, tw.Z),
		Color = Color3.fromRGB(150, 170, 220),
		CanCollide = false,
	})
	local light = b.light(crystal, { Color = Color3.fromRGB(190, 230, 255), Brightness = 0, Range = 18 })
	local beads = {}
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		local bead = b.ball({
			Diameter = 0.55,
			Position = Vector3.new(tw.X + math.cos(angle) * 2.2, 2.9, tw.Z + math.sin(angle) * 2.2),
			Color = Color3.fromRGB(150, 162, 196),
			CanCollide = false,
		})
		table.insert(beads, bead)
	end
	local targetSign = b.part({ Size = Vector3.new(5.6, 1.3, 0.3), Position = Vector3.new(tw.X, 5.6, tw.Z), Color = Color3.fromRGB(250, 246, 255), CanCollide = false })
	b.label(targetSign, Enum.NormalId.Back, "CRYSTAL EXIT", { CanvasSize = Vector2.new(560, 130), MaxTextSize = 74 })
	V.target = { crystal = crystal, light = light, beads = beads }

	-- Beam segments (reused every time a mirror turns)
	for i = 1, MAX_SEGMENTS do
		local part = b.part({
			Name = "Beam" .. i,
			Size = Vector3.new(0.3, 0.3, 1),
			Position = Vector3.new(0, BEAM_Y, 0),
			Color = Color3.fromRGB(255, 236, 160),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		table.insert(V.beamParts, part)
	end

	-- Rule board near the spawn
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-15, 2.1, 23.6), Color = Color3.fromRGB(196, 214, 255) })
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-5, 2.1, 23.6), Color = Color3.fromRGB(196, 214, 255) })
	local ruleBoard = b.part({ Size = Vector3.new(12.8, 2.8, 0.3), Position = Vector3.new(-10, 4.8, 23.6), Color = Color3.fromRGB(250, 248, 255), CanCollide = false })
	b.label(ruleBoard, Enum.NormalId.Back, "Turn the mirrors to bounce the light beam\ninto the crystal exit!", {
		CanvasSize = Vector2.new(1140, 260),
		TextColor = Color3.fromRGB(38, 42, 74),
		MaxTextSize = 64,
	})

	-- Hidden collectible: Prism Shard (behind a crystal cluster in the corner)
	b.cyl({ Size = Vector3.new(2.4, 6.0, 2.4), Position = Vector3.new(-30.6, 3.0, 28.6), Color = Color3.fromRGB(196, 214, 255), Material = Enum.Material.Glass, Transparency = 0.25 })
	b.cyl({ Size = Vector3.new(2.0, 4.4, 2.0), Position = Vector3.new(-27.6, 2.2, 29.6), Color = Color3.fromRGB(255, 206, 226), Material = Enum.Material.Glass, Transparency = 0.25 })
	local shard = b.ball({
		Name = "HiddenPrism",
		Diameter = 0.9,
		Position = Vector3.new(-29.4, 1.1, 27.0),
		Color = Color3.fromRGB(214, 176, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(shard, { Color = Color3.fromRGB(214, 176, 255), Brightness = 0.9, Range = 9 })
	b.add(HIDDEN_ID, shard, { kind = "Hidden", prompt = "Collect Prism Shard", range = 9 })
	b.addBobber(shard, 0.15, 1.8, 1.1)

	RoomBuilder.addExit(b, 14, 0, 29)
	RoomBuilder.addHint(b, -14, 0, 27.5)
	b.setSpawn(0, 26)
	drawBeam(INITIAL)
end

function Room.start(ctx)
	ctx.session.data.spatial = SpatialSystem.new(INITIAL, function(states)
		return (states.m1 % 2 == 1) and (states.m2 % 2 == 1) and (states.m3 % 2 == 0)
	end)
	resetRoom(ctx)
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
	ctx.setProgress(matchesTarget(INITIAL))
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	if not data.spatial then
		return
	end
	for _, mirror in ipairs(MIRROR_LIST) do
		if MIRROR_IDS[mirror.key] == entry.id then
			local state = data.spatial:rotate(mirror.key, 4)
			V.panes[mirror.key].CFrame = (V.origin or Vector3.zero) + paneCF(mirror, state)
			ctx.sound("interact")
			local hit = drawBeam(data.spatial.states)
			ctx.setProgress(matchesTarget(data.spatial.states))
			if hit then
				ctx.sound("puzzle_success")
				ctx.complete()
			end
			return
		end
	end
end

function Room.onLeave(ctx)
	for _, mirror in ipairs(MIRROR_LIST) do
		local pane = V.panes[mirror.key]
		if pane then
			pane.CFrame = (V.origin or Vector3.zero) + paneCF(mirror, INITIAL[mirror.key] or 0)
		end
	end
	drawBeam(INITIAL)
end

return Room
