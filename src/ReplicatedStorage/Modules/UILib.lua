--[[
	UILib
	Small helpers that build the cozy EVERROOM interface in code.
	All screens use these helpers so the look stays consistent:
	rounded panels, navy text, pastel fills, soft gold / cyan accents.
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local UIConfig = require(Modules:WaitForChild("UIConfig"))
local ClientState = require(Modules:WaitForChild("ClientState"))

local UILib = {}
local P = UIConfig.Palette
local F = UIConfig.Fonts
UILib.Palette = P
UILib.Fonts = F

-- Create an instance, set properties, then attach children.
function UILib.new(className, props, children)
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			if child then
				child.Parent = inst
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UILib.corner(inst, radius)
	return UILib.new("UICorner", {
		CornerRadius = radius or UIConfig.Corner.Medium,
		Parent = inst,
	})
end

function UILib.stroke(inst, color, thickness, transparency)
	return UILib.new("UIStroke", {
		Color = color or P.Navy,
		Thickness = thickness or 2,
		Transparency = transparency == nil and UIConfig.PanelStrokeTransparency or transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = inst,
	})
end

function UILib.gradient(inst, colorA, colorB, rotation)
	local sequence = NumberSequence.new({
		NumberSequenceKeypoint.new(0, colorA or P.Panel),
		NumberSequenceKeypoint.new(1, colorB or P.PanelSoft),
	})
	return UILib.new("UIGradient", {
		Color = sequence,
		Rotation = rotation or 90,
		Parent = inst,
	})
end

function UILib.padding(inst, all, top, bottom, left, right)
	local t = top or all or 0
	local b = bottom or all or 0
	local l = left or all or 0
	local r = right or all or 0
	return UILib.new("UIPadding", {
		PaddingTop = UDim.new(0, t),
		PaddingBottom = UDim.new(0, b),
		PaddingLeft = UDim.new(0, l),
		PaddingRight = UDim.new(0, r),
		Parent = inst,
	})
end

-- Keys used by UILib helpers that are not Roblox instance properties.
local CUSTOM_KEYS = {
	Radius = true,
	StrokeColor = true,
	StrokeThickness = true,
	HoverColor = true,
	DisableStroke = true,
}

-- Soft drop-like border: a rounded Frame with a light fill and subtle stroke.
function UILib.panel(props)
	local base = {
		BackgroundColor3 = P.Panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}
	for key, value in pairs(props or {}) do
		if not CUSTOM_KEYS[key] then
			base[key] = value
		end
	end
	local frame = UILib.new("Frame", base)
	UILib.corner(frame, props and props.Radius or UIConfig.Corner.Large)
	UILib.stroke(frame, props and props.StrokeColor or P.Navy, props and props.StrokeThickness or 3, 0.78)
	return frame
end

function UILib.label(props)
	local base = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = F.Body,
		TextColor3 = P.Navy,
		TextSize = 20,
		Text = "",
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = false,
	}
	for key, value in pairs(props or {}) do
		base[key] = value
	end
	return UILib.new("TextLabel", base)
end

-- Button with gentle hover and press feedback plus a click sound.
function UILib.button(props, onClick, silent)
	local base = {
		BackgroundColor3 = P.PanelSoft,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = F.Bold,
		TextColor3 = P.Navy,
		TextSize = 22,
		Text = "",
	}
	local hoverColor = nil
	for key, value in pairs(props or {}) do
		if key == "HoverColor" then
			hoverColor = value
		elseif not CUSTOM_KEYS[key] then
			base[key] = value
		end
	end
	local button = UILib.new("TextButton", base)
	UILib.corner(button, props and props.Radius or UIConfig.Corner.Medium)
	if props and props.DisableStroke ~= true then
		UILib.stroke(button, props and props.StrokeColor or P.Navy, 2.5, 0.8)
	end
	local idleColor = base.BackgroundColor3
	local hover = hoverColor or idleColor:Lerp(Color3.new(1, 1, 1), 0.18)

	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = hover
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = idleColor
	end)
	button.MouseButton1Down:Connect(function()
		button.BackgroundColor3 = idleColor:Lerp(P.Gold, 0.35)
	end)
	button.MouseButton1Up:Connect(function()
		button.BackgroundColor3 = hover
	end)
	button.Activated:Connect(function()
		if not silent then
			ClientState.playSound("ui_click")
		end
		if onClick then
			onClick(button)
		end
	end)
	return button
end

function UILib.tween(inst, time, goals)
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(inst, info, goals)
	tween:Play()
	return tween
end

-- Smoothly pop an element in (used for reveals and cards).
function UILib.popIn(inst, time)
	time = time or 0.35
	inst.Visible = true
	local scale = inst:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = UILib.new("UIScale", { Scale = 1, Parent = inst })
		scale:SetAttribute("BaseScale", 1)
	end
	-- Respect the responsive scale (if any) as the final size.
	local baseScale = scale:GetAttribute("BaseScale")
	if type(baseScale) ~= "number" then
		baseScale = scale.Scale
		if baseScale <= 0 then
			baseScale = 1
		end
		scale:SetAttribute("BaseScale", baseScale)
	end
	if ClientState.Settings.ReduceMotion then
		scale.Scale = baseScale
		return
	end
	scale.Scale = baseScale * 0.7
	UILib.tween(scale, time, { Scale = baseScale })
end

-- Full-screen dim backdrop that blocks clicks to what is behind it.
function UILib.backdrop(parent, transparency, zIndex)
	return UILib.new("Frame", {
		Name = "Backdrop",
		Parent = parent,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.Overlay,
		BackgroundTransparency = transparency or 0.45,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = zIndex or 20,
		Active = true,
	})
end

-- Scale a panel or container to fit small screens (phones, small windows).
function UILib.addResponsiveScale(container)
	local scale = container:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = UILib.new("UIScale", { Scale = 1, Parent = container })
	end
	local function update()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local vp = camera.ViewportSize
		local factor = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1.1)
		scale:SetAttribute("BaseScale", factor)
		scale.Scale = factor
	end
	update()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
		end
	end)
	return scale
end

-- Simple draggable slider used by the Settings screen.
-- opts: { Label, Min, Max, Value, Step, Format, Parent, LayoutOrder }
function UILib.slider(opts, onChange)
	opts = opts or {}
	local minV = opts.Min or 0
	local maxV = opts.Max or 1
	local step = opts.Step or 0
	local format = opts.Format or function(v)
		return string.format("%d%%", math.floor(v * 100 + 0.5))
	end

	local holder = UILib.new("Frame", {
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundTransparency = 1,
		LayoutOrder = opts.LayoutOrder or 0,
		Parent = opts.Parent,
	})
	local nameLabel = UILib.label({
		Text = opts.Label or "Setting",
		Font = F.Bold,
		TextSize = 20,
		Size = UDim2.new(0.7, 0, 0, 24),
		Position = UDim2.fromOffset(0, 0),
		Parent = holder,
	})
	local valueLabel = UILib.label({
		Text = "",
		Font = F.Body,
		TextSize = 18,
		TextColor3 = P.NavySoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(0.3, 0, 0, 24),
		Position = UDim2.new(0.7, 0, 0, 0),
		Parent = holder,
	})

	local track = UILib.new("Frame", {
		BackgroundColor3 = P.BlueSoft,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 0, 40),
		Parent = holder,
	})
	UILib.corner(track, UIConfig.Corner.Pill)
	UILib.stroke(track, P.Navy, 2, 0.8)

	local fill = UILib.new("Frame", {
		BackgroundColor3 = P.Cyan,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
		Parent = track,
	})
	UILib.corner(fill, UIConfig.Corner.Pill)

	local knob = UILib.new("Frame", {
		BackgroundColor3 = P.White,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, 0, 0.5, 0),
		ZIndex = 3,
		Parent = track,
	})
	UILib.corner(knob, UIConfig.Corner.Pill)
	UILib.stroke(knob, P.Navy, 2.5, 0.4)

	local value = opts.Value or minV
	local dragging = false

	local function apply(nextValue, fire)
		nextValue = math.clamp(nextValue, minV, maxV)
		if step > 0 then
			nextValue = minV + math.floor((nextValue - minV) / step + 0.5) * step
			nextValue = math.clamp(nextValue, minV, maxV)
		end
		value = nextValue
		local alpha = (value - minV) / (maxV - minV)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = format(value)
		if fire and onChange then
			onChange(value)
		end
	end

	local function fromX(x)
		local absX = track.AbsolutePosition.X
		local width = math.max(track.AbsoluteSize.X, 1)
		apply(minV + ((x - absX) / width) * (maxV - minV), true)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
		end
	end)
	track.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end)
	track.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	apply(value, false)
	return holder, valueLabel
end

-- Format a number with thousands separators (e.g. 1,250).
function UILib.comma(number)
	local text = tostring(math.floor(number))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

return UILib
