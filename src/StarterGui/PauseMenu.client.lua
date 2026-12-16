--[[
	PauseMenu
	Opens from the HUD pause button, the Escape key (when the engine passes
	it through) or the P key. Offers Resume, Memories, Settings, Cosmetics
	and "Return to the Building" while inside a room.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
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
gui.Name = "PauseMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 35
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local backdrop = UILib.backdrop(gui, 0.55, 1)
local panel = UILib.panel({
	Parent = backdrop,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(420, 520),
	ZIndex = 2,
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
})
UILib.addResponsiveScale(panel)

UILib.label({
	Parent = panel,
	Position = UDim2.fromOffset(0, 24),
	Size = UDim2.new(1, 0, 0, 40),
	Text = "Paused",
	Font = F.Title,
	TextSize = 34,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})

local buttonHolder = UILib.new("Frame", {
	Parent = panel,
	Position = UDim2.fromOffset(40, 84),
	Size = UDim2.new(1, -80, 1, -110),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
UILib.new("UIListLayout", {
	Parent = buttonHolder,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 10),
})

local function close(playSound)
	if backdrop.Visible then
		backdrop.Visible = false
		ClientState.setModal("pause", false)
		if playSound then
			ClientState.playSound("ui_close")
		end
	end
end

local function open()
	if backdrop.Visible then
		return
	end
	backdrop.Visible = true
	UILib.popIn(panel, 0.2)
	ClientState.setModal("pause", true)
	ClientState.playSound("ui_open")
end

local function addButton(text, color, order, onClick, optional)
	return UILib.button({
		Parent = buttonHolder,
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = color,
		Text = text,
		TextSize = 21,
		Font = F.Bold,
		LayoutOrder = order,
		Visible = optional ~= true,
	}, onClick) -- local option
end

addButton("Resume", P.Gold, 1, function()
	close(true)
end)

addButton("Memories", P.LavenderSoft, 2, function()
	close(false)
	ClientState.setScreen("memories", true)
end)

addButton("Settings", P.BlueSoft, 3, function()
	close(false)
	ClientState.setScreen("settings", true)
end)

addButton("Cosmetics", P.PinkSoft, 4, function()
	close(false)
	ClientState.setScreen("cosmetics", true)
end)

local returnButton = addButton("Return to the Building", P.MintSoft, 5, function()
	close(false)
	if ClientState.Remotes then
		ClientState.Remotes.RoomAction:FireServer("LeaveRoom")
	end
end, true)

ClientState.StateSignal:Connect(function(state)
	local inRoom = state and state.activeRoom ~= nil
	returnButton.Visible = inRoom
	returnButton.LayoutOrder = 0
end)

ClientState.ScreenSignal:Connect(function(screenName, isOpen)
	if screenName == "pause" then
		if isOpen then
			open()
		else
			close(false)
		end
	end
end)

-- Keyboard shortcuts: P always works; Escape is used when Roblox passes it through.
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.P or input.KeyCode == Enum.KeyCode.Escape then
		if backdrop.Visible then
			close(true)
		elseif not ClientState.isModalOpen() then
			open()
		end
	end
end)

ClientState.start()
