--[[
	InteractionController
	Finds the nearest interactable object, highlights it, publishes the
	prompt to the HUD (and mobile button), and sends the interact request
	when the player presses E (or taps the mobile USE button).

	All real validation happens on the server (InteractionService).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local InteractionConfig = require(Modules:WaitForChild("InteractionConfig"))
local Net = require(Modules:WaitForChild("Net"))
local ClientState = require(Modules:WaitForChild("ClientState"))

local player = Players.LocalPlayer

local remotes = nil
local nearest = nil -- { part, id, prompt }
local lastSent = 0
local SEND_COOLDOWN = 0.3

-- Gentle highlight on the nearest interactable.
local highlight = Instance.new("Highlight")
highlight.Name = "EverroomHighlight"
highlight.FillColor = Color3.fromRGB(255, 236, 170)
highlight.FillTransparency = 0.72
highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
highlight.OutlineTransparency = 0.1
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Enabled = false
highlight.Parent = workspace

local function getRootPosition()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function pickNearest()
	local rootPos = getRootPosition()
	if not rootPos then
		return nil
	end
	local best = nil
	local bestScore = math.huge
	for _, part in ipairs(CollectionService:GetTagged(InteractionConfig.Tag)) do
		if part:IsA("BasePart") and part.Parent and part:GetAttribute("Disabled") ~= true then
			local interactId = part:GetAttribute("InteractId")
			local prompt = part:GetAttribute("Prompt")
			if type(interactId) == "string" and type(prompt) == "string" then
				local range = tonumber(part:GetAttribute("Range")) or InteractionConfig.DefaultRange
				range = math.min(range, InteractionConfig.MaxDetectRange)
				local delta = part.Position - rootPos
				local score = delta.Magnitude - part.Size.Magnitude * 0.3
				if score <= range and score < bestScore then
					best = { part = part, id = interactId, prompt = prompt }
					bestScore = score
				end
			end
		end
	end
	return best
end

local function clearPrompt()
	if nearest then
		nearest = nil
		highlight.Enabled = false
		highlight.Adornee = nil
		ClientState.setPrompt(nil)
	end
end

local function setNearest(target)
	if target == nil then
		clearPrompt()
		return
	end
	if nearest and nearest.id == target.id and nearest.prompt == target.prompt then
		nearest.part = target.part
		return
	end
	nearest = target
	highlight.Adornee = target.part
	highlight.Enabled = true
	ClientState.setPrompt(target.prompt, { id = target.id })
end

local function tryInteract()
	if ClientState.isModalOpen() or not remotes then
		return
	end
	if not nearest then
		return
	end
	local now = os.clock()
	if now - lastSent < SEND_COOLDOWN then
		return
	end
	lastSent = now
	remotes.Interact:FireServer(nearest.id)
end

-- Mobile button and other scripts can call this.
ClientState.requestInteract = tryInteract

-- Keyboard interaction (E)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.E then
		tryInteract()
	end
end)

-- Mobile interaction request via BindableEvent (set by MobileController)
ClientState.InteractRequest = ClientState.InteractRequest or Instance.new("BindableEvent")
ClientState.InteractRequest.Event:Connect(tryInteract)

-- Wait for remotes and run the detection loop.
task.spawn(function()
	remotes = Net.clientGet(30)
	if not remotes then
		return
	end
	while true do
		if ClientState.isModalOpen() or not ClientState.State then
			clearPrompt()
		else
			setNearest(pickNearest())
		end
		task.wait(0.08)
	end
end)
