--[[
	RoomCompletion
	The celebration screen shown when a room is completed:
	room name, Starbits earned, Memory reveal, star rating and a button
	that returns the player to the building.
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
gui.Name = "RoomCompletion"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local backdrop = UILib.backdrop(gui, 0.35, 1)
local card = UILib.panel({
	Parent = backdrop,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(640, 660),
	ZIndex = 2,
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
})
UILib.addResponsiveScale(card)

local header = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.new(1, 0, 0, 46),
	Text = "Room Complete!",
	Font = F.Title,
	TextSize = 40,
	TextColor3 = P.GoldDeep,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})
local roomLabel = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 70),
	Size = UDim2.new(1, 0, 0, 28),
	Text = "",
	Font = F.Bold,
	TextSize = 20,
	TextColor3 = P.NavySoft,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})
local earnedLabel = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 102),
	Size = UDim2.new(1, 0, 0, 40),
	Text = "+30 Starbits",
	Font = F.Title,
	TextSize = 32,
	TextColor3 = P.Navy,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})
local earnedNote = UILib.label({
	Parent = card,
	Position = UDim2.fromOffset(0, 144),
	Size = UDim2.new(1, 0, 0, 22),
	Text = "",
	Font = F.Body,
	TextSize = 15,
	TextColor3 = P.NavySoft,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})

-- Star rating row
local starsRow = UILib.new("Frame", {
	Parent = card,
	Position = UDim2.fromOffset(50, 178),
	Size = UDim2.new(1, -100, 0, 112),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
UILib.new("UIListLayout", {
	Parent = starsRow,
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 12),
})
local starSlots = {}
for i = 1, 3 do
	local slot = UILib.new("Frame", {
		Parent = starsRow,
		Size = UDim2.fromOffset(166, 112),
		BackgroundTransparency = 1,
		LayoutOrder = i,
		ZIndex = 3,
	})
	local icon = UILib.label({
		Parent = slot,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 52),
		Text = "☆",
		Font = F.Title,
		TextSize = 48,
		TextColor3 = P.Disabled,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})
	local caption = UILib.label({
		Parent = slot,
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 0, 52),
		Text = "",
		Font = F.Body,
		TextSize = 14,
		TextColor3 = P.NavySoft,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	})
	starSlots[i] = { icon = icon, caption = caption }
end

-- Memory reveal card
local memoryCard = UILib.panel({
	Parent = card,
	Position = UDim2.fromOffset(50, 302),
	Size = UDim2.new(1, -100, 0, 118),
	BackgroundColor3 = P.PanelSoft,
	ZIndex = 3,
})
UILib.addResponsiveScale(memoryCard)
local memoryIcon = UILib.new("Frame", {
	Parent = memoryCard,
	Position = UDim2.fromOffset(20, 25),
	Size = UDim2.fromOffset(68, 68),
	BackgroundColor3 = P.Gold,
	BorderSizePixel = 0,
	ZIndex = 4,
})
UILib.corner(memoryIcon, UIConfig.Corner.Pill)
UILib.stroke(memoryIcon, P.White, 3, 0.2)
local memoryIconLabel = UILib.label({
	Parent = memoryIcon,
	Size = UDim2.fromScale(1, 1),
	Text = "✦",
	Font = F.Title,
	TextSize = 36,
	TextColor3 = P.White,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 5,
})
local memoryTitle = UILib.label({
	Parent = memoryCard,
	Position = UDim2.fromOffset(106, 20),
	Size = UDim2.new(1, -126, 0, 24),
	Text = "New Memory!",
	Font = F.Bold,
	TextSize = 18,
	TextColor3 = P.GoldDeep,
	ZIndex = 4,
})
local memoryName = UILib.label({
	Parent = memoryCard,
	Position = UDim2.fromOffset(106, 44),
	Size = UDim2.new(1, -126, 0, 34),
	Text = "",
	Font = F.Title,
	TextSize = 28,
	TextColor3 = P.Navy,
	ZIndex = 4,
})
local memoryCount = UILib.label({
	Parent = memoryCard,
	Position = UDim2.fromOffset(106, 80),
	Size = UDim2.new(1, -126, 0, 22),
	Text = "",
	Font = F.Body,
	TextSize = 15,
	TextColor3 = P.NavySoft,
	ZIndex = 4,
})

-- Finale / chapter note
local finaleBox = UILib.panel({
	Parent = card,
	Position = UDim2.fromOffset(50, 430),
	Size = UDim2.new(1, -100, 0, 0),
	BackgroundColor3 = Color3.fromRGB(224, 220, 255),
	Visible = false,
	ZIndex = 3,
})
local finaleLabel = UILib.label({
	Parent = finaleBox,
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -32, 1, -16),
	Text = "",
	Font = F.Bold,
	TextSize = 16,
	TextColor3 = P.Navy,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 4,
})

local continueButton = UILib.button({
	Parent = card,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -26),
	Size = UDim2.fromOffset(320, 56),
	BackgroundColor3 = P.Gold,
	Text = "Return to the Building",
	TextSize = 23,
	Font = F.Title,
	ZIndex = 3,
}, function()
	ClientState.playSound("ui_click")
	backdrop.Visible = false
	ClientState.setModal("completion", false)
	if ClientState.Remotes then
		ClientState.Remotes.RoomAction:FireServer("LeaveRoom")
	end
end)

local function setStar(slot, earned, captionText)
	if earned then
		slot.icon.Text = "★"
		slot.icon.TextColor3 = P.Gold
	else
		slot.icon.Text = "☆"
		slot.icon.TextColor3 = P.Disabled
	end
	slot.caption.Text = captionText
end

local function showCompletion(data)
	if type(data) ~= "table" then
		return
	end
	header.Text = "Room Complete!"
	roomLabel.Text = string.format("Room %d  ·  %s", data.number or 0, data.name or "")

	-- Starbits line
	if data.earned and data.earned > 0 then
		earnedLabel.Text = "+" .. tostring(data.earned) .. " Starbits"
	else
		earnedLabel.Text = "+0 Starbits"
	end
	if data.isFirst then
		earnedNote.Text = "First-completion reward!"
	elseif data.replayCapped then
		earnedNote.Text = "Daily replay bonus limit reached. Come back tomorrow!"
	else
		earnedNote.Text = "Replay bonus (limited each day)."
	end

	-- Stars
	local stars = data.stars or {}
	setStar(starSlots[1], stars[1] == true, "Room complete")
	setStar(starSlots[2], stars[2] == true, "Hidden keepsake found")
	if stars[3] == true then
		setStar(starSlots[3], true, "Mastery: " .. tostring(data.masteryLabel or "optional challenge"))
	elseif data.masteryLabel then
		setStar(starSlots[3], false, "Mastery: " .. tostring(data.masteryLabel))
	else
		setStar(starSlots[3], false, "Mastery challenge")
	end

	-- Memory
	local color = data.memoryColor or P.Gold
	if typeof(color) ~= "Color3" then
		color = P.Gold
	end
	memoryIcon.BackgroundColor3 = color
	if data.memoryNew then
		memoryTitle.Text = "New Memory collected!"
		memoryTitle.TextColor3 = P.GoldDeep
		memoryIconLabel.Text = "✦"
	else
		memoryTitle.Text = "Memory already in your collection"
		memoryTitle.TextColor3 = P.NavySoft
		memoryIconLabel.Text = "✓"
	end
	memoryName.Text = data.memoryName or ""
	memoryCount.Text = string.format("Memories collected: %d / %d", data.memoriesCount or 0, data.totalRooms or 10)

	-- Finale
	if data.finaleText and data.finaleText ~= "" then
		finaleBox.Visible = true
		finaleBox.Size = UDim2.new(1, -100, 0, 92)
		finaleLabel.Text = data.finaleText
	else
		finaleBox.Visible = false
		finaleBox.Size = UDim2.new(1, -100, 0, 0)
	end

	backdrop.Visible = true
	UILib.popIn(card, 0.35)
	ClientState.setModal("completion", true)
	ClientState.playSound("room_complete")
	task.delay(0.45, function()
		if backdrop.Visible then
			ClientState.playSound("memory_reveal")
		end
	end)
end

ClientState.FeedbackSignal:Connect(function(kind, data)
	if kind == "roomComplete" then
		showCompletion(data)
	end
end)

-- Start shared client state if no other script has yet.
ClientState.start()
