--[[
	ROOM 5 — BUBBLE BAY
	Theme : pastel underwater world with bubbles, coral and soft light
	Task  : start three bubble pumps and catch each bubble in its ring
	Uses  : TimingSystem (7 second bubble cycle; the ring glows while the
	        bubble passes through it)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local TimingSystem = require(Modules:WaitForChild("Systems"):WaitForChild("TimingSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local GEN_IDS = { "bubble_bay_gen_1", "bubble_bay_gen_2", "bubble_bay_gen_3" }
local RING_IDS = { "bubble_bay_ring_1", "bubble_bay_ring_2", "bubble_bay_ring_3" }
local HIDDEN_ID = "pearl"

-- Bubble rises from y = 2.8 to y = 11.8 while the ring sits at y = 8.
-- Cycle progress 0.3667 .. 0.7889 keeps the bubble inside the ring.
local CYCLE = { period = 7, windowStart = 2.55, windowEnd = 5.55 }
local BUBBLE_BASE_Y = 2.8
local BUBBLE_RISE = 9.0
local RING_Y = 8.0

local COLORS = {
	ringIdle = Color3.fromRGB(196, 190, 170),
	ringOpen = Color3.fromRGB(255, 226, 136),
	ringCaught = Color3.fromRGB(140, 236, 214),
	genOff = Color3.fromRGB(160, 168, 190),
	genOn = Color3.fromRGB(140, 230, 250),
}

local V = {
	origin = Vector3.zero,
	gens = {},
	rings = {},
	active = nil, -- { ctx, gens = {}, caught = {}, timings = {}, openState = {} }
}

local function setRingVisual(index, stateName)
	local ring = V.rings[index]
	if not ring then
		return
	end
	local color = COLORS.ringIdle
	local material = Enum.Material.SmoothPlastic
	if stateName == "open" then
		color = COLORS.ringOpen
		material = Enum.Material.Neon
	elseif stateName == "caught" then
		color = COLORS.ringCaught
		material = Enum.Material.Neon
	end
	for _, ball in ipairs(ring.balls) do
		ball.Color = color
		ball.Material = material
	end
end

local function resetVisuals(ctx)
	for i = 1, 3 do
		local gen = V.gens[i]
		gen.orb.Color = COLORS.genOff
		gen.orb.Material = Enum.Material.SmoothPlastic
		gen.light.Brightness = 0
		ctx.setDisabled(GEN_IDS[i], false)
		ctx.setDisabled(RING_IDS[i], false)
		setRingVisual(i, "idle")
		local ring = V.rings[i]
		ring.bubble.Transparency = 1
		ring.bubble.Position = V.origin + Vector3.new(ring.bubbleBase.X, BUBBLE_BASE_Y, ring.bubbleBase.Z)
	end
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

function Room.build(b)
	V.origin = b.origin
	RoomBuilder.shell(b, {
		width = 72,
		depth = 62,
		height = 12,
		open = { north = true, south = true, east = true, west = true },
		noPosts = true,
		noBase = true,
		floorColor = Color3.fromRGB(246, 236, 210),
	})

	-- Soft pastel water around the sand island
	b.cyl({ Size = Vector3.new(130, 2.4, 120), Position = Vector3.new(0, -2.4, 0), Color = Color3.fromRGB(150, 220, 242), Material = Enum.Material.SmoothPlastic, Transparency = 0.2, CanCollide = false })
	-- Rounded reef rim (pastel rocks)
	for _, pos in ipairs({
		Vector3.new(-36, 1.2, -14), Vector3.new(-36, 1.0, 4), Vector3.new(-36, 1.3, 22),
		Vector3.new(36, 1.2, -10), Vector3.new(36, 1.0, 10), Vector3.new(36, 1.3, 24),
		Vector3.new(-16, 1.1, -31), Vector3.new(18, 1.2, -31),
		Vector3.new(-18, 1.0, 31), Vector3.new(20, 1.1, 31),
	}) do
		b.ball({ Diameter = 4.6, Position = pos, Color = Color3.fromRGB(196, 204, 240), CanCollide = false })
	end

	-- Hanging "light rays" (soft translucent bars) and a few fish-like pastel shapes
	for _, pos in ipairs({
		Vector3.new(-22, 11, -8), Vector3.new(0, 11.4, -16), Vector3.new(22, 11, 0),
	}) do
		b.part({ Size = Vector3.new(7, 0.3, 7), Position = pos, Color = Color3.fromRGB(255, 252, 230), Transparency = 0.65, CanCollide = false, CastShadow = false })
	end

	-- Pump + ring stations
	local stationPositions = {
		Vector3.new(-20, 0, -12),
		Vector3.new(0, 0, -18),
		Vector3.new(20, 0, -12),
	}
	for i, pos in ipairs(stationPositions) do
		-- Pump base + pipe
		b.cyl({ Size = Vector3.new(3.6, 1.6, 3.6), Position = Vector3.new(pos.X, 0.8, pos.Z), Color = Color3.fromRGB(255, 246, 232) })
		b.cyl({ Size = Vector3.new(1.2, 2.2, 1.2), Position = Vector3.new(pos.X, 2.6, pos.Z), Color = Color3.fromRGB(206, 218, 240) })
		local orb = b.ball({
			Name = GEN_IDS[i],
			Diameter = 1.7,
			Position = Vector3.new(pos.X, 4.0, pos.Z),
			Color = COLORS.genOff,
			CanCollide = false,
		})
		local light = b.light(orb, { Color = COLORS.genOn, Brightness = 0, Range = 14 })
		b.add(GEN_IDS[i], orb, { kind = "Generator", prompt = "Start Bubble Pump", range = 10 })
		b.addBobber(orb, 0.12, 2.0, i)
		V.gens[i] = { orb = orb, light = light }

		-- Ring made of eight round beads (bubble passes up through the middle)
		local balls = {}
		for j = 1, 8 do
			local angle = (j / 8) * math.pi * 2
			local bead = b.ball({
				Diameter = 0.85,
				Position = Vector3.new(pos.X + math.cos(angle) * 2.3, RING_Y, pos.Z + math.sin(angle) * 2.3),
				Color = COLORS.ringIdle,
				CanCollide = false,
			})
			table.insert(balls, bead)
		end
		-- Invisible interactable core in the middle of the ring
		local core = b.part({
			Name = RING_IDS[i],
			Size = Vector3.new(3.4, 3.4, 3.4),
			Position = Vector3.new(pos.X, RING_Y, pos.Z),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		b.add(RING_IDS[i], core, { kind = "Ring", prompt = "Catch the Bubble", range = 11 })

		-- The bubble itself (starts hidden)
		local bubble = b.ball({
			Diameter = 2.0,
			Position = Vector3.new(pos.X, BUBBLE_BASE_Y, pos.Z),
			Color = Color3.fromRGB(206, 238, 255),
			Transparency = 1,
			CanCollide = false,
			CastShadow = false,
		})
		V.rings[i] = { balls = balls, core = core, bubble = bubble, bubbleBase = pos }
	end

	-- Coral clusters and seaweed
	local coralColors = { Color3.fromRGB(255, 180, 200), Color3.fromRGB(186, 236, 214), Color3.fromRGB(214, 196, 255), Color3.fromRGB(255, 214, 150) }
	local coralSpots = {
		Vector3.new(-30, 0, -22), Vector3.new(30, 0, -22), Vector3.new(-29, 0, 18),
		Vector3.new(29, 0, 26), Vector3.new(-10, 0, 12), Vector3.new(12, 0, 14),
	}
	for index, pos in ipairs(coralSpots) do
		local color = coralColors[(index % #coralColors) + 1]
		b.cyl({ Size = Vector3.new(1.2, 3.4, 1.2), Position = pos + Vector3.new(0, 1.7, 0), Color = color })
		b.ball({ Diameter = 2.0, Position = pos + Vector3.new(0.5, 3.7, 0), Color = color, CanCollide = false })
		b.ball({ Diameter = 1.4, Position = pos + Vector3.new(-0.9, 2.8, 0.4), Color = color, CanCollide = false })
	end
	for _, pos in ipairs({
		Vector3.new(-33, 0, 4), Vector3.new(33, 0, 0), Vector3.new(-6, 0, -27), Vector3.new(8, 0, -27),
	}) do
		for j = 0, 2 do
			b.part({ Size = Vector3.new(0.5, 4 + j, 0.5), Position = pos + Vector3.new(j * 0.9 - 0.9, 2 + j * 0.4, 0), Color = Color3.fromRGB(150, 214, 180), CanCollide = false })
		end
	end

	-- Hidden collectible: Moon Pearl (behind a coral cluster in the corner)
	local pearl = b.ball({
		Name = "HiddenPearl",
		Diameter = 0.95,
		Position = Vector3.new(30, 1.0, 29),
		Color = Color3.fromRGB(255, 250, 236),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(pearl, { Color = Color3.fromRGB(255, 246, 220), Brightness = 0.9, Range = 9 })
	b.add(HIDDEN_ID, pearl, { kind = "Hidden", prompt = "Collect Moon Pearl", range = 9 })
	b.addBobber(pearl, 0.15, 1.8, 2.1)

	-- Bubble loop: moves bubbles up and highlights the ring while a bubble is inside it.
	task.spawn(function()
		while b.root.Parent do
			local active = V.active
			if active then
				local now = os.clock()
				for i = 1, 3 do
					local ring = V.rings[i]
					if active.gens[i] and not active.caught[i] then
						local timing = active.timings[i]
						local progress = timing:cycleProgress(now)
						ring.bubble.Transparency = 0.3
						ring.bubble.Position = V.origin + Vector3.new(ring.bubbleBase.X, BUBBLE_BASE_Y + progress * BUBBLE_RISE, ring.bubbleBase.Z)
						local open = timing:isOpen(now)
						if active.openState[i] ~= open then
							active.openState[i] = open
							setRingVisual(i, open and "open" or "idle")
						end
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
	end)

	RoomBuilder.addExit(b, 14, 0, 28)
	RoomBuilder.addHint(b, -14, 0, 27)
	b.setSpawn(0, 26)
end

function Room.start(ctx)
	local data = ctx.session.data
	data.gens = {}
	data.caught = {}
	resetVisuals(ctx)
	local now = os.clock()
	local timings = {}
	for i = 1, 3 do
		timings[i] = TimingSystem.new({
			period = CYCLE.period,
			windowStart = CYCLE.windowStart,
			windowEnd = CYCLE.windowEnd,
			startTime = now,
		})
	end
	V.active = { ctx = ctx, gens = {}, caught = {}, timings = timings, openState = {} }
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	data.gens = data.gens or {}
	data.caught = data.caught or {}
	local active = V.active
	if not active then
		return
	end
	local id = entry.id

	for i = 1, 3 do
		if id == GEN_IDS[i] then
			if data.gens[i] then
				return
			end
			data.gens[i] = true
			active.gens[i] = true
			ctx.setDisabled(id, true)
			local gen = V.gens[i]
			gen.orb.Color = COLORS.genOn
			gen.orb.Material = Enum.Material.Neon
			gen.light.Brightness = 1.3
			active.timings[i].startTime = os.clock()
			active.openState[i] = nil
			ctx.sound("interact")
			ctx.toast("Pump started! Touch the ring when its bubble passes through.", "hint")
			return
		end
	end

	for i = 1, 3 do
		if id == RING_IDS[i] then
			if not data.gens[i] then
				ctx.toast("Start this bubble pump first.", "hint")
				ctx.sound("ui_close")
				return
			end
			if data.caught[i] then
				return
			end
			local timing = active.timings[i]
			if timing:isOpen(os.clock()) then
				data.caught[i] = true
				active.caught[i] = true
				setRingVisual(i, "caught")
				V.rings[i].bubble.Transparency = 1
				ctx.setDisabled(RING_IDS[i], true)
				ctx.sound("bubble_pop")
				ctx.toast("Bubble caught!")
				local count = 0
				for _ in pairs(data.caught) do
					count = count + 1
				end
				ctx.setProgress(count)
				if count >= 3 then
					ctx.sound("puzzle_success")
					ctx.complete()
				end
			else
				ctx.mistake()
				ctx.sound("puzzle_fail")
				ctx.toast("Missed! Touch the ring while the bubble is inside it.", "hint")
			end
			return
		end
	end
end

function Room.onLeave(ctx)
	V.active = nil
	resetVisuals(ctx)
end

return Room
