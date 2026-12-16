--[[
	ROOM 7 — STARRY LIBRARY
	Theme : enchanted library with floating books and stars
	Task  : memorize and repeat a glowing symbol sequence
	        3 rounds with sequences of length 3, 4 and 5
	Uses  : SequenceSystem
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SequenceSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SequenceSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local SYMBOL_IDS = { "starry_library_sym_1", "starry_library_sym_2", "starry_library_sym_3" }
local HIDDEN_ID = "bookmark"
local ROUND_LENGTHS = { 3, 4, 5 }

local SYMBOL_INFO = {
	{ name = "Star", glow = Color3.fromRGB(255, 222, 130), idle = Color3.fromRGB(124, 120, 158), symbol = "★" },
	{ name = "Heart", glow = Color3.fromRGB(255, 156, 196), idle = Color3.fromRGB(128, 114, 156), symbol = "♥" },
	{ name = "Triangle", glow = Color3.fromRGB(140, 230, 244), idle = Color3.fromRGB(114, 124, 162), symbol = "▲" },
}

local V = { symbols = {} } -- [i] = { part, light }

local function setSymbolIdle(index)
	local info = SYMBOL_INFO[index]
	local sym = V.symbols[index]
	if not sym then
		return
	end
	sym.part.Color = info.idle
	sym.part.Material = Enum.Material.SmoothPlastic
	sym.light.Brightness = 0
end

local function setSymbolGlow(index)
	local info = SYMBOL_INFO[index]
	local sym = V.symbols[index]
	if not sym then
		return
	end
	sym.part.Color = info.glow
	sym.part.Material = Enum.Material.Neon
	sym.light.Brightness = 2.4
end

local function flashSymbol(ctx, index, duration, token)
	setSymbolGlow(index)
	if ctx and ctx.player then
		ctx.sound("collect")
	end
	task.wait(duration)
	local data = ctx and ctx.session and ctx.session.data
	if data and (data.cancelled or data.showToken ~= token or ctx.session.finished) then
		return
	end
	setSymbolIdle(index)
end

local function resetVisuals(ctx)
	for i = 1, 3 do
		setSymbolIdle(i)
		ctx.setDisabled(SYMBOL_IDS[i], false)
	end
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

local function startRound(ctx, roundIndex)
	local data = ctx.session.data
	data.round = roundIndex
	data.showing = true
	local rng = data.rng
	local values = {}
	local previous = nil
	for i = 1, ROUND_LENGTHS[roundIndex] do
		local pick = rng:NextInteger(1, 3)
		if pick == previous then
			pick = (pick % 3) + 1
		end
		previous = pick
		values[i] = pick
	end
	local ids = {}
	for i, value in ipairs(values) do
		ids[i] = SYMBOL_IDS[value]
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
			flashSymbol(ctx, value, 0.55, token)
			task.wait(0.34)
		end
		if data.showToken == token and not data.cancelled then
			data.showing = false
			data.sequence:reset()
			if ctx.player and ctx.player.Parent then
				ctx.toast("Now repeat the pattern of " .. #values .. " symbols!", "hint")
			end
		end
	end)
end

function Room.build(b)
	RoomBuilder.shell(b, {
		width = 64,
		depth = 60,
		height = 14,
		wallColor = Color3.fromRGB(112, 110, 178),
		floorColor = Color3.fromRGB(156, 136, 172),
		trimColor = Color3.fromRGB(160, 150, 230),
		baseColor = Color3.fromRGB(170, 160, 220),
	})

	-- Warm cozy rug
	b.cyl({ Size = Vector3.new(26, 0.12, 22), Position = Vector3.new(0, 0.06, -4), Color = Color3.fromRGB(196, 168, 206), CanCollide = false })

	-- Tall bookshelves along the north wall
	local shelfColors = { Color3.fromRGB(255, 190, 206), Color3.fromRGB(186, 222, 255), Color3.fromRGB(186, 236, 214), Color3.fromRGB(255, 222, 140), Color3.fromRGB(214, 196, 255) }
	for shelfIndex, sx in ipairs({ -22, -8, 8, 22 }) do
		b.part({ Size = Vector3.new(11, 8, 2), Position = Vector3.new(sx, 4, -28.4), Color = Color3.fromRGB(150, 128, 176) })
		for row = 0, 2 do
			local y = 1.9 + row * 2.4
			for j = 1, 5 do
				b.part({
					Size = Vector3.new(1.3, 1.7, 0.5),
					Position = Vector3.new(sx - 4 + j * 1.35, y, -27.2),
					Color = shelfColors[((j + row + shelfIndex) % #shelfColors) + 1],
					CanCollide = false,
				})
			end
		end
	end
	-- Side shelves on the east and west walls
	for _, sx in ipairs({ -30.6, 30.6 }) do
		b.part({ Size = Vector3.new(2, 9, 16), Position = Vector3.new(sx, 4.5, 6), Color = Color3.fromRGB(150, 128, 176) })
		for j = 1, 5 do
			b.part({
				Size = Vector3.new(0.5, 1.7, 1.5),
				Position = Vector3.new(sx + (sx < 0 and 1.2 or -1.2), 2.2 + (j % 3) * 2.2, 0.5 + j * 2.6),
				Color = shelfColors[(j % #shelfColors) + 1],
				CanCollide = false,
			})
		end
	end

	-- Floating books and drifting stars
	local bookPositions = {
		Vector3.new(-24, 6.4, 2), Vector3.new(-18, 8.2, -6), Vector3.new(24, 6.8, 4),
		Vector3.new(19, 8.8, -4), Vector3.new(-6, 9.4, 4), Vector3.new(8, 9.8, 10),
		Vector3.new(-26, 9.6, 14), Vector3.new(26, 9.4, 16), Vector3.new(0, 10.6, -4),
		Vector3.new(-12, 6.2, 12),
	}
	for index, pos in ipairs(bookPositions) do
		local book = b.part({
			Size = Vector3.new(1.6, 2.0, 0.4),
			Position = pos,
			Rotation = Vector3.new(12 * (index % 3) - 12, index * 23, index * 17),
			Color = shelfColors[(index % #shelfColors) + 1],
			CanCollide = false,
		})
		b.addBobber(book, 0.4, 0.9 + (index % 3) * 0.2, index * 0.8)
	end
	for _, pos in ipairs({
		Vector3.new(-10, 10.4, -18), Vector3.new(12, 11, -12), Vector3.new(-22, 11.2, -16),
		Vector3.new(22, 10.8, -16), Vector3.new(0, 11.6, 12), Vector3.new(-28, 10.6, -2),
		Vector3.new(28, 11.2, -2),
	}) do
		local star = b.ball({ Diameter = 0.9, Position = pos, Color = Color3.fromRGB(255, 228, 150), Material = Enum.Material.Neon, CanCollide = false })
		b.addBobber(star, 0.35, 1.1, pos.X * 0.2)
	end

	-- Three glowing symbol books on lecterns
	local symbolPositions = {
		Vector3.new(-15, 0, -8),
		Vector3.new(0, 0, -16),
		Vector3.new(15, 0, -8),
	}
	for i = 1, 3 do
		local pos = symbolPositions[i]
		local info = SYMBOL_INFO[i]
		-- lectern
		b.part({ Size = Vector3.new(3.2, 3.2, 2.4), Position = Vector3.new(pos.X, 1.6, pos.Z), Color = Color3.fromRGB(196, 170, 200) })
		b.part({ Size = Vector3.new(3.6, 0.4, 2.8), Position = Vector3.new(pos.X, 3.3, pos.Z), Color = Color3.fromRGB(226, 206, 226) })
		-- the glowing book (interactable)
		local book = b.part({
			Name = SYMBOL_IDS[i],
			Size = Vector3.new(3.0, 0.5, 2.2),
			Position = Vector3.new(pos.X, 3.85, pos.Z),
			Color = info.idle,
		})
		b.label(book, Enum.NormalId.Top, info.symbol, {
			CanvasSize = Vector2.new(300, 220),
			TextColor = Color3.fromRGB(255, 250, 240),
			MaxTextSize = 150,
		})
		local light = b.light(book, { Color = info.glow, Brightness = 0, Range = 16 })
		-- name plaque in front
		local plaque = b.part({ Size = Vector3.new(3.2, 0.8, 0.2), Position = Vector3.new(pos.X, 1.0, pos.Z + 1.3), Color = Color3.fromRGB(236, 224, 244), CanCollide = false })
		b.label(plaque, Enum.NormalId.Back, info.symbol .. "  " .. info.name, {
			CanvasSize = Vector2.new(320, 80),
			TextColor = Color3.fromRGB(38, 42, 74),
			MaxTextSize = 52,
		})
		b.add(SYMBOL_IDS[i], book, { kind = "Symbol", prompt = "Touch the " .. info.name .. " Book", range = 10 })
		V.symbols[i] = { part = book, light = light }
	end

	-- Rule sign near the spawn
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-15, 2.1, 23.6), Color = Color3.fromRGB(160, 150, 230) })
	b.part({ Size = Vector3.new(0.4, 4.2, 0.4), Position = Vector3.new(-5, 2.1, 23.6), Color = Color3.fromRGB(160, 150, 230) })
	local ruleBoard = b.part({ Size = Vector3.new(12.4, 2.8, 0.3), Position = Vector3.new(-10, 4.8, 23.6), Color = Color3.fromRGB(250, 244, 255), CanCollide = false })
	b.label(ruleBoard, Enum.NormalId.Back, "Watch the glowing books, then touch\nthe same books in the same order!", {
		CanvasSize = Vector2.new(1100, 260),
		MaxTextSize = 62,
	})

	-- Hidden collectible: Star Bookmark (on top of a north bookshelf)
	local bookmark = b.part({
		Name = "HiddenBookmark",
		Size = Vector3.new(0.9, 2.2, 0.25),
		Position = Vector3.new(22, 9.2, -27.2),
		Color = Color3.fromRGB(255, 224, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(bookmark, { Color = Color3.fromRGB(255, 224, 150), Brightness = 0.9, Range = 10 })
	b.add(HIDDEN_ID, bookmark, { kind = "Hidden", prompt = "Collect Star Bookmark", range = 9 })
	b.addBobber(bookmark, 0.15, 1.8, 0.4)

	RoomBuilder.addExit(b, 14, 0, 27)
	RoomBuilder.addHint(b, -14, 0, 26)
	b.setSpawn(0, 25)
end

function Room.start(ctx)
	local data = ctx.session.data
	data.cancelled = false
	data.round = 1
	data.showing = true
	data.showToken = 0
	data.rng = Random.new(os.time() + math.floor(os.clock() * 1000) % 100000)
	resetVisuals(ctx)
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
	startRound(ctx, 1)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	local index = nil
	for i, symbolId in ipairs(SYMBOL_IDS) do
		if symbolId == entry.id then
			index = i
			break
		end
	end
	if not index or not data.sequence then
		return
	end
	if data.showing then
		ctx.toast("Watch the pattern first!", "hint")
		ctx.sound("ui_close")
		return
	end

	-- Small tap feedback
	setSymbolGlow(index)
	task.delay(0.18, function()
		if not ctx.session.finished and not data.cancelled then
			setSymbolIdle(index)
		end
	end)

	local result = data.sequence:push(entry.id)
	if result == "wrong" then
		ctx.mistake()
		ctx.sound("puzzle_fail")
		ctx.toast("Not quite! Watch the pattern again.", "hint")
		startRound(ctx, data.round)
		return
	end
	if result == "progress" then
		ctx.sound("collect")
		return
	end

	-- Round complete
	ctx.sound("puzzle_success")
	ctx.setProgress(data.round)
	if data.round >= #ROUND_LENGTHS then
		ctx.complete()
		return
	end
	data.showing = true
	ctx.toast("Round " .. data.round .. " of 3 complete! Here comes a longer pattern...")
	task.wait(0.8)
	if not data.cancelled and not ctx.session.finished then
		startRound(ctx, data.round + 1)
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
