--[[
	ROOM 8 — TINY TRAIN STATION
	Theme : small dreamy railway station
	Task  : set three track switches (A RIGHT, B LEFT, C RIGHT) and send
	        the little train to its destination station
	Uses  : SpatialSystem (switch states + route validation)

	World layout (x east, z south):
		S (-30, 0) -- J1 (-14, 0) --[A LEFT]--> DEAD1 (8, 0)
		                  |
		            [A RIGHT]
		                  v
		            J2 (-14, 14) --[B RIGHT]--> DEAD2 (-14, 27)
		                  |
		           [B LEFT] (east)
		                  v
		            J3 (6, 14) --[C LEFT]--> DEAD3 (29, 14)
		                  |
		           [C RIGHT] (north)
		                  v
		            DESTINATION (6, 2)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpatialSystem = require(Modules:WaitForChild("Systems"):WaitForChild("SpatialSystem"))
local RoomBuilder = require(script.Parent.Parent:WaitForChild("RoomBuilder"))
local PartKit = require(script.Parent.Parent:WaitForChild("PartKit"))

local Room = {}

local SWITCH_IDS = {
	A = "tiny_train_station_switch_A",
	B = "tiny_train_station_switch_B",
	C = "tiny_train_station_switch_C",
}
local START_ID = "tiny_train_station_start"
local HIDDEN_ID = "golden_ticket"

-- Route points (floor level)
local P_S = Vector3.new(-30, 0, 0)
local P_J1 = Vector3.new(-14, 0, 0)
local P_J2 = Vector3.new(-14, 0, 14)
local P_J3 = Vector3.new(6, 0, 14)
local P_D = Vector3.new(6, 0, 2)
local P_D1 = Vector3.new(8, 0, 0)
local P_D2 = Vector3.new(-14, 0, 27)
local P_D3 = Vector3.new(29, 0, 14)

local TRAIN_SPEED = 13
local RETURN_SPEED = 26

local COLORS = {
	idle = Color3.fromRGB(170, 168, 190),
	right = Color3.fromRGB(255, 170, 190),
	left = Color3.fromRGB(150, 212, 244),
	arrowOn = Color3.fromRGB(255, 224, 150),
	arrowOff = Color3.fromRGB(150, 150, 170),
}

local V = {
	origin = Vector3.zero,
	switches = {}, -- [key] = { lever, knob, basePos, label, markers = {left, right} }
	trainParts = {}, -- { part, offset }
	trainStartCF = nil,
	smoke = nil,
	arrivalLights = {},
	mystery = nil,
	active = nil, -- { ctx, spatial, moving }
}

local function setSwitchVisual(key, value)
	local sw = V.switches[key]
	if not sw then
		return
	end
	-- value == true means RIGHT (lever tilts toward +X when viewed from the south).
	local tilt = value and -0.62 or 0.62
	sw.lever.CFrame = CFrame.new(sw.basePos) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, 1.3, 0)
	sw.knob.CFrame = CFrame.new(sw.basePos) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, 2.75, 0)
	sw.label.Text = "SWITCH " .. key .. "\n" .. (value and "RIGHT" or "LEFT")
	sw.knob.Color = value and COLORS.right or COLORS.left
	sw.label.TextColor3 = value and Color3.fromRGB(180, 70, 100) or Color3.fromRGB(44, 110, 150)
	-- Highlight the active branch arrow
	sw.markers.right.Color = value and COLORS.arrowOn or COLORS.arrowOff
	sw.markers.right.Material = value and Enum.Material.Neon or Enum.Material.SmoothPlastic
	sw.markers.left.Color = (not value) and COLORS.arrowOn or COLORS.arrowOff
	sw.markers.left.Material = (not value) and Enum.Material.Neon or Enum.Material.SmoothPlastic
end

local function setTrainCF(cf)
	for _, item in ipairs(V.trainParts) do
		item.part.CFrame = cf * item.offset
	end
end

local function resetTrain()
	if V.trainStartCF then
		setTrainCF(V.trainStartCF)
	end
end

local function resetVisuals(ctx)
	for key in pairs(SWITCH_IDS) do
		setSwitchVisual(key, false)
	end
	for _, id in pairs(SWITCH_IDS) do
		ctx.setDisabled(id, false)
	end
	ctx.setDisabled(START_ID, false)
	resetTrain()
	for _, light in ipairs(V.arrivalLights) do
		light.Material = Enum.Material.SmoothPlastic
		light.Color = Color3.fromRGB(190, 188, 200)
	end
	local hidden = ctx.entry(HIDDEN_ID)
	if hidden then
		hidden.part.Transparency = 0
		ctx.setDisabled(HIDDEN_ID, false)
	end
	RoomBuilder.syncHidden(ctx)
end

local function computePath(states)
	-- returns ordered waypoints and whether the destination station is reached
	local points = { P_S, P_J1 }
	if states.A == true then
		table.insert(points, P_J2)
		if states.B == false then
			table.insert(points, P_J3)
			if states.C == true then
				table.insert(points, P_D)
				return points, true
			end
			table.insert(points, P_D3)
			return points, false
		end
		table.insert(points, P_D2)
		return points, false
	end
	table.insert(points, P_D1)
	return points, false
end

local function matchesTarget(states)
	local count = 0
	if states.A == true then
		count = count + 1
	end
	if states.B == false then
		count = count + 1
	end
	if states.C == true then
		count = count + 1
	end
	return count
end

local function moveAlong(points, speed, isCancelled)
	for i = 2, #points do
		local a = points[i - 1]
		local b = points[i]
		local delta = b - a
		local length = delta.Magnitude
		if length > 0.01 then
			local dir = delta.Unit
			local duration = length / speed
			local started = os.clock()
			while true do
				local alpha = math.min((os.clock() - started) / duration, 1)
				local pos = a:Lerp(b, alpha)
				if dir.Magnitude > 0 then
					setTrainCF(V.origin * CFrame.lookAt(pos, pos + dir))
				end
				if isCancelled and isCancelled() then
					return
				end
				if alpha >= 1 then
					break
				end
				task.wait(0.03)
			end
		end
	end
end

-- Build a straight track (rails + sleepers) between two floor points.
local function buildTrack(b, a, c)
	local delta = c - a
	local length = delta.Magnitude
	if length < 0.5 then
		return
	end
	local alongX = math.abs(delta.X) > math.abs(delta.Z)
	local mid = (a + c) * 0.5
	local railColor = Color3.fromRGB(150, 156, 178)
	local sleeperColor = Color3.fromRGB(200, 170, 140)
	if alongX then
		b.part({ Size = Vector3.new(length, 0.22, 0.28), Position = Vector3.new(mid.X, 0.36, mid.Z - 0.85), Color = railColor, Material = Enum.Material.Metal, CanCollide = false })
		b.part({ Size = Vector3.new(length, 0.22, 0.28), Position = Vector3.new(mid.X, 0.36, mid.Z + 0.85), Color = railColor, Material = Enum.Material.Metal, CanCollide = false })
		local count = math.floor(length / 2.4)
		for i = 0, count do
			local t = count > 0 and i / count or 0.5
			local p = a:Lerp(c, t)
			b.part({ Size = Vector3.new(0.5, 0.18, 2.5), Position = Vector3.new(p.X, 0.16, p.Z), Color = sleeperColor, CanCollide = false })
		end
	else
		b.part({ Size = Vector3.new(0.28, 0.22, length), Position = Vector3.new(mid.X - 0.85, 0.36, mid.Z), Color = railColor, Material = Enum.Material.Metal, CanCollide = false })
		b.part({ Size = Vector3.new(0.28, 0.22, length), Position = Vector3.new(mid.X + 0.85, 0.36, mid.Z), Color = railColor, Material = Enum.Material.Metal, CanCollide = false })
		local count = math.floor(length / 2.4)
		for i = 0, count do
			local t = count > 0 and i / count or 0.5
			local p = a:Lerp(c, t)
			b.part({ Size = Vector3.new(2.5, 0.18, 0.5), Position = Vector3.new(p.X, 0.16, p.Z), Color = sleeperColor, CanCollide = false })
		end
	end
end

function Room.build(b)
	V.origin = b.origin
	RoomBuilder.shell(b, {
		width = 80,
		depth = 64,
		height = 12,
		wallColor = Color3.fromRGB(214, 232, 255),
		floorColor = Color3.fromRGB(250, 242, 226),
		trimColor = Color3.fromRGB(255, 190, 206),
		baseColor = Color3.fromRGB(226, 236, 252),
	})

	-- Pastel sky hills and clouds behind the walls for a dreamy look
	for _, pos in ipairs({
		Vector3.new(-30, 12, -26), Vector3.new(30, 12.6, -24), Vector3.new(0, 13.2, 20),
	}) do
		b.ball({ Diameter = 5, Position = pos, Color = Color3.fromRGB(255, 252, 255), Transparency = 0.25, CanCollide = false })
	end

	-- Tracks
	buildTrack(b, P_S, P_J1)
	buildTrack(b, P_J1, P_D1)
	buildTrack(b, P_J1, P_J2)
	buildTrack(b, P_J2, P_J3)
	buildTrack(b, P_J2, P_D2)
	buildTrack(b, P_J3, P_D)
	buildTrack(b, P_J3, P_D3)

	-- Dead-end buffers
	for _, pos in ipairs({ P_D1, P_D2, P_D3 }) do
		b.part({ Size = Vector3.new(2.6, 1.3, 2.6), Position = Vector3.new(pos.X, 0.75, pos.Z), Color = Color3.fromRGB(255, 180, 190) })
		b.ball({ Diameter = 0.8, Position = Vector3.new(pos.X, 1.7, pos.Z), Color = Color3.fromRGB(255, 230, 160), Material = Enum.Material.Neon, CanCollide = false })
	end

	-- Switch stands + arrow markers
	local function makeSwitch(key, position, leftMarkerPos, rightMarkerPos)
		local basePos = b.origin + Vector3.new(position.X, 1.3, position.Z)
		local base = b.part({ Size = Vector3.new(3.2, 1.3, 3.2), Position = Vector3.new(position.X, 0.65, position.Z), Color = Color3.fromRGB(255, 246, 232) })
		b.cyl({ Size = Vector3.new(1.1, 0.9, 1.1), Position = Vector3.new(position.X, 1.45, position.Z), Color = Color3.fromRGB(206, 218, 240) })
		local lever = b.part({ Size = Vector3.new(0.5, 2.6, 0.5), Position = Vector3.new(position.X, 2.6, position.Z), Color = Color3.fromRGB(150, 156, 190) })
		local knob = b.ball({ Diameter = 1.0, Position = Vector3.new(position.X, 4.0, position.Z), Color = COLORS.left, Material = Enum.Material.Neon, CanCollide = false })
		local sign = b.part({ Size = Vector3.new(4.8, 1.8, 0.3), Position = Vector3.new(position.X, 1.15, position.Z + 1.75), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
		local _, label = b.label(sign, Enum.NormalId.Back, "SWITCH " .. key .. "\nLEFT", {
			CanvasSize = Vector2.new(480, 180),
			TextColor = Color3.fromRGB(44, 110, 150),
			MaxTextSize = 68,
		})
		local leftMarker = b.part({ Size = Vector3.new(1.6, 0.2, 1.6), Position = leftMarkerPos, Rotation = Vector3.new(0, 45, 0), Color = COLORS.arrowOff, CanCollide = false })
		local rightMarker = b.part({ Size = Vector3.new(1.6, 0.2, 1.6), Position = rightMarkerPos, Rotation = Vector3.new(0, 45, 0), Color = COLORS.arrowOff, CanCollide = false })
		V.switches[key] = {
			lever = lever,
			knob = knob,
			basePos = basePos,
			label = label,
			markers = { left = leftMarker, right = rightMarker },
		}
		b.add(SWITCH_IDS[key], base, { kind = "Switch", prompt = "Flip Switch " .. key, range = 10 })
	end
	-- Switch A beside junction J1 (-14, 0): LEFT branch goes east, RIGHT branch goes south
	makeSwitch("A", Vector3.new(-18.4, 0, 3.6), Vector3.new(-9.2, 0.62, 0), Vector3.new(-14, 0.62, 5.2))
	-- Switch B beside junction J2 (-14, 14): LEFT branch goes east, RIGHT branch goes south
	makeSwitch("B", Vector3.new(-9.8, 0, 10.4), Vector3.new(-8.4, 0.62, 14), Vector3.new(-14, 0.62, 19.4))
	-- Switch C beside junction J3 (6, 14): RIGHT branch goes north to the station, LEFT branch goes east
	makeSwitch("C", Vector3.new(2.2, 0, 10.6), Vector3.new(11.4, 0.62, 14), Vector3.new(6, 0.62, 8.6))

	-- Start button near the start station
	b.part({ Size = Vector3.new(3.2, 1.4, 3.2), Position = Vector3.new(-28, 0.7, 6.5), Color = Color3.fromRGB(255, 246, 232) })
	local startOrb = b.ball({
		Name = START_ID,
		Diameter = 1.8,
		Position = Vector3.new(-28, 2.3, 6.5),
		Color = Color3.fromRGB(255, 214, 120),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(startOrb, { Color = Color3.fromRGB(255, 214, 120), Brightness = 1.2, Range = 14 })
	local startSign = b.part({ Size = Vector3.new(5.4, 1.4, 0.3), Position = Vector3.new(-28, 1.2, 8.4), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(startSign, Enum.NormalId.Back, "START TRAIN", { CanvasSize = Vector2.new(540, 140), MaxTextSize = 84 })
	b.add(START_ID, startOrb, { kind = "StartTrain", prompt = "Start the Little Train", range = 11 })

	-- Start shelter
	b.part({ Size = Vector3.new(11, 0.5, 9), Position = Vector3.new(-33, 5.6, 6), Color = Color3.fromRGB(255, 190, 206) })
	for _, offset in ipairs({ Vector3.new(-4.6, 0, -3.6), Vector3.new(4.6, 0, -3.6), Vector3.new(-4.6, 0, 3.6), Vector3.new(4.6, 0, 3.6) }) do
		b.cyl({ Size = Vector3.new(0.45, 5.6, 0.45), Position = Vector3.new(-33, 2.8, 6) + offset, Color = Color3.fromRGB(255, 246, 232) })
	end
	b.part({ Size = Vector3.new(6, 0.5, 1.8), Position = Vector3.new(-33, 1.3, 3.6), Color = Color3.fromRGB(211, 196, 255) })
	b.part({ Size = Vector3.new(6, 2.0, 0.4), Position = Vector3.new(-33, 2.4, 2.8), Color = Color3.fromRGB(211, 196, 255) })

	-- Destination station
	b.part({ Size = Vector3.new(7, 0.5, 14), Position = Vector3.new(11, 0.25, 4), Color = Color3.fromRGB(250, 236, 214) })
	b.part({ Size = Vector3.new(7, 6.4, 9), Position = Vector3.new(17.5, 3.2, 4), Color = Color3.fromRGB(255, 244, 232) })
	b.part({ Size = Vector3.new(8.2, 0.8, 10.2), Position = Vector3.new(17.5, 6.8, 4), Color = Color3.fromRGB(255, 190, 206) })
	b.part({ Size = Vector3.new(1.6, 3.4, 0.3), Position = Vector3.new(13.95, 1.7, 4), Color = Color3.fromRGB(186, 222, 255) })
	b.part({ Size = Vector3.new(0.3, 2.0, 2.6), Position = Vector3.new(13.9, 4.2, 6), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon })
	-- Station arch over the destination
	for _, bx in ipairs({ 3.4, 8.6 }) do
		b.cyl({ Size = Vector3.new(0.7, 7, 0.7), Position = Vector3.new(bx, 3.5, 2), Color = Color3.fromRGB(255, 214, 130) })
		local lamp = b.ball({ Diameter = 1.0, Position = Vector3.new(bx, 7.3, 2), Color = Color3.fromRGB(190, 188, 200), CanCollide = false })
		table.insert(V.arrivalLights, lamp)
	end
	b.part({ Size = Vector3.new(6.4, 0.8, 0.8), Position = Vector3.new(6, 6.9, 2), Color = Color3.fromRGB(255, 214, 130) })
	local destSign = b.part({ Size = Vector3.new(6.4, 1.6, 0.3), Position = Vector3.new(6, 8.2, 2.4), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.label(destSign, Enum.NormalId.Back, "HOME STATION", { CanvasSize = Vector2.new(640, 160), MaxTextSize = 92 })

	-- Route map board near the switches
	local mapBoard = b.part({ Size = Vector3.new(11, 3.2, 0.3), Position = Vector3.new(0, 5.0, 22), Color = Color3.fromRGB(255, 250, 240), CanCollide = false })
	b.part({ Size = Vector3.new(0.4, 3.6, 0.4), Position = Vector3.new(-4.6, 1.8, 22), Color = Color3.fromRGB(255, 214, 130) })
	b.part({ Size = Vector3.new(0.4, 3.6, 0.4), Position = Vector3.new(4.6, 1.8, 22), Color = Color3.fromRGB(255, 214, 130) })
	b.label(mapBoard, Enum.NormalId.Back, "ROUTE MAP\nA RIGHT  ·  B LEFT  ·  C RIGHT", {
		CanvasSize = Vector2.new(1100, 300),
		TextColor = Color3.fromRGB(38, 42, 74),
		MaxTextSize = 74,
	})

	-- The little train (parts stored as offsets from the train centre)
	V.trainStartCF = b.origin * CFrame.lookAt(P_S, P_S + Vector3.new(1, 0, 0))
	local startCF = V.trainStartCF
	local function addTrainPart(size, localCF, color, material, shape)
		local worldCF = startCF * localCF
		local part = PartKit.part({
			Size = size,
			CFrame = worldCF,
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
			CanCollide = false,
			Shape = shape,
			Parent = b.root,
		})
		table.insert(V.trainParts, { part = part, offset = localCF })
		return part
	end
	addTrainPart(Vector3.new(3.2, 2.0, 4.6), CFrame.new(0, 1.75, 0), Color3.fromRGB(255, 170, 160))
	addTrainPart(Vector3.new(2.8, 1.5, 1.9), CFrame.new(0, 3.3, 0.9), Color3.fromRGB(255, 196, 206))
	addTrainPart(Vector3.new(2.0, 0.7, 0.25), CFrame.new(0, 3.4, -0.08), Color3.fromRGB(255, 244, 210), Enum.Material.Neon)
	addTrainPart(Vector3.new(0.8, 1.3, 0.8), CFrame.new(0, 3.6, -1.5), Color3.fromRGB(255, 214, 130))
	addTrainPart(Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, 2.2, -2.4), Color3.fromRGB(255, 236, 170), Enum.Material.Neon, Enum.PartType.Ball)
	addTrainPart(Vector3.new(3.7, 0.35, 4.0), CFrame.new(0, 0.85, 0), Color3.fromRGB(140, 136, 180))
	-- Wheels (cylinders with axis along X)
	for _, wx in ipairs({ -1.75, 1.75 }) do
		for _, wz in ipairs({ -1.35, 1.35 }) do
			addTrainPart(Vector3.new(0.45, 1.1, 1.1), CFrame.new(wx, 0.85, wz), Color3.fromRGB(86, 86, 120), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end
	-- Headlamp light
	local lampPart = V.trainParts[5].part
	b.light(lampPart, { Color = Color3.fromRGB(255, 236, 170), Brightness = 1.2, Range = 12 })
	-- Chimney smoke emitter (off until the train moves)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Color = ColorSequence.new(Color3.fromRGB(255, 250, 255))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Speed = NumberRange.new(1, 2)
	smoke.Rate = 14
	smoke.Enabled = false
	smoke.Parent = V.trainParts[4].part
	V.smoke = smoke

	-- Hidden collectible: Golden Ticket (on a crate behind the start shelter)
	b.part({ Size = Vector3.new(3.2, 2, 3.2), Position = Vector3.new(-35.5, 1, -10), Color = Color3.fromRGB(232, 204, 170) })
	local ticket = b.part({
		Name = "HiddenTicket",
		Size = Vector3.new(1.5, 0.25, 0.9),
		Position = Vector3.new(-35.5, 2.15, -10),
		Rotation = Vector3.new(0, 20, 0),
		Color = Color3.fromRGB(255, 224, 150),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	b.light(ticket, { Color = Color3.fromRGB(255, 224, 150), Brightness = 0.9, Range = 9 })
	b.add(HIDDEN_ID, ticket, { kind = "Hidden", prompt = "Collect Golden Ticket", range = 9 })

	RoomBuilder.addExit(b, 14, 0, 28)
	RoomBuilder.addHint(b, -8, 0, 24)
	b.setSpawn(0, 26)
	resetTrain()
end

function Room.start(ctx)
	local data = ctx.session.data
	data.spatial = SpatialSystem.new({ A = false, B = false, C = false }, function(states)
		return states.A == true and states.B == false and states.C == true
	end)
	data.trainCancelled = false
	V.active = { ctx = ctx, moving = false }
	resetVisuals(ctx)
	ctx.setProgress(0)
	ctx.setObjectiveText(ctx.cfg.objective)
end

function Room.interact(ctx, entry)
	if ctx.session.finished then
		return
	end
	local data = ctx.session.data
	local active = V.active
	if not active or not data.spatial then
		return
	end
	local id = entry.id

	-- Switch interactions
	for key, switchId in pairs(SWITCH_IDS) do
		if id == switchId then
			if active.moving then
				ctx.toast("Wait for the little train to stop!", "hint")
				return
			end
			local value = data.spatial:toggle(key)
			setSwitchVisual(key, value)
			ctx.sound("interact")
			ctx.toast("Switch " .. key .. " is now " .. (value and "RIGHT" or "LEFT") .. ".")
			ctx.setProgress(matchesTarget(data.spatial.states))
			return
		end
	end

	-- Start lever
	if id == START_ID then
		if active.moving then
			return
		end
		active.moving = true
		ctx.sound("train_whistle")
		ctx.toast("Choo choo! Here comes the little train...")
		local path = computePath(data.spatial.states)
		local solved = data.spatial:isSolved()
		local isCancelled = function()
			return data.trainCancelled == true
		end
		task.spawn(function()
			if V.smoke then
				V.smoke.Enabled = true
			end
			moveAlong(path, TRAIN_SPEED, isCancelled)
			if V.smoke then
				V.smoke.Enabled = false
			end
			if isCancelled() then
				active.moving = false
				resetTrain()
				return
			end
			if solved then
				for _, light in ipairs(V.arrivalLights) do
					light.Material = Enum.Material.Neon
					light.Color = Color3.fromRGB(255, 236, 170)
				end
				ctx.sound("puzzle_success")
				active.moving = false
				if not ctx.session.finished then
					ctx.complete()
				end
			else
				ctx.sound("puzzle_fail")
				ctx.toast("Dead end! The little train rolls back. Check the switches and try again.", "hint")
				ctx.mistake()
				task.wait(0.6)
				local reversed = { table.unpack(path) }
				local back = {}
				for i = #reversed, 1, -1 do
					table.insert(back, reversed[i])
				end
				moveAlong(back, RETURN_SPEED, isCancelled)
				resetTrain()
				active.moving = false
			end
		end)
		return
	end
end

function Room.onLeave(ctx)
	local data = ctx.session.data
	data.trainCancelled = true
	if V.smoke then
		V.smoke.Enabled = false
	end
	if V.active then
		V.active.moving = false
	end
	V.active = nil
	resetTrain()
	for _, light in ipairs(V.arrivalLights) do
		light.Material = Enum.Material.SmoothPlastic
		light.Color = Color3.fromRGB(190, 188, 200)
	end
end

return Room
