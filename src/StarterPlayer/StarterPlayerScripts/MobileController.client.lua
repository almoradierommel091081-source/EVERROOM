--[[
	MobileController
	Adds a large, easy-to-tap USE button on touch devices. The button only
	appears when something can be interacted with. Roblox's built-in
	mobile controls already provide the movement joystick, swipe-to-look
	and the jump button.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local UIConfig = require(Modules:WaitForChild("UIConfig"))
local UILib = require(Modules:WaitForChild("UILib"))
local ClientState = require(Modules:WaitForChild("ClientState"))

if not ClientState.IsTouch then
	return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local P = UIConfig.Palette

local gui = Instance.new("ScreenGui")
gui.Name = "MobileControls"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local button = UILib.button({
	Name = "UseButton",
	Parent = gui,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -26, 1, -170),
	Size = UDim2.fromOffset(116, 116),
	BackgroundColor3 = P.Gold,
	Text = "USE",
	TextColor3 = P.Navy,
	TextSize = 34,
	Font = UIConfig.Fonts.Title,
	Radius = UIConfig.Corner.Pill,
	HoverColor = P.Gold,
	StrokeColor = P.White,
	Visible = false,
}, function()
	if ClientState.requestInteract then
		ClientState.requestInteract()
	end
end)

local caption = UILib.label({
	Parent = button,
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.new(0, 0, 1, 4),
	Text = "Interact",
	TextColor3 = P.White,
	TextSize = 18,
	Font = UIConfig.Fonts.Bold,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.4,
	TextStrokeColor3 = P.Navy,
	ZIndex = 3,
})

local function refresh()
	local prompt = ClientState.getPrompt()
	button.Visible = (prompt ~= nil) and not ClientState.isModalOpen()
end

ClientState.PromptSignal:Connect(refresh)
ClientState.CursorSignal:Connect(refresh)
