--[[
	ROOM 3 — UPSIDE GARDEN
	Theme : whimsical garden with floating, upside-down plants
	Task  : find the watering can and water three special flowers
]]

local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local CAN_ID = "upside_garden_can"
local FLOWER_IDS = { "upside_garden_flower_1", "upside_garden_flower_2", "upside_garden_flower_3" }
local HIDDEN_ID = "star_seed"

local V = {
	flowers = {},
	canParts = {},
}

local function setFlowerBloomed(id, bloomed)
	local flower = V.flowers[id]
	if not flower then
		return
	end
	if bloomed then
		flower.head.Size = Vector3.new(1.9, 1.2, 1.9)
		flower.head.Color = flower.color
		flower.head.Material = Enum.Material.Neon
		flower.light.Brightness = 1.4
		flower.particles.Enabled = true
		for _, petal in ipairs(flower.petals) do
			petal.Transparency = 0
		end
	else
		flower.head.Size = Vector3.new(1.2, 1.5, 1.2)
		flower.head.Color = Color3.fromRGB(196, 184, 196)
		flower.head.Material = Enum.Material.SmoothPlastic
		flower.light.Brightness = 0
		flower.particles.Enabled = false
		for _, petal in ipairs(flower.petals) do
			petal.Transparency = 1
		end
	end
end

local function resetVisuals(ctx)
	for _, id in ipairs(FLOWER_IDS) do
		setFlowerBloomed(id, false)
		ctx.setDisabled(id, false)
	end
	for _, part in ipairs(V.canParts) do
		part.Transparency = 0
	end
	ctx.setDisabled(CAN_ID, false)
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

function Room.build(b)
	RoomBuilder.shell(b, {
		width = 76,
		depth = 66,
		height = 12,
		open = { north = true, south = true, east = true, west = true },
		noPosts = true,
		floorColor = Color3.fromRGB(190, 228, 186),
		baseColor = Color3.fromRGB(210, 226, 250),
	})

	-- Low hedge border
	local hedgeColor = Color3.fromRGB(150, 208, 170)
	b.part({ Size = Vector3.new(76, 1.8, 1.6), Position = Vector3.new(0, 0.9, -32), Color = hedgeColor })
	b.part({ Size = Vector3.new(76, 1.8, 1.6), Position = Vector3.new(0, 0.9, 32), Color = hedgeColor })
	b.part({ Size = Vector3.new(1.6, 1.8, 66), Position = Vector3.new(-37, 0.9, 0), Color = hedgeColor })
	b.part({ Size = Vector3.new(1.6, 1.8, 66), Position = Vector3.new(37, 0.9, 0), Color = hedgeColor })

	-- Stone path from the spawn
	for i = 0, 5 do
		b.cyl({ Size = Vector3.new(3.6, 0.1, 3.6), Position = Vector3.new(0, 0.06, 24 - i * 5), Color = Color3.fromRGB(255, 244, 226), CanCollide = false })
	end

	-- Floating "upside-down" rock islands with hanging plants
	local floatingPositions = {
		Vector3.new(-18, 11, -12),
		Vector3.new(6, 11.6, 2),
		Vector3.new(24, 12, 10),
	}
	for index, pos in ipairs(floatingPositions) do
		local slab = b.cyl({ Size = Vector3.new(8, 1.2, 8), Position = pos, Color = Color3.fromRGB(206, 198, 236), CanCollide = false })
		b.addBobber(slab, 0.35, 0.8, index * 1.4)
		for j = 1, 3 do
			local offset = Vector3.new((j - 2) * 2.2, -1.8, (j % 2) * 1.2 - 0.6)
			local hanging = b.ball({ Diameter = 1.5, Position = pos + offset, Color = Color3.fromRGB(170, 220, 170), CanCollide = false })
			b.addBobber(hanging, 0.3, 0.9, index + j)
		end
		local upsideFlower = b.ball({ Diameter = 1.3, Position = pos + Vector3.new(1.4, -3.0, 0.4), Color = (index % 2 == 0) and Color3.fromRGB(255, 190, 206) or Color3.fromRGB(255, 226, 150), CanCollide = false })
		b.addBobber(upsideFlower, 0.3, 1.0, index * 0.7)
	end

	-- Flower helper
	local function makeFlower(id, x, baseY, z, flowerColor, label)
		b.cyl({ Size = Vector3.new(0.5, 2.6, 0.5), Position = Vector3.new(x, baseY + 1.3, z), Color = Color3.fromRGB(150, 204, 160), CanCollide = false })
		local head = b.ball({
			Name = id,
			Diameter = 1.2,
			Position = Vector3.new(x, baseY + 2.9, z),
			Color = Color3.fromRGB(196, 184, 196),
			CanCollide = false,
		})
		head.Size = Vector3.new(1.2, 1.5, 1.2)
		local petals = {}
		for i = 1, 5 do
			local angle = (i / 5) * math.pi * 2
			local petal = b.ball({
				Diameter = 1.3,
				Position = Vector3.new(x + math.cos(angle) * 1.1, baseY + 2.9 + math.sin(angle) * 0.4, z + math.sin(angle) * 1.1),
				Color = flowerColor,
				Transparency = 1,
				CanCollide = false,
			})
			table.insert(petals, petal)
		end
		local light = b.light(head, { Color = flowerColor, Brightness = 0, Range = 12 })
		local particles = b.particles(head, { Rate = 5, Size = NumberSequence.new(0.2), Colors = { flowerColor, Color3.fromRGB(255, 250, 230) } })
		particles.Enabled = false
		b.add(id, head, { kind = "Flower", prompt = "Water " .. label, range = 10 })
		V.flowers[id] = { head = head, petals = petals, light = light, particles = particles, color = flowerColor }
	end

	makeFlower(FLOWER_IDS[1], -20, 0, -8, Color3.fromRGB(255, 190, 206), "Pink Flower")
	makeFlower(FLOWER_IDS[2], 16, 0, -18, Color3.fromRGB(255, 226, 150), "Sunny Flower")
	-- Floating island (reachable by jumping from the step stone)
	local island = b.cyl({ Size = Vector3.new(9.5, 1.2, 9.5), Position = Vector3.new(22, 2.0, -16), Color = Color3.fromRGB(214, 204, 240) })
	b.cyl({ Size = Vector3.new(8.6, 0.35, 8.6), Position = Vector3.new(22, 2.72, -16), Color = Color3.fromRGB(186, 228, 184), CanCollide = false })
	b.addBobber(island, 0.12, 0.9, 0.4)
	b.part({ Size = Vector3.new(4.4, 1.4, 4.4), Position = Vector3.new(13.5, 0.7, -11), Color = Color3.fromRGB(214, 204, 240) })
	makeFlower(FLOWER_IDS[3], 22, 2.9, -16, Color3.fromRGB(176, 214, 255), "Sky Flower")

	-- The watering can
	local canBody = b.cyl({ Name = "WateringCan", Size = Vector3.new(1.5, 1.8, 1.5), Position = Vector3.new(-8, 1.2, 19), Color = Color3.fromRGB(150, 220, 240) })
	local canSpout = b.cyl({ Size = Vector3.new(0.45, 1.5, 0.45), Position = Vector3.new(-6.8, 1.7, 19), Rotation = Vector3.new(0, 0, -52), Color = Color3.fromRGB(150, 220, 240), CanCollide = false })
	local canHandle = b.ball({ Diameter = 0.95, Position = Vector3.new(-9.0, 1.6, 19), Color = Color3.fromRGB(120, 200, 226), CanCollide = false })
	V.canParts = { canBody, canSpout, canHandle }
	b.add(CAN_ID, canBody, { kind = "Can", prompt = "Pick up the Watering Can", range = 9 })
	local canTag = b.part({ Size = Vector3.new(0.3, 3.2, 0.3), Position = Vector3.new(-8, 2.8, 19), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	local canSign = b.part({ Size = Vector3.new(5.2, 1.1, 0.25), Position = Vector3.new(-8, 4.8, 19), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(canSign, Enum.NormalId.Back, "WATERING CAN", { CanvasSize = Vector2.new(520, 110), MaxTextSize = 64 })
	V.canParts = { canBody, canSpout, canHandle, canTag, canSign }

	-- Ground details: grass tufts, stones, small flowers
	for _, pos in ipairs({
		Vector3.new(-28, 0.4, 20), Vector3.new(-30, 0.4, -20), Vector3.new(28, 0.4, 20),
		Vector3.new(30, 0.4, -4), Vector3.new(-10, 0.4, -24), Vector3.new(8, 0.4, -26),
		Vector3.new(4, 0.4, 10), Vector3.new(-26, 0.4, 0),
	}) do
		b.ball({ Diameter = 1.2, Position = pos, Color = Color3.fromRGB(158, 214, 172), CanCollide = false })
		b.ball({ Diameter = 0.7, Position = pos + Vector3.new(0.7, 0.2, 0.2), Color = Color3.fromRGB(255, 214, 230), CanCollide = false })
	end
	b.ball({ Diameter = 2.2, Position = Vector3.new(30, 0.8, 26), Color = Color3.fromRGB(214, 224, 236) })
	b.ball({ Diameter = 1.5, Position = Vector3.new(28.4, 0.5, 24.6), Color = Color3.fromRGB(230, 236, 244) })

	-- Hidden collectible: Star Seed (inside a leafy bush on the floating step area)
	b.ball({ Diameter = 3.2, Position = Vector3.new(-31, 1.3, 28), Color = Color3.fromRGB(140, 200, 160) })
	b.ball({ Diameter = 2.4, Position = Vector3.new(-29.4, 1.0, 29.4), Color = Color3.fromRGB(160, 214, 172) })
	local seed = b.ball({
		Name = "HiddenSeed",
		Diameter = 0.8,
		Position = Vector3.new(-32, 2.4, 26.6),
		Color = Color3.fromRGB(255, 236, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(seed, { Color = Color3.fromRGB(255, 236, 150), Brightness = 0.9, Range = 9 })
	b.add(HIDDEN_ID, seed, { kind = "Hidden", prompt = "Collect Star Seed", range = 9 })

	RoomBuilder.addExit(b, 14, 0, 28.5)
	RoomBuilder.addHint(b, -14, 0, 27)
	b.setSpawn(0, 26)
end

function Room.start(ctx)
	ctx.session.data.hasCan = false
	ctx.session.data.watered = {}
	resetVisuals(ctx)
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	data.watered = data.watered or {}
	local id = entry.id

	if id == CAN_ID then
		if data.hasCan then
			return
		end
		data.hasCan = true
		ctx.setDisabled(CAN_ID, true)
		for _, part in ipairs(V.canParts) do
			part.Transparency = 1
		end
		ctx.sound("collect")
		ctx.toast("You picked up the watering can. Water the 3 special flowers!", "hint")
		return
	end

	if data.watered[id] then
		return
	end
	local isFlower = false
	for _, flowerId in ipairs(FLOWER_IDS) do
		if flowerId == id then
			isFlower = true
			break
		end
	end
	if not isFlower then
		return
	end

	if not data.hasCan then
		ctx.toast("Find the watering can first. It is near the entrance.", "hint")
		ctx.sound("ui_close")
		return
	end

	data.watered[id] = true
	setFlowerBloomed(id, true)
	ctx.setDisabled(id, true)
	ctx.sound("puzzle_success")
	ctx.toast("The flower blooms!")

	local count = 0
	for _ in pairs(data.watered) do
		count = count + 1
	end
	ctx.setProgress(count)
	if count >= #FLOWER_IDS then
		ctx.complete()
	end
end

function Room.onLeave(ctx)
	resetVisuals(ctx)
end

return Room
