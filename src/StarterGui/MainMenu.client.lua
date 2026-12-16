--[[
	MainMenu
	The first screen on join: a cozy title card with
	Continue, Memories, Settings and Credits.
	The player is loaded straight into the building behind it.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local UIConfig = require(Modules:WaitForChild("UIConfig"))
local UILib = require(Modules:WaitForChild("UILib"))
local ClientState = require(Modules:WaitForChild("ClientState"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local P = UIConfig.Palette
local F = UIConfig.Fonts

local gui = Instance.new("ScreenGui")
gui.Name = "MainMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local backdrop = UILib.new("Frame", {
	Name = "Backdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(42, 46, 92),
	BorderSizePixel = 0,
	Active = true,
	Parent = gui,
})
UILib.gradient(backdrop, Color3.fromRGB(52, 58, 112), Color3.fromRGB(146, 132, 196), 120)

-- Soft decorative glow circles
for index, spec in ipairs({
	{ pos = UDim2.fromScale(0.12, 0.18), size = 260, color = P.Pink, trans = 0.72 },
	{ pos = UDim2.fromScale(0.84, 0.7), size = 320, color = P.Cyan, trans = 0.72 },
	{ pos = UDim2.fromScale(0.7, 0.12), size = 180, color = P.Gold, trans = 0.7 },
	{ pos = UDim2.fromScale(0.24, 0.85), size = 200, color = P.Lavender, trans = 0.7 },
}) do
	local orb = UILib.new("Frame", {
		Name = "Glow" .. index,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = spec.pos,
		Size = UDim2.fromOffset(spec.size, spec.size),
		BackgroundColor3 = spec.color,
		BackgroundTransparency = spec.trans,
		BorderSizePixel = 0,
		Parent = backdrop,
	})
	UILib.corner(orb, UIConfig.Corner.Pill)
end

local card = UILib.panel({
	Parent = backdrop,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(560, 600),
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
	StrokeColor = P.White,
})
UILib.addResponsiveScale(card)
card:SetAttribute("IgnoreInset", true)

UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 34),
	Size = UDim2.new(1, 0, 0, 84),
	Text = "EVERROOM",
	Font = F.Title,
	TextSize = 68,
	TextColor3 = P.Navy,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local tagline = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 118),
	Size = UDim2.new(1, 0, 0, 30),
	Text = "One door. A thousand little wonders.",
	Font = F.Body,
	TextSize = 21,
	TextColor3 = P.NavySoft,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local statusLabel = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 160),
	Size = UDim2.new(1, 0, 0, 26),
	Text = "Waking the building...",
	Font = F.Body,
	TextSize = 17,
	TextColor3 = P.NavySoft,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local buttonHolder = UILib.new("Frame", {
	Parent = card,
	Position = UDim2.fromOffset(60, 200),
	Size = UDim2.new(1, -120, 0, 340),
	BackgroundTransparency = 1,
})
UILib.new("UIListLayout", {
	Parent = buttonHolder,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 12),
})

local creditsBox = UILib.panel({
	Parent = card,
	Position = UDim2.fromOffset(40, 200),
	Size = UDim2.new(1, -80, 0, 340),
	BackgroundColor3 = P.PanelSoft,
	Visible = false,
})
local creditsText = UILib.label({
	Parent = creditsBox,
	Position = UDim2.fromOffset(20, 16),
	Size = UDim2.new(1, -40, 1, -72),
	Text = "EVERROOM — Chapter One\n\nA cozy first-person exploration adventure.\n\nDesign, code, world building and UI built for Roblox with Luau.\n\nAudio, game passes and developer products use placeholder IDs; see docs/ASSET_SETUP.md.\n\nThank you for visiting the building. Mallow says hello!",
	Font = F.Body,
	TextSize = 17,
	TextColor3 = P.Navy,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local function hideMenu()
	ClientState.playSound("ui_close")
	ClientState.setModal("main_menu", false)
	local tween = TweenService:Create(backdrop, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
	tween:Play()
	card.Visible = false
	tween.Completed:Wait()
	backdrop.Visible = false
	backdrop.BackgroundTransparency = 0
end

local function addMenuButton(text, color, order, onClick)
	return UILib.button({
		Parent = buttonHolder,
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = color,
		Text = text,
		TextSize = 24,
		Font = F.Title,
		LayoutOrder = order,
	}, onClick)
end

addMenuButton("Continue", P.Gold, 1, hideMenu)
addMenuButton("Memories", P.LavenderSoft, 2, function()
	ClientState.setScreen("memories", true)
end)
addMenuButton("Settings", P.BlueSoft, 3, function()
	ClientState.setScreen("settings", true)
end)
addMenuButton("Credits", P.PinkSoft, 4, function()
	creditsBox.Visible = not creditsBox.Visible
	if creditsBox.Visible then
		buttonHolder.Visible = false
	else
		buttonHolder.Visible = true
	end
end)

local creditsClose = UILib.button({
	Parent = creditsBox,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(160, 42),
	BackgroundColor3 = P.Gold,
	Text = "Back",
	TextSize = 19,
}, function()
	creditsBox.Visible = false
	buttonHolder.Visible = true
end)

-- Open modal immediately so the discoverable player cannot move behind the menu.
backdrop.Visible = true
ClientState.setModal("main_menu", true)

ClientState.StateSignal:Connect(function(state)
	if state then
		if state.fallbackSession then
			statusLabel.Text = "Saving is unavailable right now. You can still explore."
		else
			statusLabel.Text = string.format("Starbits: %s   ·   Memories: %d / %d", UILib.comma(state.starbits), state.memoriesCount or 0, state.totalRooms or 10)
		end
	end
end)

-- Fallback if the state never arrives (e.g. server still loading).
task.delay(4, function()
	if statusLabel.Text == "Waking the building..." then
		statusLabel.Text = "The building is still waking up. You can continue."
	end
end)
