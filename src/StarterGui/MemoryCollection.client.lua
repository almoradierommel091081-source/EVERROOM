--[[
	MemoryCollection
	Shows all ten Memories: each room, its Memory, and whether it has been
	collected. Missing Memories appear as empty silhouettes.

	Opened from the Main Menu, the Pause Menu, or the Memory Hall sign.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local UIConfig = require(Modules:WaitForChild("UIConfig"))
local UILib = require(Modules:WaitForChild("UILib"))
local ClientState = require(Modules:WaitForChild("ClientState"))
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local P = UIConfig.Palette
local F = UIConfig.Fonts

local gui = Instance.new("ScreenGui")
gui.Name = "MemoryCollection"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local backdrop = UILib.backdrop(gui, 0.5, 1)
local panel = UILib.panel({
	Parent = backdrop,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1000, 690),
	ZIndex = 2,
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
})
UILib.addResponsiveScale(panel)

UILib.label({
	Parent = panel,
	Position = UDim2.fromOffset(32, 20),
	Size = UDim2.new(1, -64, 0, 40),
	Text = "Memories of EVERROOM",
	Font = F.Title,
	TextSize = 34,
	ZIndex = 3,
})
local subtitle = UILib.label({
	Parent = panel,
	Position = UDim2.fromOffset(34, 60),
	Size = UDim2.new(1, -68, 0, 24),
	Text = "Memories collected: 0 / 10",
	Font = F.Body,
	TextSize = 17,
	TextColor3 = P.NavySoft,
	ZIndex = 3,
})

local grid = UILib.new("Frame", {
	Parent = panel,
	Position = UDim2.fromOffset(30, 96),
	Size = UDim2.new(1, -60, 1, -190),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
UILib.new("UIGridLayout", {
	Parent = grid,
	CellSize = UDim2.fromOffset(176, 242),
	CellPadding = UDim2.fromOffset(10, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
})

local cards = {}

local function refresh(state)
	if not state then
		return
	end
	subtitle.Text = string.format("Memories collected: %d / %d", state.memoriesCount or 0, state.totalRooms or 10)
	for index, roomId in ipairs(RoomConfig.Order) do
		local cfg = RoomConfig.get(roomId)
		local card = cards[index]
		if card and cfg then
			local collected = state.memories[cfg.memoryId] == true
			if collected then
				card.iconCircle.BackgroundColor3 = cfg.memoryColor
				card.iconLabel.Text = "✦"
				card.iconLabel.TextColor3 = P.White
				card.nameLabel.Text = cfg.memoryName
				card.nameLabel.TextColor3 = P.Navy
				card.statusLabel.Text = "Collected"
				card.statusLabel.TextColor3 = P.GoldDeep
				card.roomLabel.Text = string.format("Room %d · %s", cfg.number, cfg.name)
				card.card.BackgroundColor3 = P.PanelSoft
				card.card:SetAttribute("Collected", true)
			else
				card.iconCircle.BackgroundColor3 = Color3.fromRGB(206, 204, 220)
				card.iconLabel.Text = "?"
				card.iconLabel.TextColor3 = Color3.fromRGB(150, 148, 170)
				card.nameLabel.Text = "? ? ?"
				card.nameLabel.TextColor3 = P.NavySoft
				card.statusLabel.Text = "Not found yet"
				card.statusLabel.TextColor3 = P.NavySoft
				card.roomLabel.Text = string.format("Room %d · %s", cfg.number, cfg.name)
				card.card.BackgroundColor3 = Color3.fromRGB(234, 232, 242)
				card.card:SetAttribute("Collected", false)
			end
		end
	end
end

for index, roomId in ipairs(RoomConfig.Order) do
	local cfg = RoomConfig.get(roomId)
	local cardFrame = UILib.panel({
		Parent = grid,
		Size = UDim2.fromOffset(176, 242),
		BackgroundColor3 = Color3.fromRGB(234, 232, 242),
		Radius = UIConfig.Corner.Medium,
		LayoutOrder = index,
		ZIndex = 4,
	})
	local iconCircle = UILib.new("Frame", {
		Parent = cardFrame,
		Position = UDim2.new(0.5, 0, 0, 18),
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(74, 74),
		BackgroundColor3 = Color3.fromRGB(206, 204, 220),
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	UILib.corner(iconCircle, UIConfig.Corner.Pill)
	UILib.stroke(iconCircle, P.White, 3, 0.2)
	local iconLabel = UILib.label({
		Parent = iconCircle,
		Size = UDim2.fromScale(1, 1),
		Text = "?",
		Font = F.Title,
		TextSize = 38,
		TextColor3 = Color3.fromRGB(150, 148, 170),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
	})
	local nameLabel = UILib.label({
		Parent = cardFrame,
		Position = UDim2.fromOffset(8, 102),
		Size = UDim2.new(1, -16, 0, 26),
		Text = "? ? ?",
		Font = F.Bold,
		TextSize = 19,
		TextColor3 = P.NavySoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})
	local roomLabel = UILib.label({
		Parent = cardFrame,
		Position = UDim2.fromOffset(8, 130),
		Size = UDim2.new(1, -16, 0, 40),
		Text = string.format("Room %d · %s", cfg.number, cfg.name),
		Font = F.Body,
		TextSize = 14,
		TextColor3 = P.NavySoft,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 5,
	})
	local statusLabel = UILib.label({
		Parent = cardFrame,
		Position = UDim2.fromOffset(8, 186),
		Size = UDim2.new(1, -16, 0, 22),
		Text = "Not found yet",
		Font = F.Bold,
		TextSize = 15,
		TextColor3 = P.NavySoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})
	cards[index] = {
		card = cardFrame,
		iconCircle = iconCircle,
		iconLabel = iconLabel,
		nameLabel = nameLabel,
		roomLabel = roomLabel,
		statusLabel = statusLabel,
	}
end

local closeButton = UILib.button({
	Parent = panel,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.fromOffset(200, 46),
	BackgroundColor3 = P.LavenderSoft,
	Text = "Close",
	TextSize = 21,
	ZIndex = 3,
}, function()
	backdrop.Visible = false
	ClientState.setModal("memories", false)
end)

local function open()
	refresh(ClientState.getState())
	backdrop.Visible = true
	UILib.popIn(panel, 0.25)
	ClientState.setModal("memories", true)
	ClientState.playSound("ui_open")
end

local function close()
	backdrop.Visible = false
	ClientState.setModal("memories", false)
	ClientState.playSound("ui_close")
end

ClientState.ScreenSignal:Connect(function(screenName, isOpen)
	if screenName == "memories" then
		if isOpen then
			open()
		elseif backdrop.Visible then
			close()
		end
	end
end)

ClientState.StateSignal:Connect(function(state)
	if backdrop.Visible then
		refresh(state)
	end
end)

ClientState.start()
