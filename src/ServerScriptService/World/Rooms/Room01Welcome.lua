--[[
	ROOM 1 — WELCOME ROOM
	Theme : cozy star-filled room
	Task  : find and collect three glowing stars
	This is the tutorial room: signs teach movement and interaction.
]]

local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local STAR_IDS = { "welcome_room_star_1", "welcome_room_star_2", "welcome_room_star_3" }
local HIDDEN_ID = "comet"
local STAR_COLOR = Color3.fromRGB(255, 224, 130)

local function resetVisuals(ctx)
	for _, id in ipairs(STAR_IDS) do
		local entry = ctx.entry(id)
		if entry then
			entry.part.Transparency = 0
			ctx.setDisabled(id, false)
		end
	end
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

function Room.build(b)
	RoomBuilder.shell(b, {
		width = 72,
		depth = 60,
		height = 12,
		wallColor = Color3.fromRGB(206, 226, 255),
		floorColor = Color3.fromRGB(255, 244, 228),
		trimColor = Color3.fromRGB(255, 204, 220),
		baseColor = Color3.fromRGB(214, 232, 255),
	})

	-- Big welcome sign on the north wall
	local title = b.part({
		Size = Vector3.new(24, 3.6, 0.4),
		Position = Vector3.new(0, 8.8, -28.9),
		Color = Color3.fromRGB(255, 250, 240),
		CanCollide = false,
	})
	b.label(title, Enum.NormalId.Back, "WELCOME ROOM\nCollect the 3 glowing stars", {
		CanvasSize = Vector2.new(960, 280),
		MaxTextSize = 92,
	})

	-- Controls sign near the spawn
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-15, 2.1, 21.6), Color = Color3.fromRGB(255, 203, 112) })
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-5, 2.1, 21.6), Color = Color3.fromRGB(255, 203, 112) })
	local controls = b.part({
		Size = Vector3.new(12.4, 2.6, 0.3),
		Position = Vector3.new(-10, 4.6, 21.6),
		Color = Color3.fromRGB(255, 250, 240),
		CanCollide = false,
	})
	b.label(controls, Enum.NormalId.Back, "MOVE: W A S D   LOOK: MOUSE\nJUMP: SPACE   INTERACT: E", {
		CanvasSize = Vector2.new(1100, 230),
		MaxTextSize = 64,
	})

	-- Cozy rug in the center
	b.cyl({ Size = Vector3.new(24, 0.12, 24), Position = Vector3.new(0, 0.06, 4), Color = Color3.fromRGB(255, 214, 230), CanCollide = false })
	b.cyl({ Size = Vector3.new(15, 0.16, 15), Position = Vector3.new(0, 0.08, 4), Color = Color3.fromRGB(255, 246, 228), CanCollide = false })

	-- Big cushions
	b.ball({ Diameter = 7, Position = Vector3.new(24, 2.4, 19), Color = Color3.fromRGB(255, 190, 206), Material = Enum.Material.SmoothPlastic, CanCollide = false, Transparency = 0.05 })
	b.ball({ Diameter = 5.4, Position = Vector3.new(-24, 2.0, 8), Color = Color3.fromRGB(186, 236, 214), CanCollide = false })
	b.ball({ Diameter = 4.6, Position = Vector3.new(26, 1.8, -18), Color = Color3.fromRGB(211, 196, 255), CanCollide = false })

	-- Toadstool for the second star
	b.cyl({ Size = Vector3.new(3.4, 2.4, 3.4), Position = Vector3.new(-22, 1.2, -14), Color = Color3.fromRGB(255, 250, 240) })
	b.cyl({ Size = Vector3.new(5.2, 0.7, 5.2), Position = Vector3.new(-22, 2.7, -14), Color = Color3.fromRGB(255, 190, 205) })

	-- Cabinet in the corner (holds the hidden comet high up)
	b.part({ Size = Vector3.new(4.6, 8, 4.6), Position = Vector3.new(-31, 4, -26), Color = Color3.fromRGB(255, 246, 232) })
	b.part({ Size = Vector3.new(5.2, 0.6, 5.2), Position = Vector3.new(-31, 8.3, -26), Color = Color3.fromRGB(255, 204, 220) })

	-- Hanging decorations: garland lights and soft clouds
	for i = -3, 3 do
		local x = i * 9
		b.ball({ Diameter = 1.0, Position = Vector3.new(x, 10.8, -20), Color = Color3.fromRGB(255, 224, 150), Material = Enum.Material.Neon, CanCollide = false })
	end
	b.ball({ Diameter = 5, Position = Vector3.new(-16, 10.4, -22), Color = Color3.fromRGB(255, 252, 255), Transparency = 0.3, CanCollide = false })
	b.ball({ Diameter = 4, Position = Vector3.new(18, 10.6, -6), Color = Color3.fromRGB(255, 252, 255), Transparency = 0.3, CanCollide = false })
	b.ball({ Diameter = 3.4, Position = Vector3.new(4, 10.8, 16), Color = Color3.fromRGB(255, 252, 255), Transparency = 0.3, CanCollide = false })

	-- The three glowing stars
	local function makeStar(id, position, prompt)
		local star = b.ball({
			Name = id,
			Diameter = 1.5,
			Position = position,
			Color = STAR_COLOR,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		b.light(star, { Color = STAR_COLOR, Brightness = 1.4, Range = 14 })
		b.particles(star, { Rate = 5, Size = NumberSequence.new(0.22), Colors = { STAR_COLOR, Color3.fromRGB(255, 250, 220) } })
		b.add(id, star, { kind = "Collect", prompt = prompt, range = 9 })
		b.addBobber(star, 0.3, 1.6, position.X * 0.1)
		return star
	end
	makeStar(STAR_IDS[1], Vector3.new(0, 4.4, 4), "Pick up Star")
	makeStar(STAR_IDS[2], Vector3.new(-22, 4.2, -14), "Pick up Star")
	makeStar(STAR_IDS[3], Vector3.new(24, 3.2, 13.6), "Pick up Star") -- hidden behind the big cushion

	-- Hidden collectible: Tiny Comet (high on the corner cabinet)
	local comet = b.ball({
		Name = "HiddenComet",
		Diameter = 0.95,
		Position = Vector3.new(-31, 9.4, -26),
		Color = Color3.fromRGB(150, 226, 246),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(comet, { Color = Color3.fromRGB(160, 230, 250), Brightness = 1.0, Range = 10 })
	b.particles(comet, { Rate = 6, Size = NumberSequence.new(0.16), Colors = { Color3.fromRGB(160, 230, 250), STAR_COLOR } })
	b.add(HIDDEN_ID, comet, { kind = "Hidden", prompt = "Collect Tiny Comet", range = 9 })
	b.addBobber(comet, 0.2, 2.2, 1.3)

	RoomBuilder.addExit(b, 14, 0, 27)
	RoomBuilder.addHint(b, -14, 0, 25)
	b.setSpawn(0, 24)
end

function Room.start(ctx)
	ctx.session.data.collected = {}
	resetVisuals(ctx)
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	local id = entry.id
	local data = ctx.session.data
	data.collected = data.collected or {}
	if data.collected[id] or ctx.session.finished then
		return
	end
	local known = false
	for _, starId in ipairs(STAR_IDS) do
		if starId == id then
			known = true
			break
		end
	end
	if not known then
		return
	end

	data.collected[id] = true
	ctx.setDisabled(id, true)
	entry.part.Transparency = 1
	ctx.sound("collect")

	local count = 0
	for _ in pairs(data.collected) do
		count = count + 1
	end
	ctx.setProgress(count)
	if count >= #STAR_IDS then
		ctx.sound("puzzle_success")
		ctx.complete()
	end
end

function Room.onLeave(ctx)
	resetVisuals(ctx)
end

return Room
