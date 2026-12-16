--[[
	MainHUD
	Always-on game interface:
	  * Starbit balance and Memory count (top left)
	  * Current room name, objective and progress bar (top centre)
	  * Pause button (top right)
	  * Contextual interaction prompt (bottom centre)
	  * Toast messages, Mallow dialogue box
	  * Restoration Stand and Cosmetics panels
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local UIConfig = require(Modules:WaitForChild("UIConfig"))
local UILib = require(Modules:WaitForChild("UILib"))
local ClientState = require(Modules:WaitForChild("ClientState"))
local ProgressionConfig = require(Modules:WaitForChild("ProgressionConfig"))
local CosmeticsConfig = require(Modules:WaitForChild("CosmeticsConfig"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local P = UIConfig.Palette
local F = UIConfig.Fonts

local gui = Instance.new("ScreenGui")
gui.Name = "MainHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local root = UILib.new("Frame", {
	Name = "Root",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = gui,
})

----------------------------------------------------------------------
-- Top left: Starbits + Memories
----------------------------------------------------------------------
local starPill = UILib.panel({
	Parent = root,
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.fromOffset(196, 54),
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Pill,
})
local coin = UILib.new("Frame", {
	Parent = starPill,
	Position = UDim2.fromOffset(9, 9),
	Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = P.Gold,
	BorderSizePixel = 0,
})
UILib.corner(coin, UIConfig.Corner.Pill)
UILib.label({
	Parent = coin,
	Size = UDim2.fromScale(1, 1),
	Text = "✦",
	TextColor3 = P.Navy,
	Font = F.Title,
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local starAmount = UILib.label({
	Parent = starPill,
	Position = UDim2.fromOffset(54, 0),
	Size = UDim2.new(1, -60, 1, 0),
	Text = "0",
	TextColor3 = P.Navy,
	Font = F.Title,
	TextSize = 28,
})
local starPillScale = UILib.new("UIScale", { Scale = 1, Parent = starPill })

local memoryPill = UILib.panel({
	Parent = root,
	Position = UDim2.fromOffset(16, 74),
	Size = UDim2.fromOffset(196, 36),
	BackgroundColor3 = P.PanelSoft,
	Radius = UIConfig.Corner.Pill,
})
local memoryLabel = UILib.label({
	Parent = memoryPill,
	Size = UDim2.fromScale(1, 1),
	Text = "Memories 0 / 10",
	TextColor3 = P.Navy,
	Font = F.Bold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Center,
})

----------------------------------------------------------------------
-- Top centre: Room / objective card
----------------------------------------------------------------------
local roomCard = UILib.panel({
	Parent = root,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(540, 112),
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Large,
})
local roomTitle = UILib.label({
	Parent = roomCard,
	Position = UDim2.fromOffset(22, 10),
	Size = UDim2.new(1, -44, 0, 30),
	Text = "EVERROOM",
	Font = F.Title,
	TextSize = 24,
	TextColor3 = P.Navy,
})
local objectiveLabel = UILib.label({
	Parent = roomCard,
	Position = UDim2.fromOffset(22, 42),
	Size = UDim2.new(1, -44, 0, 24),
	Text = "Waking the building...",
	Font = F.Body,
	TextSize = 17,
	TextColor3 = P.NavySoft,
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local barBg = UILib.new("Frame", {
	Parent = roomCard,
	Position = UDim2.fromOffset(22, 76),
	Size = UDim2.fromOffset(388, 18),
	BackgroundColor3 = P.BlueSoft,
	BorderSizePixel = 0,
})
UILib.corner(barBg, UIConfig.Corner.Pill)
local barFill = UILib.new("Frame", {
	Parent = barBg,
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = P.Cyan,
	BorderSizePixel = 0,
})
UILib.corner(barFill, UIConfig.Corner.Pill)
local progressLabel = UILib.label({
	Parent = roomCard,
	Position = UDim2.fromOffset(418, 70),
	Size = UDim2.fromOffset(100, 30),
	Text = "",
	Font = F.Bold,
	TextSize = 17,
	TextColor3 = P.Navy,
	TextXAlignment = Enum.TextXAlignment.Right,
})
UILib.addResponsiveScale(roomCard)

----------------------------------------------------------------------
-- Top right: Pause button
----------------------------------------------------------------------
local pauseButton = UILib.button({
	Parent = root,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 12),
	Size = UDim2.fromOffset(54, 54),
	BackgroundColor3 = P.Panel,
	Text = "II",
	TextColor3 = P.Navy,
	TextSize = 22,
	Font = F.Title,
	Radius = UIConfig.Corner.Pill,
}, function()
	ClientState.playSound("ui_open")
	ClientState.setScreen("pause", true)
end)

----------------------------------------------------------------------
-- Bottom centre: interaction prompt
----------------------------------------------------------------------
local promptPill = UILib.panel({
	Parent = root,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -56),
	Size = UDim2.fromOffset(430, 54),
	BackgroundColor3 = P.Panel,
	Radius = UIConfig.Corner.Pill,
	Visible = false,
})
local promptLabel = UILib.label({
	Parent = promptPill,
	Size = UDim2.fromScale(1, 1),
	Text = "",
	Font = F.Bold,
	TextSize = 21,
	TextColor3 = P.Navy,
	TextXAlignment = Enum.TextXAlignment.Center,
})
UILib.addResponsiveScale(promptPill)

ClientState.PromptSignal:Connect(function(promptText)
	if promptText then
		if ClientState.IsTouch then
			promptLabel.Text = promptText
		else
			promptLabel.Text = "[E]   " .. promptText
		end
		promptPill.Visible = true
	else
		promptPill.Visible = false
	end
end)

----------------------------------------------------------------------
-- Toasts
----------------------------------------------------------------------
local toastHolder = UILib.new("Frame", {
	Parent = root,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 78),
	Size = UDim2.fromOffset(330, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
})
local toastLayout = UILib.new("UIListLayout", {
	Parent = toastHolder,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
})

local TOAST_COLORS = {
	star = Color3.fromRGB(255, 240, 204),
	hint = Color3.fromRGB(220, 242, 252),
	lock = Color3.fromRGB(232, 230, 240),
	gift = Color3.fromRGB(255, 228, 236),
	default = P.Panel,
}

local function addToast(text, icon)
	if type(text) ~= "string" or text == "" then
		return
	end
	-- Keep at most five toasts on screen.
	local count = 0
	for _, child in ipairs(toastHolder:GetChildren()) do
		if child:IsA("Frame") then
			count = count + 1
		end
	end
	if count >= 5 then
		for _, child in ipairs(toastHolder:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
				break
			end
		end
	end

	local toast = UILib.panel({
		Parent = toastHolder,
		Size = UDim2.fromOffset(330, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = TOAST_COLORS[icon] or TOAST_COLORS.default,
		Radius = UIConfig.Corner.Medium,
		LayoutOrder = os.clock(),
	})
	UILib.padding(toast, 12, 12, 12, 16, 16)
	local label = UILib.label({
		Parent = toast,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextWrapped = true,
		TextSize = 17,
		Font = F.Body,
		TextColor3 = P.Navy,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	UILib.popIn(toast, 0.22)

	task.delay(4.4, function()
		if toast and toast.Parent then
			local tween = TweenService:Create(toast, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
			tween:Play()
			tween.Completed:Wait()
			toast:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- Dialogue box
----------------------------------------------------------------------
local dialogueBack = UILib.backdrop(root, 0.72, 30)
local dialoguePanel = UILib.panel({
	Parent = dialogueBack,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -26),
	Size = UDim2.fromOffset(700, 200),
	ZIndex = 31,
	BackgroundColor3 = P.Panel,
})
UILib.addResponsiveScale(dialoguePanel)
local dialogueName = UILib.label({
	Parent = dialoguePanel,
	Position = UDim2.fromOffset(28, 16),
	Size = UDim2.new(1, -56, 0, 28),
	Text = "Mallow",
	Font = F.Title,
	TextSize = 23,
	TextColor3 = P.GoldDeep,
	ZIndex = 32,
})
local dialogueText = UILib.label({
	Parent = dialoguePanel,
	Position = UDim2.fromOffset(28, 50),
	Size = UDim2.new(1, -56, 0, 86),
	Text = "",
	Font = F.Body,
	TextSize = 20,
	TextColor3 = P.Navy,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 32,
})
local dialogueContinue = UILib.button({
	Parent = dialoguePanel,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -18),
	Size = UDim2.fromOffset(150, 42),
	BackgroundColor3 = P.Gold,
	Text = "Continue",
	TextSize = 19,
	ZIndex = 32,
}, function()
	ClientState.playSound("ui_click")
	if dialogueState.index < #dialogueState.lines then
		dialogueState.index = dialogueState.index + 1
		dialogueText.Text = dialogueState.lines[dialogueState.index]
	else
		dialogueBack.Visible = false
		ClientState.setModal("dialogue", false)
	end
end)

local dialogueState = { lines = {}, index = 1 }

local function showDialogue(data)
	if type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then
		return
	end
	dialogueState.lines = data.lines
	dialogueState.index = 1
	dialogueName.Text = data.name or "EVERROOM"
	if data.color then
		dialogueName.TextColor3 = data.color:Lerp(P.Navy, 0.35)
	end
	dialogueText.Text = data.lines[1]
	dialogueBack.Visible = true
	ClientState.setModal("dialogue", true)
	ClientState.playSound("ui_open")
end

----------------------------------------------------------------------
-- Shared helper for the Restoration and Cosmetics panels
----------------------------------------------------------------------
local function makeInfoRow(parent, height, order)
	local row = UILib.panel({
		Parent = parent,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = P.PanelSoft,
		Radius = UIConfig.Corner.Medium,
		LayoutOrder = order,
	})
	UILib.padding(row, 10, 10, 10, 16, 16)
	local name = UILib.label({
		Parent = row,
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -180, 0, 24),
		Text = "",
		Font = F.Bold,
		TextSize = 19,
	})
	local desc = UILib.label({
		Parent = row,
		Position = UDim2.fromOffset(16, 34),
		Size = UDim2.new(1, -170, 0, 36),
		Text = "",
		Font = F.Body,
		TextSize = 15,
		TextColor3 = P.NavySoft,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local button = UILib.button({
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(150, 42),
		Text = "",
		TextSize = 17,
	}, nil, false)
	return row, name, desc, button
end

----------------------------------------------------------------------
-- Restoration Stand panel
----------------------------------------------------------------------
local restBack = UILib.backdrop(root, 0.45, 40)
local restPanel = UILib.panel({
	Parent = restBack,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(600, 640),
	ZIndex = 41,
	BackgroundColor3 = P.Panel,
})
UILib.addResponsiveScale(restPanel)
UILib.label({
	Parent = restPanel,
	Position = UDim2.fromOffset(28, 18),
	Size = UDim2.new(1, -56, 0, 36),
	Text = "Restoration Stand",
	Font = F.Title,
	TextSize = 30,
	ZIndex = 42,
})
local restBalance = UILib.label({
	Parent = restPanel,
	Position = UDim2.fromOffset(28, 54),
	Size = UDim2.new(1, -56, 0, 24),
	Text = "You have 0 Starbits",
	Font = F.Body,
	TextSize = 17,
	TextColor3 = P.NavySoft,
	ZIndex = 42,
})
local restScroll = UILib.new("ScrollingFrame", {
	Parent = restPanel,
	Position = UDim2.fromOffset(24, 88),
	Size = UDim2.new(1, -48, 1, -172),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = P.Lavender,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ZIndex = 42,
})
UILib.new("UIListLayout", {
	Parent = restScroll,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
})

local restRows = {}
local upgrading = false

local function refreshRestorations(state)
	if not state then
		return
	end
	restBalance.Text = string.format("You have %s Starbits", UILib.comma(state.starbits))
	for _, upgradeId in ipairs(ProgressionConfig.Order) do
		local row = restRows[upgradeId]
		local upgrade = ProgressionConfig.getUpgrade(upgradeId)
		if row and upgrade then
			local owned = state.upgrades[upgradeId] == true
			if owned then
				row.button.Text = "Restored"
				row.button.BackgroundColor3 = P.Mint
				row.button.TextColor3 = P.Navy
				row.button:SetAttribute("Locked", true)
			else
				row.button.Text = string.format("%s Starbits", UILib.comma(upgrade.cost))
				row.button.TextColor3 = P.Navy
				local affordable = state.starbits >= upgrade.cost
				row.button.BackgroundColor3 = affordable and P.Gold or P.Disabled
				row.button:SetAttribute("Locked", not affordable)
			end
		end
	end
end

for order, upgradeId in ipairs(ProgressionConfig.Order) do
	local upgrade = ProgressionConfig.getUpgrade(upgradeId)
	local row, nameLabel, descLabel, button = makeInfoRow(restScroll, 92, order)
	nameLabel.Text = upgrade.name
	nameLabel.ZIndex = 43
	descLabel.Text = upgrade.description
	descLabel.ZIndex = 43
	button.ZIndex = 43
	row.ZIndex = 43
	restRows[upgradeId] = { row = row, button = button }
	button.Activated:Connect(function()
		if button:GetAttribute("Locked") then
			ClientState.playSound("ui_close")
			return
		end
		if upgrading then
			return
		end
		upgrading = true
		local remotes = ClientState.Remotes
		if remotes then
			local ok, success, message = pcall(function()
				return remotes.RestoreRequest:InvokeServer(upgradeId)
			end)
			if ok and not success and type(message) == "string" then
				addToast(message, "hint")
			end
		end
		task.wait(0.3)
		upgrading = false
	end)
end

local restClose = UILib.button({
	Parent = restPanel,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.fromOffset(180, 44),
	BackgroundColor3 = P.PinkSoft,
	Text = "Close",
	TextSize = 20,
	ZIndex = 43,
}, function()
	restBack.Visible = false
	ClientState.setModal("restorations", false)
end)

----------------------------------------------------------------------
-- Cosmetics panel (optional extras; never affects gameplay)
----------------------------------------------------------------------
local cosBack = UILib.backdrop(root, 0.45, 44)
local cosPanel = UILib.panel({
	Parent = cosBack,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(620, 650),
	ZIndex = 45,
	BackgroundColor3 = P.Panel,
})
UILib.addResponsiveScale(cosPanel)
UILib.label({
	Parent = cosPanel,
	Position = UDim2.fromOffset(28, 18),
	Size = UDim2.new(1, -56, 0, 36),
	Text = "Cosmetic Extras",
	Font = F.Title,
	TextSize = 30,
	ZIndex = 46,
})
UILib.label({
	Parent = cosPanel,
	Position = UDim2.fromOffset(28, 54),
	Size = UDim2.new(1, -56, 0, 24),
	Text = "Optional cuteness only. All rooms stay free. Prices are placeholders.",
	Font = F.Body,
	TextSize = 15,
	TextColor3 = P.NavySoft,
	ZIndex = 46,
})
local cosScroll = UILib.new("ScrollingFrame", {
	Parent = cosPanel,
	Position = UDim2.fromOffset(24, 88),
	Size = UDim2.new(1, -48, 1, -142),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = P.Lavender,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ZIndex = 46,
})
UILib.new("UIListLayout", {
	Parent = cosScroll,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
})

local cosRows = {}

local function refreshCosmetics(state)
	if not state then
		return
	end
	for order, itemId in ipairs(CosmeticsConfig.Order) do
		local row = cosRows[itemId]
		local item = CosmeticsConfig.get(itemId)
		if row and item then
			local owned = true
			for _, grant in ipairs(item.grants) do
				if not state.cosmetics[grant] then
					owned = false
					break
				end
			end
			if owned then
				row.button.Text = "Owned"
				row.button.BackgroundColor3 = P.Mint
				row.button:SetAttribute("Locked", true)
			else
				row.button.Text = string.format("R$ %d", item.priceRobux)
				row.button.BackgroundColor3 = P.PinkSoft
				row.button:SetAttribute("Locked", false)
			end
		end
	end
end

for order, itemId in ipairs(CosmeticsConfig.Order) do
	local item = CosmeticsConfig.get(itemId)
	local row, nameLabel, descLabel, button = makeInfoRow(cosScroll, 96, order)
	nameLabel.Text = item.name
	nameLabel.ZIndex = 47
	descLabel.Text = item.description
	descLabel.ZIndex = 47
	button.ZIndex = 47
	row.ZIndex = 47
	cosRows[itemId] = { row = row, button = button }
	button.Activated:Connect(function()
		if button:GetAttribute("Locked") then
			ClientState.playSound("ui_close")
			return
		end
		local remotes = ClientState.Remotes
		if not remotes then
			return
		end
		local ok, success, message = pcall(function()
			return remotes.PurchaseRequest:InvokeServer(itemId)
		end)
		if ok and type(message) == "string" and message ~= "" then
			addToast(message, success and "gift" or "hint")
		end
	end)
end

local cosClose = UILib.button({
	Parent = cosPanel,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -18),
	Size = UDim2.fromOffset(180, 44),
	BackgroundColor3 = P.PinkSoft,
	Text = "Close",
	TextSize = 20,
	ZIndex = 47,
}, function()
	cosBack.Visible = false
	ClientState.setModal("cosmetics", false)
end)

local function openRestorations()
	restBack.Visible = true
	ClientState.setModal("restorations", true)
	refreshRestorations(ClientState.getState())
end

local function openCosmetics()
	cosBack.Visible = true
	ClientState.setModal("cosmetics", true)
	refreshCosmetics(ClientState.getState())
end

----------------------------------------------------------------------
-- State rendering
----------------------------------------------------------------------
local lastStarbits = nil
local function refreshState(state)
	if not state then
		return
	end
	starAmount.Text = UILib.comma(state.starbits)
	memoryLabel.Text = string.format("Memories %d / %d", state.memoriesCount or 0, state.totalRooms or 10)

	-- Small bump when Starbits change.
	if lastStarbits ~= nil and state.starbits > lastStarbits and not ClientState.Settings.ReduceMotion then
		starPillScale.Scale = 1.14
		TweenService:Create(starPillScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	lastStarbits = state.starbits

	local active = state.activeRoom
	if active then
		roomTitle.Text = string.format("Room %d  ·  %s", active.number or 0, active.name or "")
		objectiveLabel.Text = active.objective or ""
		local total = active.total or 0
		local progress = active.progress or 0
		if total and total > 0 then
			local fraction = math.clamp(progress / total, 0, 1)
			barFill.Size = UDim2.new(fraction, 0, 1, 0)
			progressLabel.Text = string.format("%d / %d", math.floor(progress), total)
		else
			barFill.Size = UDim2.new(0, 0, 1, 0)
			progressLabel.Text = ""
		end
	else
		roomTitle.Text = "EVERROOM"
		objectiveLabel.Text = "Explore the building. Complete rooms to restore its light."
		local total = state.totalRooms or 10
		local done = state.completedRooms or 0
		barFill.Size = UDim2.new(math.clamp(done / math.max(total, 1), 0, 1), 0, 1, 0)
		progressLabel.Text = string.format("%d / %d", done, total)
	end

	if restBack.Visible then
		refreshRestorations(state)
	end
	if cosBack.Visible then
		refreshCosmetics(state)
	end
end

----------------------------------------------------------------------
-- Feedback routing + start
----------------------------------------------------------------------
ClientState.FeedbackSignal:Connect(function(kind, data)
	if kind == "state" then
		refreshState(data)
	elseif kind == "toast" then
		addToast(data and data.text, data and data.icon)
	elseif kind == "dialogue" then
		showDialogue(data)
	elseif kind == "restorations" then
		openRestorations()
	elseif kind == "cosmetics" then
		openCosmetics()
	elseif kind == "openMemories" then
		ClientState.setScreen("memories", true)
	elseif kind == "restoreSuccess" then
		if data and data.message then
			addToast(data.message, "star")
		end
	end
end)

ClientState.ScreenSignal:Connect(function(screenName, open)
	if screenName == "cosmetics" and open then
		openCosmetics()
	elseif screenName == "restorations" and open then
		openRestorations()
	end
end)

ClientState.StateSignal:Connect(refreshState)
ClientState.start()
refreshState(ClientState.getState())
