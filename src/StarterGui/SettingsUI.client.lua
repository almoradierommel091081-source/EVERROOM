--[[
	SettingsUI
	Music volume, sound effects volume, camera sensitivity and a
	"Reduce motion" accessibility toggle. Settings apply immediately and
	last for the session.
]]

local Players = game:GetService("Players")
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
gui.Name = "SettingsUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local backdrop = UILib.backdrop(gui, 0.5, 1)
local panel = UILib.panel({
	Parent = backdrop,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(600, 560),
	ZIndex = 2,
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
})
UILib.addResponsiveScale(panel)

UILib.label({
	Parent = panel,
	Position = UDim2.fromOffset(30, 20),
	Size = UDim2.new(1, -60, 0, 40),
	Text = "Settings",
	Font = F.Title,
	TextSize = 34,
	ZIndex = 3,
})
UILib.label({
	Parent = panel,
	Position = UDim2.fromOffset(32, 60),
	Size = UDim2.new(1, -64, 0, 22),
	Text = "Changes apply right away.",
	Font = F.Body,
	TextSize = 16,
	TextColor3 = P.NavySoft,
	ZIndex = 3,
})

local holder = UILib.new("Frame", {
	Parent = panel,
	Position = UDim2.fromOffset(36, 96),
	Size = UDim2.new(1, -72, 0, 360),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
UILib.new("UIListLayout", {
	Parent = holder,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 14),
})

UILib.slider({
	Parent = holder,
	LayoutOrder = 1,
	Label = "Music volume",
	Min = 0,
	Max = 1,
	Step = 0.05,
	Value = ClientState.Settings.MusicVolume,
	Format = function(v)
		return string.format("%d%%", math.floor(v * 100 + 0.5))
	end,
}, function(value)
	ClientState.updateSettings({ MusicVolume = value })
end)

UILib.slider({
	Parent = holder,
	LayoutOrder = 2,
	Label = "Sound effects volume",
	Min = 0,
	Max = 1,
	Step = 0.05,
	Value = ClientState.Settings.SFXVolume,
	Format = function(v)
		return string.format("%d%%", math.floor(v * 100 + 0.5))
	end,
}, function(value)
	ClientState.updateSettings({ SFXVolume = value })
	ClientState.playSound("ui_click")
end)

UILib.slider({
	Parent = holder,
	LayoutOrder = 3,
	Label = "Camera sensitivity",
	Min = 0.3,
	Max = 2,
	Step = 0.1,
	Value = ClientState.Settings.Sensitivity,
	Format = function(v)
		return string.format("%.1fx", v)
	end,
}, function(value)
	ClientState.updateSettings({ Sensitivity = value })
end)

-- Reduce motion toggle (accessibility)
local toggleRow = UILib.new("Frame", {
	Parent = holder,
	Size = UDim2.new(1, 0, 0, 56),
	BackgroundTransparency = 1,
	LayoutOrder = 4,
	ZIndex = 3,
})
local toggleLabel = UILib.label({
	Parent = toggleRow,
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(0.7, 0, 1, 0),
	Text = "Reduce motion (softer transitions and no pop-ins)",
	Font = F.Bold,
	TextSize = 18,
	TextWrapped = true,
	ZIndex = 4,
})
local toggleButton = UILib.button({
	Parent = toggleRow,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, 0, 0.5, 0),
	Size = UDim2.fromOffset(110, 42),
	BackgroundColor3 = P.MintSoft,
	Text = ClientState.Settings.ReduceMotion and "On" or "Off",
	TextSize = 19,
	ZIndex = 4,
}, function()
	local nextValue = not ClientState.Settings.ReduceMotion
	ClientState.updateSettings({ ReduceMotion = nextValue })
	toggleButton.Text = nextValue and "On" or "Off"
	toggleButton.BackgroundColor3 = nextValue and P.Mint or P.MintSoft
end)

-- Keep the controls in sync if settings are changed elsewhere.
ClientState.SettingsSignal:Connect(function(settings)
	toggleButton.Text = settings.ReduceMotion and "On" or "Off"
	toggleButton.BackgroundColor3 = settings.ReduceMotion and P.Mint or P.MintSoft
end)

local closeButton = UILib.button({
	Parent = panel,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.fromOffset(200, 46),
	BackgroundColor3 = P.BlueSoft,
	Text = "Close",
	TextSize = 21,
	ZIndex = 3,
}, function()
	backdrop.Visible = false
	ClientState.setModal("settings", false)
	ClientState.playSound("ui_close")
end)

local function open()
	backdrop.Visible = true
	UILib.popIn(panel, 0.22)
	ClientState.setModal("settings", true)
	ClientState.playSound("ui_open")
end

ClientState.ScreenSignal:Connect(function(screenName, isOpen)
	if screenName == "settings" then
		if isOpen then
			open()
		elseif backdrop.Visible then
			backdrop.Visible = false
			ClientState.setModal("settings", false)
		end
	end
end)

ClientState.start()
