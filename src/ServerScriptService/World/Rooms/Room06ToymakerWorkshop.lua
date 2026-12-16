--[[
	ROOM 6 — TOYMAKER'S WORKSHOP
	Theme : cute magical toy workshop
	Task  : wake the three gears in the right order (Red, Blue, Yellow)
	Uses  : SequenceSystem
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SequenceSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SequenceSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local GEAR_IDS = { "toymaker_workshop_gear_1", "toymaker_workshop_gear_2", "toymaker_workshop_gear_3" }
local HIDDEN_ID = "wind_up_key"

local GEAR_INFO = {
	{ name = "Red", bright = Color3.fromRGB(255, 150, 160), idle = Color3.fromRGB(206, 168, 174) },
	{ name = "Blue", bright = Color3.fromRGB(140, 196, 255), idle = Color3.fromRGB(172, 186, 208) },
	{ name = "Yellow", bright = Color3.fromRGB(255, 214, 120), idle = Color3.fromRGB(208, 198, 170) },
}

local V = {
	gears = {}, -- [i] = { part, baseCF, light, active }
	active = nil, -- { ctx, gears = {} }
}

local function setGearVisual(index, active)
	local gear = V.gears[index]
	local info = GEAR_INFO[index]
	if not gear then
		return
	end
	if active then
		gear.part.Color = info.bright
		gear.part.Material = Enum.Material.Neon
		gear.light.Brightness = 1.3
	else
		gear.part.Color = info.idle
		gear.part.Material = Enum.Material.SmoothPlastic
		gear.light.Brightness = 0
		gear.part.CFrame = gear.baseCF
	end
end

local function resetVisuals(ctx)
	for i = 1, 3 do
		setGearVisual(i, false)
		ctx.setDisabled(GEAR_IDS[i], false)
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
		width = 62,
		depth = 58,
		height = 13,
		wallColor = Color3.fromRGB(255, 240, 222),
		floorColor = Color3.fromRGB(232, 204, 170),
		trimColor = Color3.fromRGB(255, 206, 140),
		baseColor = Color3.fromRGB(250, 226, 200),
	})

	-- Blueprint board on the north wall
	local board = b.part({
		Size = Vector3.new(25, 5.2, 0.4),
		Position = Vector3.new(0, 8.8, -28.4),
		Color = Color3.fromRGB(176, 214, 250),
		CanCollide = false,
	})
	b.label(board, Enum.NormalId.Back, "BLUEPRINT\n1  RED      2  BLUE      3  YELLOW", {
		CanvasSize = Vector2.new(1000, 300),
		MaxTextSize = 80,
	})
	local swatches = {
		{ x = -7, color = GEAR_INFO[1].bright, text = "1" },
		{ x = 0, color = GEAR_INFO[2].bright, text = "2" },
		{ x = 7, color = GEAR_INFO[3].bright, text = "3" },
	}
	for _, swatch in ipairs(swatches) do
		local part = b.part({
			Size = Vector3.new(3.6, 1.6, 0.35),
			Position = Vector3.new(swatch.x, 5.4, -28.1),
			Color = swatch.color,
			CanCollide = false,
		})
		b.label(part, Enum.NormalId.Back, swatch.text, { CanvasSize = Vector2.new(200, 100), MaxTextSize = 90 })
	end

	-- Gear stations
	local stationX = { -18, 0, 18 }
	local stationZ = { -15, -19, -15 }
	for i = 1, 3 do
		local x = stationX[i]
		local z = stationZ[i]
		local info = GEAR_INFO[i]
		-- Stand and base
		b.part({ Size = Vector3.new(5.4, 1.2, 3.2), Position = Vector3.new(x, 0.6, z), Color = Color3.fromRGB(255, 246, 232) })
		b.part({ Size = Vector3.new(0.9, 3.4, 0.9), Position = Vector3.new(x - 2.0, 2.2, z), Color = Color3.fromRGB(255, 226, 232) })
		b.part({ Size = Vector3.new(0.9, 3.4, 0.9), Position = Vector3.new(x + 2.0, 2.2, z), Color = Color3.fromRGB(255, 226, 232) })
		-- The gear itself (flat cylinder facing +Z)
		local gear = b.cyl({
			Name = GEAR_IDS[i],
			Size = Vector3.new(5.2, 0.8, 5.2),
			Position = Vector3.new(x, 4.5, z),
			Rotation = Vector3.new(90, 0, 0),
			Color = info.idle,
		})
		-- Hub
		b.ball({ Diameter = 1.5, Position = Vector3.new(x, 4.5, z + 0.55), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
		local light = b.light(gear, { Color = info.bright, Brightness = 0, Range = 16 })
		b.add(GEAR_IDS[i], gear, { kind = "Gear", prompt = "Turn the " .. info.name .. " Gear", range = 10 })
		local _, nameLabel = b.billboard(gear, info.name:upper() .. " GEAR", {
			Size = UDim2.fromOffset(220, 56),
			Offset = Vector3.new(0, 3.6, 0),
			MaxDistance = 42,
			BackgroundColor = Color3.fromRGB(255, 250, 240),
			BackgroundTransparency = 0.15,
			MaxTextSize = 42,
		})
		nameLabel.TextColor3 = info.bright:Lerp(Color3.fromRGB(38, 42, 74), 0.45)
		V.gears[i] = { part = gear, baseCF = gear.CFrame, light = light }
	end

	-- Workbench and toy shelves
	b.part({ Size = Vector3.new(12, 3.2, 4), Position = Vector3.new(-24, 1.6, 12), Color = Color3.fromRGB(236, 204, 170) })
	b.part({ Size = Vector3.new(12.6, 0.4, 4.6), Position = Vector3.new(-24, 3.4, 12), Color = Color3.fromRGB(255, 240, 224) })
	-- Toy blocks on the workbench
	local blockColors = { Color3.fromRGB(255, 176, 190), Color3.fromRGB(176, 222, 255), Color3.fromRGB(186, 236, 214), Color3.fromRGB(255, 222, 140) }
	for j = 1, 4 do
		b.part({ Size = Vector3.new(1.6, 1.6, 1.6), Position = Vector3.new(-28 + j * 2.2, 4.4, 12 + (j % 2) * 0.5 - 0.25), Rotation = Vector3.new(0, j * 12, 0), Color = blockColors[j] })
	end

	-- Toy shelves on the east wall with blocks and a teddy
	b.part({ Size = Vector3.new(2.4, 9, 12), Position = Vector3.new(29, 4.5, 4), Color = Color3.fromRGB(236, 204, 170) })
	for shelfIndex = 0, 2 do
		local y = 2.2 + shelfIndex * 2.6
		for j = 1, 4 do
			b.part({
				Size = Vector3.new(0.8, 1.5, 1.1),
				Position = Vector3.new(27.6, y + 0.75, -0.4 + j * 2.1),
				Color = blockColors[((j + shelfIndex) % #blockColors) + 1],
				CanCollide = false,
			})
		end
	end
	b.ball({ Diameter = 2.4, Position = Vector3.new(27.2, 9.6, 6), Color = Color3.fromRGB(214, 180, 150), CanCollide = false })
	b.ball({ Diameter = 1.8, Position = Vector3.new(27.2, 11.0, 6), Color = Color3.fromRGB(226, 196, 166), CanCollide = false })

	-- Big toy chest
	b.part({ Size = Vector3.new(5, 3, 4), Position = Vector3.new(22, 1.5, 18), Color = Color3.fromRGB(255, 204, 140) })
	b.part({ Size = Vector3.new(5.4, 0.7, 4.4), Position = Vector3.new(22, 3.2, 18), Color = Color3.fromRGB(255, 226, 160) })
	b.ball({ Diameter = 0.8, Position = Vector3.new(22, 3.1, 20.2), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })

	-- Hanging lanterns
	for _, pos in ipairs({ Vector3.new(-22, 10.6, -4), Vector3.new(22, 10.6, -4), Vector3.new(0, 11.2, 8) }) do
		b.cyl({ Size = Vector3.new(0.2, 2.2, 0.2), Position = pos + Vector3.new(0, 1.4, 0), Color = Color3.fromRGB(150, 130, 110), CanCollide = false })
		local bulb = b.ball({ Diameter = 1.3, Position = pos, Color = Color3.fromRGB(255, 226, 160), Material = Enum.Material.Neon, CanCollide = false })
		b.light(bulb, { Color = Color3.fromRGB(255, 226, 160), Brightness = 1.3, Range = 22 })
	end

	-- Hidden collectible: Wind-up Key (in the dark corner behind the workbench)
	local keyShaft = b.cyl({
		Name = "HiddenKey",
		Size = Vector3.new(0.35, 2.2, 0.35),
		Position = Vector3.new(-28.6, 1.2, 26.2),
		Rotation = Vector3.new(0, 0, 70),
		Color = Color3.fromRGB(255, 224, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.ball({ Diameter = 1.2, Position = Vector3.new(-27.4, 1.5, 26.2), Color = Color3.fromRGB(255, 224, 150), Material = Enum.Material.Neon, CanCollide = false })
	b.light(keyShaft, { Color = Color3.fromRGB(255, 224, 150), Brightness = 0.9, Range = 9 })
	b.add(HIDDEN_ID, keyShaft, { kind = "Hidden", prompt = "Collect Wind-up Key", range = 9 })

	-- Gear spin loop
	task.spawn(function()
		while b.root.Parent do
			local active = V.active
			if active then
				local t = os.clock()
				local angle = t * 1.6
				for i = 1, 3 do
					if active.gears[i] then
						local gear = V.gears[i]
						gear.part.CFrame = gear.baseCF * CFrame.Angles(0, 0, angle * (i % 2 == 0 and -1 or 1))
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
	end)

	RoomBuilder.addExit(b, 14, 0, 27)
	RoomBuilder.addHint(b, -14, 0, 26)
	b.setSpawn(0, 25)
end

function Room.start(ctx)
	ctx.session.data.sequence = SequenceSystem.new(GEAR_IDS)
	V.active = { ctx = ctx, gears = {} }
	resetVisuals(ctx)
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
end

local function activateGear(ctx, index)
	local active = V.active
	if active then
		active.gears[index] = true
	end
	setGearVisual(index, true)
end

local function resetGears(ctx)
	ctx.session.data.sequence = SequenceSystem.new(GEAR_IDS)
	if V.active then
		V.active.gears = {}
	end
	for i = 1, 3 do
		setGearVisual(i, false)
	end
	ctx.setProgress(0)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	local index = nil
	for i, gearId in ipairs(GEAR_IDS) do
		if gearId == entry.id then
			index = i
			break
		end
	end
	if not index then
		return
	end
	if not data.sequence then
		data.sequence = SequenceSystem.new(GEAR_IDS)
	end

	local result = data.sequence:push(entry.id)
	if result == "wrong" then
		ctx.mistake()
		ctx.sound("puzzle_fail")
		ctx.toast("The gears jammed! Start again from the " .. GEAR_INFO[1].name .. " gear.", "hint")
		resetGears(ctx)
		return
	end

	activateGear(ctx, index)
	if result == "progress" then
		ctx.sound("puzzle_success")
		ctx.toast("The " .. GEAR_INFO[index].name .. " gear hums to life!")
		ctx.setProgress(#data.sequence.input)
	else
		ctx.sound("puzzle_success")
		ctx.setProgress(#GEAR_IDS)
		ctx.complete()
	end
end

function Room.onLeave(ctx)
	V.active = nil
	resetVisuals(ctx)
end

return Room
