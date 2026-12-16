--[[
	ROOM 4 — SLEEPY GIANT
	Theme : cozy oversized bedroom with a sleeping giant
	Task  : collect three keepsakes without waking the giant
	Uses  : TimingSystem (14 second cycle: 9 seconds asleep, 5 seconds awake)

	Mistakes only restart the room challenge. Permanent progress is safe.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local TimingSystem = require(Modules:WaitForChild("Systems"):WaitForChild("TimingSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local ITEM_IDS = { "sleepy_giant_item_1", "sleepy_giant_item_2", "sleepy_giant_item_3" }
local HIDDEN_ID = "pillow_feather"

-- 14 second cycle: asleep for 9 seconds, awake for 5 seconds.
local CYCLE = { period = 14, windowStart = 0, windowEnd = 9 }

local V = {
	origin = Vector3.zero,
	eyesClosed = {},
	eyesOpen = {},
	pupils = {},
	zzzLabel = nil,
	alertLabel = nil,
	snoreLight = nil,
	active = nil, -- { ctx, timing, asleep }
}

local function applyGiantState(asleep)
	for _, part in ipairs(V.eyesClosed) do
		part.Transparency = asleep and 0 or 1
	end
	for _, part in ipairs(V.eyesOpen) do
		part.Transparency = asleep and 1 or 0
	end
	for _, part in ipairs(V.pupils) do
		part.Transparency = asleep and 1 or 0
	end
	if V.zzzLabel then
		V.zzzLabel.Parent.Enabled = asleep
	end
	if V.alertLabel then
		V.alertLabel.Parent.Enabled = not asleep
	end
	if V.snoreLight then
		V.snoreLight.Brightness = asleep and 0.9 or 0
	end
end

local function resetVisuals(ctx)
	for _, id in ipairs(ITEM_IDS) do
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
		width = 66,
		depth = 60,
		height = 15,
		wallColor = Color3.fromRGB(222, 212, 246),
		floorColor = Color3.fromRGB(250, 236, 228),
		trimColor = Color3.fromRGB(196, 180, 255),
		baseColor = Color3.fromRGB(226, 220, 250),
	})

	-- Hanging stars
	for _, pos in ipairs({
		Vector3.new(-24, 12.5, -22), Vector3.new(24, 12.5, -22), Vector3.new(-26, 12.5, 18),
		Vector3.new(26, 12.5, 18), Vector3.new(0, 13.2, 6),
	}) do
		b.ball({ Diameter = 1.2, Position = pos, Color = Color3.fromRGB(255, 228, 160), Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Rule board near the spawn
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(9, 2.1, 21.6), Color = Color3.fromRGB(196, 180, 255) })
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(19, 2.1, 21.6), Color = Color3.fromRGB(196, 180, 255) })
	local ruleBoard = b.part({ Size = Vector3.new(11.6, 2.8, 0.3), Position = Vector3.new(14, 4.8, 21.6), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(ruleBoard, Enum.NormalId.Back, "Shhh... Take the 3 keepsakes only when\nthe Zzz glows. If the giant wakes, try again!", {
		CanvasSize = Vector2.new(1100, 260),
		MaxTextSize = 62,
	})

	-- The giant
	local skin = Color3.fromRGB(255, 224, 198)
	-- Pillow and blanket body
	b.part({ Size = Vector3.new(15, 1.8, 7), Position = Vector3.new(-10, 0.9, -17.5), Color = Color3.fromRGB(250, 248, 255) })
	b.part({ Size = Vector3.new(22, 6.2, 27), Position = Vector3.new(-10, 3.1, -3), Color = Color3.fromRGB(172, 196, 250) })
	for i = 0, 2 do
		b.part({ Size = Vector3.new(22.4, 0.6, 2.6), Position = Vector3.new(-10, 6.35, -10 + i * 8), Color = Color3.fromRGB(198, 216, 255) })
	end
	-- Rolling blanket edge near the head (cylinder lying across the bed)
	b.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 6.4, 6.4), Position = Vector3.new(-10, 5.4, -14), Color = Color3.fromRGB(198, 216, 255), CanCollide = false })

	-- Head (face looks toward +Z)
	local head = b.ball({ Diameter = 11, Position = Vector3.new(-10, 6.4, -19), Color = skin })
	b.ball({ Diameter = 11.4, Position = Vector3.new(-10, 7.5, -20.3), Color = Color3.fromRGB(150, 126, 176) })
	V.snoreLight = b.light(head, { Color = Color3.fromRGB(150, 170, 255), Brightness = 0.9, Range = 26 })

	-- Nightcap
	b.cyl({ Size = Vector3.new(4.4, 4.6, 4.4), Position = Vector3.new(-10, 12.4, -19.6), Rotation = Vector3.new(0, 0, 14), Color = Color3.fromRGB(255, 180, 200), CanCollide = false })
	b.ball({ Diameter = 1.8, Position = Vector3.new(-6.6, 14.3, -19.6), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })

	-- Face
	b.ball({ Diameter = 2.6, Position = Vector3.new(-10, 5.9, -13.3), Color = Color3.fromRGB(255, 208, 178) })
	b.ball({ Diameter = 2.0, Position = Vector3.new(-14.4, 5.2, -14.6), Color = Color3.fromRGB(255, 186, 190), Transparency = 0.25, CanCollide = false })
	b.ball({ Diameter = 2.0, Position = Vector3.new(-5.6, 5.2, -14.6), Color = Color3.fromRGB(255, 186, 190), Transparency = 0.25, CanCollide = false })
	b.ball({ Diameter = 1.4, Position = Vector3.new(-10, 4.5, -13.6), Color = Color3.fromRGB(196, 128, 140), Transparency = 0.55, CanCollide = false })

	-- Closed eyes (visible while asleep)
	table.insert(V.eyesClosed, b.part({ Size = Vector3.new(2.8, 0.45, 0.6), Position = Vector3.new(-13.2, 7.5, -13.7), Rotation = Vector3.new(0, 0, -8), Color = Color3.fromRGB(90, 80, 122), CanCollide = false }))
	table.insert(V.eyesClosed, b.part({ Size = Vector3.new(2.8, 0.45, 0.6), Position = Vector3.new(-6.8, 7.5, -13.7), Rotation = Vector3.new(0, 0, 8), Color = Color3.fromRGB(90, 80, 122), CanCollide = false }))
	-- Open eyes (visible while awake)
	for _, ex in ipairs({ -13.2, -6.8 }) do
		table.insert(V.eyesOpen, b.ball({ Diameter = 2.1, Position = Vector3.new(ex, 7.5, -13.6), Color = Color3.fromRGB(255, 255, 255), Transparency = 1, CanCollide = false }))
		table.insert(V.pupils, b.ball({ Diameter = 0.95, Position = Vector3.new(ex, 7.5, -12.8), Color = Color3.fromRGB(60, 60, 94), Transparency = 1, CanCollide = false }))
	end

	-- Giant's hands resting on the blanket
	b.ball({ Diameter = 5, Position = Vector3.new(-22, 5.3, 6), Color = skin })
	b.ball({ Diameter = 5, Position = Vector3.new(2, 5.3, 6), Color = skin })

	-- Status sign above the head: Zzz (asleep) / ! (awake)
	local statusPart = b.part({ Size = Vector3.new(7.4, 2.6, 0.3), Position = Vector3.new(-1, 11.4, -15), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	local _, zzz = b.label(statusPart, Enum.NormalId.Back, "Zzz...", {
		Name = "SleepLabel",
		CanvasSize = Vector2.new(740, 260),
		TextColor = Color3.fromRGB(110, 140, 236),
		MaxTextSize = 130,
	})
	local _, alert = b.label(statusPart, Enum.NormalId.Back, "!  wide awake  !", {
		Name = "AwakeLabel",
		CanvasSize = Vector2.new(740, 260),
		TextColor = Color3.fromRGB(214, 100, 120),
		MaxTextSize = 84,
	})
	alert.Parent.Enabled = false
	V.zzzLabel = zzz
	V.alertLabel = alert

	-- Keepsakes to collect
	-- 1) Sleepy Button on a stool
	b.cyl({ Size = Vector3.new(2.8, 1.6, 2.8), Position = Vector3.new(16, 0.8, 14), Color = Color3.fromRGB(255, 250, 240) })
	local button = b.cyl({
		Name = "SleepyButton",
		Size = Vector3.new(2.0, 0.45, 2.0),
		Position = Vector3.new(16, 1.85, 14),
		Color = Color3.fromRGB(255, 150, 160),
		CanCollide = false,
	})
	b.light(button, { Color = Color3.fromRGB(255, 190, 170), Brightness = 0.6, Range = 8 })
	b.add(ITEM_IDS[1], button, { kind = "Keepsake", prompt = "Take the Sleepy Button", range = 9 })

	-- 2) Bedtime Book on a nightstand
	b.part({ Size = Vector3.new(3.6, 2.6, 3.6), Position = Vector3.new(23, 1.3, -13), Color = Color3.fromRGB(211, 196, 255) })
	local book = b.part({
		Name = "BedtimeBook",
		Size = Vector3.new(2.8, 0.8, 3.4),
		Position = Vector3.new(23, 3.0, -13),
		Color = Color3.fromRGB(170, 150, 240),
		CanCollide = false,
	})
	b.part({ Size = Vector3.new(2.6, 0.6, 3.2), Position = Vector3.new(23, 3.05, -12.95), Color = Color3.fromRGB(255, 252, 244), CanCollide = false })
	b.light(book, { Color = Color3.fromRGB(190, 180, 255), Brightness = 0.6, Range = 8 })
	b.add(ITEM_IDS[2], book, { kind = "Keepsake", prompt = "Take the Bedtime Book", range = 9 })

	-- 3) Teddy bear
	b.ball({ Diameter = 2.3, Position = Vector3.new(-24, 1.6, 17), Color = Color3.fromRGB(206, 170, 140) })
	b.ball({ Diameter = 1.7, Position = Vector3.new(-24, 3.3, 17), Color = Color3.fromRGB(214, 180, 150), CanCollide = false })
	b.ball({ Diameter = 0.7, Position = Vector3.new(-24.7, 4.0, 17), Color = Color3.fromRGB(206, 170, 140), CanCollide = false })
	b.ball({ Diameter = 0.7, Position = Vector3.new(-23.3, 4.0, 17), Color = Color3.fromRGB(206, 170, 140), CanCollide = false })
	local teddy = b.ball({
		Name = "Teddy",
		Diameter = 1.5,
		Position = Vector3.new(-24, 2.0, 17.7),
		Color = Color3.fromRGB(226, 196, 166),
		CanCollide = false,
	})
	b.light(teddy, { Color = Color3.fromRGB(255, 220, 180), Brightness = 0.6, Range = 8 })
	b.add(ITEM_IDS[3], teddy, { kind = "Keepsake", prompt = "Take the Teddy", range = 9 })

	-- Hidden collectible: Pillow Feather (under / behind the bed pillow)
	b.part({ Size = Vector3.new(16, 0.6, 8), Position = Vector3.new(-10, 0.3, -14), Color = Color3.fromRGB(255, 250, 244) })
	local feather = b.ball({
		Name = "HiddenFeather",
		Diameter = 0.9,
		Position = Vector3.new(-18.5, 0.9, -12.4),
		Color = Color3.fromRGB(255, 244, 210),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	feather.Size = Vector3.new(1.4, 0.6, 0.9)
	b.light(feather, { Color = Color3.fromRGB(255, 244, 210), Brightness = 0.8, Range = 8 })
	b.add(HIDDEN_ID, feather, { kind = "Hidden", prompt = "Collect Pillow Feather", range = 9 })
	b.addBobber(feather, 0.15, 1.6, 0.6)

	-- Timing loop: shows whether the giant is asleep, and plays a short sound on each change.
	task.spawn(function()
		while b.root.Parent do
			local active = V.active
			if active then
				local ctx = active.ctx
				local asleepNow = active.timing:isOpen(os.clock())
				if asleepNow ~= active.asleep then
					active.asleep = asleepNow
					applyGiantState(asleepNow)
					if ctx.player and ctx.player.Parent then
						ctx.sound(asleepNow and "giant_snore" or "ui_open")
					end
				elseif ctx.player and ctx.player.Parent then
					-- keep visuals correct even if build finished late
					if V.lastApplied ~= asleepNow then
						V.lastApplied = asleepNow
						applyGiantState(asleepNow)
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
	end)

	RoomBuilder.addExit(b, -14, 0, 28)
	RoomBuilder.addHint(b, 14, 0, 27)
	b.setSpawn(0, 25)
	applyGiantState(true)
end

function Room.start(ctx)
	local data = ctx.session.data
	data.collected = {}
	V.lastApplied = true
	resetVisuals(ctx)
	applyGiantState(true)
	V.active = {
		ctx = ctx,
		timing = TimingSystem.new({
			period = CYCLE.period,
			windowStart = CYCLE.windowStart,
			windowEnd = CYCLE.windowEnd,
			startTime = os.clock(),
		}),
		asleep = true,
	}
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
	ctx.sound("giant_snore")
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local id = entry.id
	local known = false
	for _, itemId in ipairs(ITEM_IDS) do
		if itemId == id then
			known = true
			break
		end
	end
	if not known then
		return
	end
	local data = ctx.session.data
	data.collected = data.collected or {}
	if data.collected[id] then
		return
	end

	local active = V.active
	local asleep = active and active.timing:isOpen(os.clock())

	if asleep then
		data.collected[id] = true
		ctx.setDisabled(id, true)
		entry.part.Transparency = 1
		ctx.sound("collect")
		ctx.toast("Got it... the giant is still fast asleep.")
		local count = 0
		for _ in pairs(data.collected) do
			count = count + 1
		end
		ctx.setProgress(count)
		if count >= #ITEM_IDS then
			ctx.complete()
		end
	else
		-- Caught! Restart only this room challenge.
		ctx.mistake()
		ctx.sound("puzzle_fail")
		ctx.sound("giant_snore")
		ctx.toast("The giant stirred! Everything tumbles back. Wait for the Zzz, then try again.", "hint")
		data.collected = {}
		for _, itemId in ipairs(ITEM_IDS) do
			local itemEntry = ctx.entry(itemId)
			if itemEntry then
				itemEntry.part.Transparency = 0
				ctx.setDisabled(itemId, false)
			end
		end
		ctx.setProgress(0)
		if active then
			-- Restart the sleep cycle right away so the pattern stays clear.
			active.timing.startTime = os.clock()
		end
	end
end

function Room.onLeave(ctx)
	V.active = nil
	V.lastApplied = true
	applyGiantState(true)
	resetVisuals(ctx)
end

return Room
