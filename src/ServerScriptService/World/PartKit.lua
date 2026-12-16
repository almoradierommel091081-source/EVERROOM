--[[
	PartKit
	Small builders for Roblox-native parts, signs, lights and particles.
	Everything in EVERROOM is built from Roblox primitives by server code
	(no external models or meshes are required).

	All helpers accept:
		Position (Vector3) and Rotation (Vector3, degrees)  OR  CFrame
		Color, Material, Transparency, Size, Parent, Name, CanCollide, Anchored
]]

local PartKit = {}

local DEFAULT_MATERIAL = Enum.Material.SmoothPlastic

local function buildCFrame(props)
	if props.CFrame then
		return props.CFrame
	end
	local pos = props.Position or Vector3.zero
	local rot = props.Rotation
	if rot then
		return CFrame.new(pos) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
	end
	return CFrame.new(pos)
end

local function basePart(props, forceShape)
	props = props or {}
	local part = Instance.new("Part")
	part.Anchored = props.Anchored ~= false
	part.CanCollide = props.CanCollide ~= false
	part.CanTouch = props.CanTouch ~= false
	part.CanQuery = props.CanQuery ~= false
	part.CastShadow = props.CastShadow ~= false
	part.Material = props.Material or DEFAULT_MATERIAL
	part.Color = props.Color or Color3.fromRGB(255, 255, 255)
	part.Transparency = props.Transparency or 0
	part.Reflectance = props.Reflectance or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = props.Size or Vector3.new(4, 1, 4)
	if forceShape then
		part.Shape = forceShape
	elseif props.Shape then
		part.Shape = props.Shape
	end
	part.CFrame = buildCFrame(props)
	if props.Name then
		part.Name = props.Name
	end
	if props.Parent then
		part.Parent = props.Parent
	end
	return part
end

-- Basic block (box).
function PartKit.part(props)
	return basePart(props, nil)
end

-- Sphere. Use Size = Vector3.new(d, d, d) or Diameter = d.
function PartKit.ball(props)
	props = props or {}
	local localProps = {}
	for k, v in pairs(props) do
		localProps[k] = v
	end
	local d = props.Diameter or (props.Size and props.Size.X) or 2
	localProps.Size = Vector3.new(d, d, d)
	return basePart(localProps, Enum.PartType.Ball)
end

-- Upright cylinder. Size is given as (diameter, height, diameter).
function PartKit.cyl(props)
	props = props or {}
	local size = props.Size or Vector3.new(2, 2, 2)
	local localProps = {}
	for k, v in pairs(props) do
		localProps[k] = v
	end
	localProps.Size = Vector3.new(size.Y, size.X, size.Z)
	-- Roblox cylinders point along X. Rotate 90 degrees around Z so they stand upright.
	local base = buildCFrame(props)
	localProps.CFrame = base * CFrame.Angles(0, 0, math.rad(90))
	return basePart(localProps, Enum.PartType.Cylinder)
end

-- Wedge (ramps, roofs, petals).
function PartKit.wedge(props)
	return basePart(props or {}, Enum.PartType.Wedge)
end

-- PointLight child.
function PartKit.light(part, props)
	props = props or {}
	local light = Instance.new("PointLight")
	light.Name = props.Name or "Glow"
	light.Color = props.Color or Color3.fromRGB(255, 226, 170)
	light.Brightness = props.Brightness or 1.5
	light.Range = props.Range or 18
	light.Shadows = props.Shadows or false
	light.Parent = part
	return light
end

-- SurfaceGui text label on one face of a part.
-- opts: CanvasSize, TextColor, BackgroundColor, BackgroundTransparency, Font, PixelsPerStud, Name
function PartKit.surfaceLabel(part, face, text, opts)
	opts = opts or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = opts.Name or "Label"
	gui.Face = face
	gui.LightInfluence = opts.LightInfluence or 0
	gui.AlwaysOnTop = opts.AlwaysOnTop or false
	if opts.PixelsPerStud then
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = opts.PixelsPerStud
	else
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = opts.CanvasSize or Vector2.new(600, 300)
	end
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = opts.BackgroundTransparency or 1
	label.BackgroundColor3 = opts.BackgroundColor or Color3.fromRGB(255, 250, 242)
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Position = UDim2.new(0, 0, 0, 0)
	label.Font = opts.Font or Enum.Font.FredokaOne
	label.TextColor3 = opts.TextColor or Color3.fromRGB(38, 42, 74)
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui

	if (opts.BackgroundTransparency or 1) < 1 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 28)
		corner.Parent = label
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 24)
		padding.PaddingRight = UDim.new(0, 24)
		padding.PaddingTop = UDim.new(0, 16)
		padding.PaddingBottom = UDim.new(0, 16)
		padding.Parent = label
	end

	local textSize = Instance.new("UITextSizeConstraint")
	-- Roblox limits MaxTextSize to 1..100.
	textSize.MaxTextSize = math.clamp(opts.MaxTextSize or 96, 1, 100)
	textSize.MinTextSize = math.clamp(opts.MinTextSize or 8, 1, 100)
	textSize.Parent = label

	return gui, label
end

-- BillboardGui text floating above a part (used for Memory displays).
function PartKit.billboard(adornee, text, opts)
	opts = opts or {}
	local gui = Instance.new("BillboardGui")
	gui.Name = opts.Name or "Billboard"
	gui.Adornee = adornee
	gui.Size = opts.Size or UDim2.fromOffset(240, 64)
	gui.StudsOffset = opts.Offset or Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = opts.AlwaysOnTop or false
	gui.MaxDistance = opts.MaxDistance or 48
	gui.LightInfluence = 0
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = opts.BackgroundTransparency or 1
	label.BackgroundColor3 = opts.BackgroundColor or Color3.fromRGB(255, 250, 242)
	label.Font = opts.Font or Enum.Font.FredokaOne
	label.TextColor3 = opts.TextColor or Color3.fromRGB(38, 42, 74)
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui

	local textSize = Instance.new("UITextSizeConstraint")
	textSize.MaxTextSize = math.clamp(opts.MaxTextSize or 42, 1, 100)
	textSize.MinTextSize = 8
	textSize.Parent = label

	return gui, label
end

-- ParticleEmitter using Roblox built-in textures only.
function PartKit.particles(part, props)
	props = props or {}
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = props.Name or "Sparkles"
	local colors = props.Colors
	if colors and #colors > 0 then
		if #colors == 1 then
			emitter.Color = ColorSequence.new(colors[1])
		else
			local keys = {}
			for i, c in ipairs(colors) do
				keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c)
			end
			emitter.Color = ColorSequence.new(keys)
		end
	else
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 228, 160))
	end
	emitter.LightEmission = props.LightEmission or 0.85
	emitter.Size = props.Size or NumberSequence.new(0.25)
	emitter.Rate = props.Rate or 4
	emitter.Lifetime = props.Lifetime or NumberRange.new(0.8, 1.6)
	emitter.Speed = props.Speed or NumberRange.new(0.3, 0.9)
	emitter.SpreadAngle = props.SpreadAngle or Vector2.new(25, 25)
	emitter.Rotation = props.Rotation or NumberRange.new(0, 360)
	emitter.Texture = props.Texture or "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Transparency = props.Transparency or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Parent = part
	return emitter
end

-- Create a factory whose positions are offset by `origin` (used for rooms).
function PartKit.offsetFactory(origin)
	local factory = { origin = origin }
	function factory.part(props)
		local p = {}
		for k, v in pairs(props or {}) do
			p[k] = v
		end
		if p.Position then
			p.Position = p.Position + origin
		end
		if p.CFrame then
			p.CFrame = CFrame.new(origin) * p.CFrame
		end
		return PartKit.part(p)
	end
	function factory.ball(props)
		local p = {}
		for k, v in pairs(props or {}) do
			p[k] = v
		end
		if p.Position then
			p.Position = p.Position + origin
		end
		if p.CFrame then
			p.CFrame = CFrame.new(origin) * p.CFrame
		end
		return PartKit.ball(p)
	end
	function factory.cyl(props)
		local p = {}
		for k, v in pairs(props or {}) do
			p[k] = v
		end
		if p.Position then
			p.Position = p.Position + origin
		end
		if p.CFrame then
			p.CFrame = CFrame.new(origin) * p.CFrame
		end
		return PartKit.cyl(p)
	end
	function factory.wedge(props)
		local p = {}
		for k, v in pairs(props or {}) do
			p[k] = v
		end
		if p.Position then
			p.Position = p.Position + origin
		end
		if p.CFrame then
			p.CFrame = CFrame.new(origin) * p.CFrame
		end
		return PartKit.wedge(p)
	end
	return factory
end

return PartKit
