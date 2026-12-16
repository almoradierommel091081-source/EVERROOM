--[[
	ROOM 2 — CLOUD KITCHEN
	Theme : dreamy pastel kitchen floating among clouds
	Task  : find three ingredients and place them in the recipe order
	Uses  : SequenceSystem (sequence puzzle logic)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SequenceSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SequenceSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))

local Room = {}

local ORDER = { "milk", "flour", "berry" }
local SLOT_IDS = { "cloud_kitchen_slot_1", "cloud_kitchen_slot_2", "cloud_kitchen_slot_3" }

local ING = {
	milk = {
		id = "cloud_kitchen_ing_milk",
		label = "Moonmilk",
		color = Color3.fromRGB(176, 222, 255),
	},
	flour = {
		id = "cloud_kitchen_ing_flour",
		label = "Flour",
		color = Color3.fromRGB(250, 236, 204),
	},
	berry = {
		id = "cloud_kitchen_ing_berry",
		label = "Berry",
		color = Color3.fromRGB(255, 156, 188),
	},
}

local V = { ingredients = {}, slotMarkers = {} }

local function resetPuzzle(ctx)
	local data = ctx.session.data
	data.held = nil
	data.placed = {}
	data.sequence = SequenceSystem.new(ORDER)
	ctx.setProgress(0)
	for key, ing in pairs(V.ingredients) do
		ing.selected.Enabled = false
		ing.nameLabel.Enabled = true
		for _, part in ipairs(ing.parts) do
			part.Transparency = 0
		end
		ctx.setDisabled(ing.id, false)
	end
	for i, slotId in ipairs(SLOT_IDS) do
		V.slotMarkers[i].Transparency = 1
		V.slotMarkers[i].Material = Enum.Material.SmoothPlastic
		ctx.setPrompt(slotId, "Place Ingredient Here")
	end
	local hidden = ctx.entry(ctx.cfg.hiddenId)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(ctx.cfg.hiddenId, false)
	end
	RoomBuilder.syncHidden(ctx)
end

local function countPlaced(data)
	local count = 0
	for _ in pairs(data.placed or {}) do
		count = count + 1
	end
	return count
end

function Room.build(b)
	RoomBuilder.shell(b, {
		width = 64,
		depth = 58,
		height = 12,
		wallColor = Color3.fromRGB(255, 236, 242),
		floorColor = Color3.fromRGB(255, 248, 236),
		trimColor = Color3.fromRGB(255, 204, 220),
		baseColor = Color3.fromRGB(236, 240, 255),
	})

	-- Recipe board on the north wall
	local board = b.part({
		Size = Vector3.new(27, 4.8, 0.4),
		Position = Vector3.new(0, 8.6, -28.4),
		Color = Color3.fromRGB(186, 220, 252),
		CanCollide = false,
	})
	b.label(board, Enum.NormalId.Back, "TODAY'S RECIPE\n1  Moonmilk     2  Flour     3  Berry", {
		CanvasSize = Vector2.new(1080, 300),
		MaxTextSize = 76,
	})
	-- Colored recipe swatches (1 blue, 2 cream, 3 pink)
	local swatches = {
		{ x = -7, color = Color3.fromRGB(176, 222, 255), text = "1" },
		{ x = 0, color = Color3.fromRGB(250, 236, 204), text = "2" },
		{ x = 7, color = Color3.fromRGB(255, 156, 188), text = "3" },
	}
	for _, swatch in ipairs(swatches) do
		local part = b.part({
			Size = Vector3.new(3.6, 1.6, 0.35),
			Position = Vector3.new(swatch.x, 5.4, -28.1),
			Color = swatch.color,
			CanCollide = false,
		})
		b.label(part, Enum.NormalId.Back, swatch.text, {
			CanvasSize = Vector2.new(200, 100),
			MaxTextSize = 90,
		})
	end

	-- Stove
	b.part({ Size = Vector3.new(10, 6, 5), Position = Vector3.new(-21, 3, -20), Color = Color3.fromRGB(176, 214, 250) })
	b.part({ Size = Vector3.new(5.6, 3.4, 0.3), Position = Vector3.new(-21, 2.4, -17.4), Color = Color3.fromRGB(255, 246, 232) })
	b.part({ Size = Vector3.new(3.6, 2.0, 0.2), Position = Vector3.new(-21, 2.4, -17.15), Color = Color3.fromRGB(255, 196, 150), Material = Enum.Material.Neon })
	b.cyl({ Size = Vector3.new(2.2, 0.25, 2.2), Position = Vector3.new(-23.2, 6.15, -20), Color = Color3.fromRGB(90, 96, 140) })
	b.cyl({ Size = Vector3.new(2.2, 0.25, 2.2), Position = Vector3.new(-18.8, 6.15, -20), Color = Color3.fromRGB(90, 96, 140) })
	b.cyl({ Size = Vector3.new(2.2, 1.4, 2.2), Position = Vector3.new(-23.2, 6.95, -20), Color = Color3.fromRGB(255, 214, 150) })
	b.cyl({ Size = Vector3.new(2.0, 1.2, 2.0), Position = Vector3.new(-18.8, 6.85, -20), Color = Color3.fromRGB(255, 250, 240) })

	-- Fridge
	b.part({ Size = Vector3.new(7, 11, 4.4), Position = Vector3.new(23, 5.5, -25), Color = Color3.fromRGB(190, 236, 214) })
	b.part({ Size = Vector3.new(0.4, 2.4, 0.4), Position = Vector3.new(20.4, 6.4, -22.75), Color = Color3.fromRGB(255, 250, 240) })
	b.part({ Size = Vector3.new(6.6, 0.25, 0.2), Position = Vector3.new(23, 7.2, -22.78), Color = Color3.fromRGB(150, 210, 190) })

	-- Center island with three bowls (slots)
	b.part({ Size = Vector3.new(17, 3.2, 7.6), Position = Vector3.new(0, 1.6, 0), Color = Color3.fromRGB(255, 246, 232) })
	b.part({ Size = Vector3.new(18, 0.4, 8.6), Position = Vector3.new(0, 3.4, 0), Color = Color3.fromRGB(255, 214, 226) })
	for i, localX in ipairs({ -5.4, 0, 5.4 }) do
		local bowl = b.cyl({
			Name = "Bowl" .. i,
			Size = Vector3.new(2.8, 0.8, 2.8),
			Position = Vector3.new(localX, 4.0, 0),
			Color = Color3.fromRGB(255, 250, 240),
		})
		b.add(SLOT_IDS[i], bowl, { kind = "Slot", prompt = "Place Ingredient Here", range = 9 })
		local marker = b.ball({
			Diameter = 1.2,
			Position = Vector3.new(localX, 4.7, 0),
			Color = Color3.fromRGB(255, 244, 220),
			Transparency = 1,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		V.slotMarkers[i] = marker
		-- bowl number plaque
		local plaque = b.part({
			Size = Vector3.new(1.4, 0.9, 0.2),
			Position = Vector3.new(localX, 3.9, 4.35),
			Color = Color3.fromRGB(255, 250, 240),
			CanCollide = false,
		})
		b.label(plaque, Enum.NormalId.Back, tostring(i), { CanvasSize = Vector2.new(140, 100), MaxTextSize = 86 })
	end

	-- Three little ingredient tables
	local function makeTable(x, z)
		b.cyl({ Size = Vector3.new(0.9, 2.8, 0.9), Position = Vector3.new(x, 1.4, z), Color = Color3.fromRGB(255, 226, 232) })
		b.cyl({ Size = Vector3.new(5.2, 0.4, 5.2), Position = Vector3.new(x, 2.95, z), Color = Color3.fromRGB(255, 250, 240) })
	end
	makeTable(-19, 9)
	makeTable(0, 12)
	makeTable(19, 9)

	local function registerIngredient(key, parts, mainPart, label)
		local info = ING[key]
		local _, nameLabel = b.billboard(mainPart, info.label, {
			Size = UDim2.fromOffset(190, 52),
			Offset = Vector3.new(0, 2.3, 0),
			MaxDistance = 40,
			BackgroundColor = Color3.fromRGB(255, 250, 240),
			BackgroundTransparency = 0.15,
			MaxTextSize = 40,
		})
		local selectedGui, selectedLabel = b.billboard(mainPart, "SELECTED", {
			Name = "Selected",
			Size = UDim2.fromOffset(170, 46),
			Offset = Vector3.new(0, 3.2, 0),
			MaxDistance = 40,
			BackgroundColor = Color3.fromRGB(255, 216, 130),
			BackgroundTransparency = 0.05,
			MaxTextSize = 36,
		})
		selectedGui.Enabled = false
		b.add(info.id, mainPart, { kind = "Ingredient", prompt = "Pick up " .. label, range = 9 })
		b.addBobber(mainPart, 0.12, 2.0, mainPart.Position.X)
		V.ingredients[key] = {
			id = info.id,
			label = info.label,
			color = info.color,
			parts = parts,
			nameLabel = nameLabel,
			selected = selectedGui,
			selectedLabel = selectedLabel,
		}
	end

	-- Moonmilk (blue bottle)
	local milkBody = b.cyl({ Size = Vector3.new(1.3, 2.0, 1.3), Position = Vector3.new(-19, 4.2, 9), Color = Color3.fromRGB(196, 230, 255) })
	local milkCap = b.ball({ Diameter = 0.8, Position = Vector3.new(-19, 5.4, 9), Color = Color3.fromRGB(140, 190, 240), CanCollide = false })
	registerIngredient("milk", { milkBody, milkCap }, milkBody, "Moonmilk")

	-- Flour (cream sack)
	local flourSack = b.ball({ Diameter = 2.2, Position = Vector3.new(0, 4.2, 12), Color = Color3.fromRGB(250, 240, 214) })
	local flourTie = b.ball({ Diameter = 0.7, Position = Vector3.new(0, 5.35, 12), Color = Color3.fromRGB(230, 200, 160), CanCollide = false })
	registerIngredient("flour", { flourSack, flourTie }, flourSack, "Flour")

	-- Berry (pink with a leaf)
	local berry = b.ball({ Diameter = 2.0, Position = Vector3.new(19, 4.2, 9), Color = Color3.fromRGB(255, 150, 182) })
	local berryLeaf = b.ball({ Diameter = 0.7, Position = Vector3.new(19.3, 5.3, 9), Color = Color3.fromRGB(150, 214, 160), CanCollide = false })
	registerIngredient("berry", { berry, berryLeaf }, berry, "Berry")

	-- Floating clouds around the room
	for _, pos in ipairs({
		Vector3.new(-26, 9.4, -24), Vector3.new(26, 10.0, 14), Vector3.new(-28, 9.8, 16),
		Vector3.new(10, 10.6, -10), Vector3.new(28, 9.2, -6),
	}) do
		b.ball({ Diameter = 4.4, Position = pos, Color = Color3.fromRGB(255, 252, 255), Transparency = 0.25, CanCollide = false })
		b.ball({ Diameter = 3.0, Position = pos + Vector3.new(2.2, -0.4, 0.6), Color = Color3.fromRGB(255, 252, 255), Transparency = 0.25, CanCollide = false })
	end

	-- Hidden collectible: Sugar Spoon (tucked behind the fridge)
	local spoon = b.cyl({
		Name = "HiddenSpoon",
		Size = Vector3.new(0.3, 2.6, 0.3),
		Position = Vector3.new(27.6, 1.4, -27.4),
		Rotation = Vector3.new(0, 0, 28),
		Color = Color3.fromRGB(255, 224, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.ball({ Diameter = 0.9, Position = Vector3.new(27.0, 2.5, -27.4), Color = Color3.fromRGB(255, 224, 150), Material = Enum.Material.Neon, CanCollide = false })
	b.light(spoon, { Color = Color3.fromRGB(255, 224, 150), Brightness = 0.9, Range = 9 })
	b.add("sugar_spoon", spoon, { kind = "Hidden", prompt = "Collect Sugar Spoon", range = 9 })

	RoomBuilder.addExit(b, 14, 0, 28)
	RoomBuilder.addHint(b, -14, 0, 26)
	b.setSpawn(0, 25)
end

function Room.start(ctx)
	resetPuzzle(ctx)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	data.placed = data.placed or {}
	local id = entry.id

	-- Pick up / select an ingredient
	for key, ing in pairs(V.ingredients) do
		if ing.id == id then
			for _, placedKey in pairs(data.placed) do
				if placedKey == key then
					return
				end
			end
			data.held = key
			for otherKey, other in pairs(V.ingredients) do
				other.selected.Enabled = (otherKey == key)
			end
			ctx.sound("interact")
			ctx.toast("Selected " .. ing.label .. ". Now choose a bowl (1, 2 or 3).", "hint")
			return
		end
	end

	-- Place into or take back from a bowl
	for i, slotId in ipairs(SLOT_IDS) do
		if id == slotId then
			if data.placed[i] then
				local key = data.placed[i]
				data.placed[i] = nil
				local ing = V.ingredients[key]
				for _, part in ipairs(ing.parts) do
					part.Transparency = 0
				end
				ing.nameLabel.Enabled = true
				ing.selected.Enabled = false
				ctx.setDisabled(ing.id, false)
				V.slotMarkers[i].Transparency = 1
				V.slotMarkers[i].Material = Enum.Material.SmoothPlastic
				ctx.setPrompt(slotId, "Place Ingredient Here")
				ctx.sound("ui_close")
				-- Rebuild the sequence input from what is still on the bowls.
				local rebuilt = SequenceSystem.new(ORDER)
				for slotIndex = 1, 3 do
					if data.placed[slotIndex] then
						rebuilt:push(data.placed[slotIndex])
					end
				end
				data.sequence = rebuilt
				ctx.setProgress(countPlaced(data))
				return
			end
			if not data.held then
				ctx.toast("Pick up an ingredient first.", "hint")
				ctx.sound("ui_close")
				return
			end

			local key = data.held
			local ing = V.ingredients[key]
			data.held = nil
			ing.selected.Enabled = false
			ing.nameLabel.Enabled = false
			for _, part in ipairs(ing.parts) do
				part.Transparency = 1
			end
			ctx.setDisabled(ing.id, true)
			V.slotMarkers[i].Transparency = 0
			V.slotMarkers[i].Color = ing.color
			V.slotMarkers[i].Material = Enum.Material.Neon
			ctx.setPrompt(slotId, "Take Ingredient Back")

			-- Validate with the reusable sequence system.
			data.placed[i] = key
			local result = data.sequence:push(key)
			if result == "wrong" then
				-- The sequence system reset its own input; mirror that in data.placed.
				ctx.mistake()
				ctx.sound("puzzle_fail")
				ctx.toast("That is not the recipe order. The ingredients fly back - try again!", "hint")
				task.wait(0.45)
				resetPuzzle(ctx)
				return
			end

			ctx.sound("collect")
			local count = countPlaced(data)
			ctx.setProgress(count)
			if result == "complete" then
				ctx.sound("puzzle_success")
				ctx.complete()
			end
			return
		end
	end
end

function Room.onLeave(ctx)
	ctx.session.data.held = nil
	-- Reset shared visuals so the kitchen is fresh for the next visit.
	resetPuzzle(ctx)
end

return Room
