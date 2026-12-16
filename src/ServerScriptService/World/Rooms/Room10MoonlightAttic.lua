--[[
	ROOM 10 — MOONLIGHT ATTIC  (Chapter One finale)
	Theme : magical attic lit by moonlight
	Task  : find three hidden moon shards, then repeat the moon dial pattern
	        (2 rounds: sequences of length 3 and 4)
	Uses  : SequenceSystem (moon dial)

	Finishing this room lights up the mysterious locked door in the attic,
	the first hint of the next chapter.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SequenceSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SequenceSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local SHARD_IDS = { "moonlight_attic_shard_1", "moonlight_attic_shard_2", "moonlight_attic_shard_3" }
local DIAL_IDS = { "moonlight_attic_dial_1", "moonlight_attic_dial_2", "moonlight_attic_dial_3", "moonlight_attic_dial_4" }
local MYSTERY_ID = "moonlight_attic_mystery_door"
local HIDDEN_ID = "attic_star"
local ROUND_LENGTHS = { 3, 4 }

local DIAL_INFO = {
	{ glow = Color3.fromRGB(255, 222, 130), idle = Color3.fromRGB(180, 170, 146), symbol = "★" },
	{ glow = Color3.fromRGB(255, 156, 196), idle = Color3.fromRGB(178, 156, 168), symbol = "♥" },
	{ glow = Color3.fromRGB(140, 230, 244), idle = Color3.fromRGB(156, 172, 190), symbol = "✦" },
	{ glow = Color3.fromRGB(160, 236, 192), idle = Color3.fromRGB(160, 182, 168), symbol = "●" },
}

local V = {
	pads = {}, -- [i] = { part, light }
	shards = {},
	mystery = nil, -- { slab, glow, light, label, particles }
	active = nil, -- { ctx } (kept for symmetry with the other timing rooms)
}

local function setPadIdle(index)
	local info = DIAL_INFO[index]
	local pad = V.pads[index]
	if not pad then
		return
	end
	pad.part.Color = info.idle
	pad.part.Material = Enum.Material.SmoothPlastic
	pad.light.Brightness = 0
end

local function setPadGlow(index)
	local info = DIAL_INFO[index]
	local pad = V.pads[index]
	if not pad then
		return
	end
	pad.part.Color = info.glow
	pad.part.Material = Enum.Material.Neon
	pad.light.Brightness = 2.2
end

local function flashPad(ctx, index, duration, token)
	setPadGlow(index)
	if ctx and ctx.player and ctx.player.Parent then
		ctx.sound("collect")
	end
	task.wait(duration)
	local data = ctx and ctx.session and ctx.session.data
	if data and (data.cancelled or data.showToken ~= token or ctx.session.finished) then
		return
	end
	setPadIdle(index)
end

local function setMysteryAwake(awake)
	local mystery = V.mystery
	if not mystery then
		return
	end
	if awake then
		mystery.slab.Color = Color3.fromRGB(96, 106, 190)
		mystery.slab.Material = Enum.Material.Neon
		mystery.glow.Color = Color3.fromRGB(214, 200, 255)
		mystery.glow.Material = Enum.Material.Neon
		mystery.light.Brightness = 2.4
		mystery.label.Text = "???  ·  NEXT CHAPTER"
		mystery.label.TextColor3 = Color3.fromRGB(255, 232, 160)
		if mystery.particles then
			mystery.particles.Enabled = true
		end
	else
		mystery.slab.Color = Color3.fromRGB(64, 72, 130)
		mystery.slab.Material = Enum.Material.SmoothPlastic
		mystery.glow.Color = Color3.fromRGB(120, 126, 180)
		mystery.glow.Material = Enum.Material.SmoothPlastic
		mystery.light.Brightness = 0
		mystery.label.Text = "LOCKED DOOR"
		mystery.label.TextColor3 = Color3.fromRGB(196, 196, 230)
		if mystery.particles then
			mystery.particles.Enabled = false
		end
	end
end

local function resetVisuals(ctx)
	for _, id in ipairs(SHARD_IDS) do
		local entry = ctx.entry(id)
		if entry then
			entry.part.Transparency = 0
			ctx.setDisabled(id, false)
		end
	end
	for i = 1, 4 do
		setPadIdle(i)
		ctx.setDisabled(DIAL_IDS[i], false)
	end
	setMysteryAwake(false)
	ctx.setDisabled(MYSTERY_ID, false)
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

local function startDialRound(ctx, roundIndex)
	local data = ctx.session.data
	data.round = roundIndex
	data.showing = true
	local rng = data.rng
	local values = {}
	local previous = nil
	for i = 1, ROUND_LENGTHS[roundIndex] do
		local pick = rng:NextInteger(1, 4)
		if pick == previous then
			pick = (pick % 4) + 1
		end
		previous = pick
		values[i] = pick
	end
	local ids = {}
	for i, value in ipairs(values) do
		ids[i] = DIAL_IDS[value]
	end
	data.sequence = SequenceSystem.new(ids)
	data.showToken = (data.showToken or 0) + 1
	local token = data.showToken

	task.spawn(function()
		task.wait(0.8)
		for _, value in ipairs(values) do
			if data.cancelled or data.showToken ~= token or ctx.session.finished then
				return
			end
			flashPad(ctx, value, 0.6, token)
			task.wait(0.36)
		end
		if data.showToken == token and not data.cancelled then
			data.showing = false
			data.sequence:reset()
			if ctx.player and ctx.player.Parent then
				ctx.toast("Now touch the moon pads in the same order!", "hint")
			end
		end
	end)
end

local function startDial(ctx)
	local data = ctx.session.data
	data.stage = "dial"
	data.showing = true
	ctx.setObjectiveText("Repeat the moon dial pattern")
	ctx.setProgress(0, #ROUND_LENGTHS)
	ctx.sound("memory_reveal")
	ctx.toast("All moon shards found! The moon dial wakes up...", "hint")
	startDialRound(ctx, 1)
end

function Room.build(b)
	-- Keep the x/z sizes inside the RoomBuilder constants below (W = 64, D = 60).
	RoomBuilder.shell(b, {
		width = 64,
		depth = 60,
		height = 16,
		wallColor = Color3.fromRGB(92, 98, 152),
		floorColor = Color3.fromRGB(150, 128, 148),
		trimColor = Color3.fromRGB(150, 156, 220),
		baseColor = Color3.fromRGB(130, 134, 196),
	})

	-- Rafters
	for _, z in ipairs({ -18, 0, 18 }) do
		b.part({ Size = Vector3.new(63, 0.6, 0.8), Position = Vector3.new(0, 15.2, z), Color = Color3.fromRGB(112, 102, 142) })
	end
	-- Old sheets and trunks
	for _, pos in ipairs({
		Vector3.new(-27, 2.2, -10), Vector3.new(27, 1.4, 10), Vector3.new(-22, 1.2, 22),
	}) do
		b.ball({ Diameter = 6, Position = pos, Color = Color3.fromRGB(232, 228, 244), Transparency = 0.25, CanCollide = false })
	end
	b.part({ Size = Vector3.new(7, 2.6, 4.5), Position = Vector3.new(-24, 1.3, -24.5), Color = Color3.fromRGB(180, 146, 166) })
	b.part({ Size = Vector3.new(7.4, 0.6, 4.9), Position = Vector3.new(-24, 2.8, -24.5), Color = Color3.fromRGB(206, 172, 190) })
	b.part({ Size = Vector3.new(6, 2.2, 4), Position = Vector3.new(26, 1.1, 24), Color = Color3.fromRGB(160, 140, 180) })
	b.part({ Size = Vector3.new(3, 3, 3), Position = Vector3.new(12, 1.5, 25), Color = Color3.fromRGB(160, 134, 158) })

	-- Round moon window on the north wall
	b.cyl({ Size = Vector3.new(13, 0.4, 13), Position = Vector3.new(-4, 10, -29.3), Rotation = Vector3.new(90, 0, 0), Color = Color3.fromRGB(255, 250, 224), Material = Enum.Material.Neon })
	b.light(b.ball({ Diameter = 2, Position = Vector3.new(-4, 10, -28.6), Color = Color3.fromRGB(255, 250, 224), Material = Enum.Material.Neon, Transparency = 1, CanCollide = false }), { Color = Color3.fromRGB(210, 220, 255), Brightness = 1.4, Range = 40 })
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		b.ball({
			Diameter = 1.1,
			Position = Vector3.new(-4 + math.cos(angle) * 6.9, 10 + math.sin(angle) * 6.9, -29.0),
			Color = Color3.fromRGB(150, 156, 220),
			CanCollide = false,
		})
	end
	-- Moonlight shaft
	b.part({ Size = Vector3.new(9, 0.2, 26), Position = Vector3.new(-4, 6.4, -15), Rotation = Vector3.new(32, 0, 0), Color = Color3.fromRGB(226, 232, 255), Transparency = 0.86, CanCollide = false, CastShadow = false })
	-- Dusty moonbeams motes
	local beamMotes = b.part({ Size = Vector3.new(2, 2, 2), Position = Vector3.new(-4, 5, -16), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	b.particles(beamMotes, { Rate = 2, Size = NumberSequence.new(0.14), Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.05, 0.2), Colors = { Color3.fromRGB(255, 250, 230) }, SpreadAngle = Vector2.new(60, 60), LightEmission = 0.2 })

	-- Hanging lamp with warm light
	b.cyl({ Size = Vector3.new(0.2, 3, 0.2), Position = Vector3.new(14, 14, 4), Color = Color3.fromRGB(120, 110, 140) })
	local warm = b.ball({ Diameter = 1.6, Position = Vector3.new(14, 12.2, 4), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon })
	b.light(warm, { Color = Color3.fromRGB(255, 226, 170), Brightness = 1.3, Range = 26 })

	-- Moon dial: four glowing pads around a small dais
	local dialPositions = {
		Vector3.new(4.95, 0, 4.95),
		Vector3.new(-4.95, 0, 4.95),
		Vector3.new(-4.95, 0, -4.95),
		Vector3.new(4.95, 0, -4.95),
	}
	b.cyl({ Size = Vector3.new(4.4, 0.4, 4.4), Position = Vector3.new(0, 0.2, 0), Color = Color3.fromRGB(198, 192, 232) })
	local moonOrb = b.ball({ Diameter = 1.5, Position = Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(236, 232, 200), Material = Enum.Material.Neon, CanCollide = false })
	b.light(moonOrb, { Color = Color3.fromRGB(236, 232, 200), Brightness = 1.2, Range = 14 })
	for i, pos in ipairs(dialPositions) do
		local info = DIAL_INFO[i]
		local pad = b.cyl({
			Name = DIAL_IDS[i],
			Size = Vector3.new(3.6, 0.3, 3.6),
			Position = Vector3.new(pos.X, 0.15, pos.Z),
			Color = info.idle,
		})
		-- PartKit cylinders stand upright, so their top circular face is NormalId.Right.
		b.label(pad, Enum.NormalId.Right, info.symbol, {
			CanvasSize = Vector2.new(300, 300),
			TextColor = Color3.fromRGB(255, 250, 240),
			MaxTextSize = 180,
		})
		local light = b.light(pad, { Color = info.glow, Brightness = 0, Range = 14 })
		b.add(DIAL_IDS[i], pad, { kind = "Dial", prompt = "Touch the Moon Pad", range = 10 })
		V.pads[i] = { part = pad, light = light }
	end

	-- Hidden moon shards
	local function makeShard(id, position, prompt)
		local shard = b.ball({
			Name = id,
			Diameter = 0.85,
			Position = position,
			Color = Color3.fromRGB(255, 240, 190),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		b.light(shard, { Color = Color3.fromRGB(255, 240, 190), Brightness = 0.7, Range = 9 })
		b.particles(shard, { Rate = 2, Size = NumberSequence.new(0.14), Colors = { Color3.fromRGB(255, 240, 190) } })
		b.add(id, shard, { kind = "Shard", prompt = prompt, range = 9 })
		b.addBobber(shard, 0.15, 1.6, position.X)
		V.shards[id] = shard
	end
	-- 1) Behind the old trunk in the north-west corner
	makeShard(SHARD_IDS[1], Vector3.new(-24, 0.9, -27.8), "Take Moon Shard")
	-- 2) Under the sheet-covered work table
	b.part({ Size = Vector3.new(6.4, 0.3, 4.4), Position = Vector3.new(23, 2.6, 20), Color = Color3.fromRGB(190, 168, 190) })
	b.part({ Size = Vector3.new(6.4, 2.3, 0.15), Position = Vector3.new(23, 1.4, 17.9), Color = Color3.fromRGB(226, 220, 242), Transparency = 0.15, CanCollide = false })
	b.part({ Size = Vector3.new(0.15, 2.3, 4.4), Position = Vector3.new(19.9, 1.4, 20), Color = Color3.fromRGB(226, 220, 242), Transparency = 0.15, CanCollide = false })
	b.part({ Size = Vector3.new(0.15, 2.3, 4.4), Position = Vector3.new(26.1, 1.4, 20), Color = Color3.fromRGB(226, 220, 242), Transparency = 0.15, CanCollide = false })
	makeShard(SHARD_IDS[2], Vector3.new(23, 0.9, 20), "Take Moon Shard")
	-- 3) High on a rafter shelf, reachable by jumping on the crates
	b.part({ Size = Vector3.new(4.2, 1.5, 4), Position = Vector3.new(-9.5, 0.75, 4), Color = Color3.fromRGB(170, 146, 166) })
	b.part({ Size = Vector3.new(3.4, 3, 4), Position = Vector3.new(-13.4, 1.5, 4), Color = Color3.fromRGB(186, 160, 180) })
	b.part({ Size = Vector3.new(6, 0.5, 4), Position = Vector3.new(-18.5, 5.8, 4), Color = Color3.fromRGB(140, 128, 176) })
	makeShard(SHARD_IDS[3], Vector3.new(-18.5, 6.7, 4), "Take Moon Shard")

	-- The mysterious locked door (waiting for the next chapter)
	b.part({ Size = Vector3.new(1.0, 10.4, 1.2), Position = Vector3.new(19.6, 5.2, -29.1), Color = Color3.fromRGB(255, 214, 130) })
	b.part({ Size = Vector3.new(1.0, 10.4, 1.2), Position = Vector3.new(26.4, 5.2, -29.1), Color = Color3.fromRGB(255, 214, 130) })
	b.part({ Size = Vector3.new(7.8, 1.1, 1.2), Position = Vector3.new(23, 10.8, -29.1), Color = Color3.fromRGB(255, 214, 130) })
	local slab = b.part({
		Name = MYSTERY_ID,
		Size = Vector3.new(5.8, 9.6, 0.5),
		Position = Vector3.new(23, 4.9, -29.0),
		Color = Color3.fromRGB(64, 72, 130),
	})
	local glow = b.ball({ Diameter = 1.8, Position = Vector3.new(23, 6.0, -28.55), Color = Color3.fromRGB(120, 126, 180), CanCollide = false })
	local light = b.light(glow, { Color = Color3.fromRGB(200, 196, 255), Brightness = 0, Range = 22 })
	local keyhole = b.ball({ Diameter = 0.7, Position = Vector3.new(23, 4.2, -28.6), Color = Color3.fromRGB(255, 214, 130), Material = Enum.Material.Neon, CanCollide = false })
	local plaque = b.part({ Size = Vector3.new(6.6, 1.5, 0.3), Position = Vector3.new(23, 9.7, -28.7), Color = Color3.fromRGB(64, 72, 130), CanCollide = false })
	local _, plaqueLabel = b.label(plaque, Enum.NormalId.Back, "LOCKED DOOR", {
		CanvasSize = Vector2.new(660, 150),
		TextColor = Color3.fromRGB(196, 196, 230),
		MaxTextSize = 74,
	})
	local particles = b.particles(glow, { Rate = 7, Size = NumberSequence.new(0.2), Colors = { Color3.fromRGB(214, 200, 255), Color3.fromRGB(255, 232, 160) } })
	particles.Enabled = false
	b.add(MYSTERY_ID, slab, { kind = "MysteryDoor", prompt = "Inspect the Locked Door", range = 10 })
	V.mystery = { slab = slab, glow = glow, light = light, label = plaqueLabel, particles = particles, keyhole = keyhole }

	-- Hidden collectible: the Hidden Star, high in the north-east corner
	b.part({ Size = Vector3.new(4.4, 0.4, 3.4), Position = Vector3.new(29, 8.2, -27.6), Color = Color3.fromRGB(140, 128, 176) })
	local atticStar = b.ball({
		Name = "HiddenAtticStar",
		Diameter = 1.05,
		Position = Vector3.new(29, 9.3, -27.4),
		Color = Color3.fromRGB(255, 232, 160),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(atticStar, { Color = Color3.fromRGB(255, 232, 160), Brightness = 1.0, Range = 10 })
	b.particles(atticStar, { Rate = 4, Size = NumberSequence.new(0.18), Colors = { Color3.fromRGB(255, 232, 160) } })
	b.add(HIDDEN_ID, atticStar, { kind = "Hidden", prompt = "Collect the Hidden Star", range = 9 })
	b.addBobber(atticStar, 0.2, 1.8, 0.3)
	V.shards[HIDDEN_ID] = atticStar

	-- Small rule sign near the spawn
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-15, 2.1, 23.6), Color = Color3.fromRGB(150, 156, 220) })
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-5, 2.1, 23.6), Color = Color3.fromRGB(150, 156, 220) })
	local ruleBoard = b.part({ Size = Vector3.new(12.4, 2.8, 0.3), Position = Vector3.new(-10, 4.8, 23.6), Color = Color3.fromRGB(240, 238, 255), CanCollide = false })
	b.label(ruleBoard, Enum.NormalId.Back, "Find the 3 moon shards hidden in the attic,\nthen repeat the pattern of the moon dial.", {
		CanvasSize = Vector2.new(1100, 260),
		TextColor = Color3.fromRGB(38, 42, 74),
		MaxTextSize = 62,
	})

	RoomBuilder.addExit(b, 14, 0, 27)
	RoomBuilder.addHint(b, -14, 0, 26)
	b.setSpawn(0, 25)
end

function Room.start(ctx)
	local data = ctx.session.data
	data.stage = "shards"
	data.shards = {}
	data.cancelled = false
	data.showing = true
	data.round = 0
	data.showToken = 0
	data.rng = Random.new(os.time() + 77 + math.floor(os.clock() * 1000) % 100000)
	resetVisuals(ctx)
	ctx.setProgress(0, 3)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	local id = entry.id

	-- Moon shards
	for _, shardId in ipairs(SHARD_IDS) do
		if shardId == id then
			data.shards = data.shards or {}
			if data.shards[id] then
				return
			end
			data.shards[id] = true
			ctx.setDisabled(id, true)
			entry.part.Transparency = 1
			ctx.sound("collect")
			local count = 0
			for _ in pairs(data.shards) do
				count = count + 1
			end
			ctx.setProgress(count, 3)
			ctx.toast(string.format("Moon shard %d of 3 found.", count))
			if count >= #SHARD_IDS then
				startDial(ctx)
			end
			return
		end
	end

	-- Moon dial pads
	if DIAL_IDS[1] == id or DIAL_IDS[2] == id or DIAL_IDS[3] == id or DIAL_IDS[4] == id then
		if data.stage ~= "dial" then
			ctx.toast("The moon dial is asleep. Find the 3 moon shards first.", "hint")
			ctx.sound("ui_close")
			return
		end
		if data.showing then
			ctx.toast("Watch the moon dial first!", "hint")
			ctx.sound("ui_close")
			return
		end
		local index = nil
		for i, dialId in ipairs(DIAL_IDS) do
			if dialId == id then
				index = i
				break
			end
		end
		if not index or not data.sequence then
			return
		end
		setPadGlow(index)
		task.delay(0.2, function()
			if not ctx.session.finished and not data.cancelled then
				setPadIdle(index)
			end
		end)

		local result = data.sequence:push(id)
		if result == "wrong" then
			ctx.mistake()
			ctx.sound("puzzle_fail")
			ctx.toast("The moon dial dims... watch the pattern again.", "hint")
			startDialRound(ctx, data.round)
			return
		end
		if result == "progress" then
			ctx.sound("collect")
			return
		end

		-- Round complete
		ctx.sound("puzzle_success")
		if data.round >= #ROUND_LENGTHS then
			setMysteryAwake(true)
			ctx.sound("memory_reveal")
			ctx.complete({
				finaleText = "A hidden door glows at the back of the attic. It is locked... for now. Chapter One is complete!",
			})
			return
		end
		ctx.setProgress(data.round, #ROUND_LENGTHS)
		data.showing = true
		ctx.toast("The dial glows! One more pattern...")
		task.wait(0.8)
		if not data.cancelled and not ctx.session.finished then
			startDialRound(ctx, data.round + 1)
		end
		return
	end

	-- The mysterious door
	if id == MYSTERY_ID then
		if ctx.session.finished then
			ctx.feedback("dialogue", {
				name = "Mysterious Door",
				lines = {
					"The door is glowing softly now. A moon-shaped keyhole waits.",
					"Something on the other side is humming a quiet tune.",
					"It will open in a later chapter.",
				},
				color = Color3.fromRGB(200, 196, 255),
			})
		else
			ctx.sound("door_locked")
			ctx.toast("It is locked tight. Something in this attic might wake it.", "hint")
		end
		return
	end
end

function Room.onLeave(ctx)
	local data = ctx.session.data
	data.cancelled = true
	data.showing = true
	data.showToken = (data.showToken or 0) + 1
	resetVisuals(ctx)
end

return Room
