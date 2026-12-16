--[[
	InteractionService
	Validates every "Interact" request from clients.

	* Checks the object exists and is not disabled.
	* Rate limits requests per player (anti-spam).
	* Checks the player is close enough (server-side distance check).
	* Routes room objects to RoomService and building objects to the
	  building handlers below.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local InteractionConfig = require(Modules:WaitForChild("InteractionConfig"))
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))
local Net = require(Modules:WaitForChild("Net"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))
local RewardService = require(script.Parent:WaitForChild("RewardService"))
local RoomService = require(script.Parent:WaitForChild("RoomService"))

local remotes = Net.serverSetup()

local InteractionService = {}

local registry = {} -- [interactId] = entry
local worldHooks = {} -- callbacks from BuildingBuilder
local rateState = {} -- [player] = { lastAccepted, windowStart, count }

function InteractionService.setRegistry(newRegistry)
	registry = newRegistry
end

function InteractionService.setWorldHooks(hooks)
	worldHooks = hooks
end

local function feedback(player, kind, data)
	if player and player.Parent then
		remotes.RoomFeedback:FireClient(player, kind, data)
	end
end

local function getRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- Distance from the player's root to the closest point of the interactable part.
local function withinRange(player, entry)
	local root = getRoot(player)
	if not root or not root:IsA("BasePart") then
		return false
	end
	local part = entry.part
	if not part or not part.Parent or not part:IsA("BasePart") then
		return false
	end
	local range = (entry.range or InteractionConfig.DefaultRange) + InteractionConfig.ServerRangeTolerance
	local localPos = part.CFrame:PointToObjectSpace(root.Position)
	local half = part.Size * 0.5
	local clamped = Vector3.new(
		math.clamp(localPos.X, -half.X, half.X),
		math.clamp(localPos.Y, -half.Y, half.Y),
		math.clamp(localPos.Z, -half.Z, half.Z)
	)
	local closest = part.CFrame:PointToWorldSpace(clamped)
	return (closest - root.Position).Magnitude <= range
end

-- Simple sliding-window rate limiter.
local function allowRequest(player)
	local now = os.clock()
	local state = rateState[player]
	if not state then
		state = { lastAccepted = -100, windowStart = now, count = 0 }
		rateState[player] = state
	end
	if now - state.lastAccepted < InteractionConfig.MinInteractInterval then
		return false
	end
	if now - state.windowStart >= 1 then
		state.windowStart = now
		state.count = 0
	end
	if state.count >= InteractionConfig.MaxInteractsPerSecond then
		return false
	end
	state.lastAccepted = now
	state.count = state.count + 1
	return true
end

local function mallowLines(profile)
	local completed = RewardService.countCompletedRooms(profile)
	if completed >= #RoomConfig.Order then
		return RoomConfig.Mallow.AllRoomsDone
	end
	if completed == 0 then
		return RoomConfig.Mallow.HintFirstRoom
	end
	if not profile.upgrades.staircase then
		return RoomConfig.Mallow.NeedStarbits
	end
	if not profile.upgrades.floor3 then
		if not profile.upgrades.floor2 then
			return RoomConfig.Mallow.AfterStaircase
		end
		return RoomConfig.Mallow.Floor2Unlocked
	end
	return RoomConfig.Mallow.Floor3Unlocked
end

local function openDialogue(player, name, lines, color)
	feedback(player, "dialogue", { name = name, lines = lines, color = color })
end

local function handleBuilding(player, entry)
	local kind = entry.kind
	local profile = DataService.getProfile(player)
	if not profile then
		return
	end

	if kind == "Door" then
		local roomId = entry.data and entry.data.roomId
		if not roomId then
			return
		end
		local ok, reason = ProgressionService.canEnterRoom(player, roomId)
		if not ok then
			local text = "This door is locked."
			if type(reason) == "string" and reason:sub(1, 7) == "locked:" then
				text = "This door is locked. Restore the " .. reason:sub(8) .. " first."
			elseif type(reason) == "string" then
				text = reason
			end
			feedback(player, "toast", { text = text, icon = "lock" })
			feedback(player, "sound", { name = "door_locked" })
			return
		end
		local entered = RoomService.enterRoom(player, roomId)
		if not entered then
			feedback(player, "toast", { text = "The door does not open right now. Try again.", icon = "lock" })
		end
		return
	end

	if kind == "Mallow" then
		if not profile.flags.mallowMet then
			ProgressionService.setFlag(player, "mallowMet", true)
			DataService.markDirty(player)
			feedback(player, "sound", { name = "interact" })
			openDialogue(player, "Mallow", RoomConfig.Mallow.Welcome, Color3.fromRGB(255, 196, 210))
			return
		end
		feedback(player, "sound", { name = "interact" })
		openDialogue(player, "Mallow", mallowLines(profile), Color3.fromRGB(255, 196, 210))
		return
	end

	if kind == "RestorationStand" then
		feedback(player, "sound", { name = "interact" })
		RoomService.pushState(player)
		feedback(player, "restorations", {})
		return
	end

	if kind == "FutureDoor" then
		feedback(player, "sound", { name = "door_locked" })
		openDialogue(player, "Mysterious Door", { RoomConfig.FutureDoorText }, Color3.fromRGB(190, 200, 255))
		return
	end

	if kind == "Bookshelf" then
		if worldHooks.revealBookshelf then
			worldHooks.revealBookshelf()
		end
		if not profile.flags.discoveryBookshelf then
			ProgressionService.setFlag(player, "discoveryBookshelf", true)
			DataService.markDirty(player)
		end
		feedback(player, "sound", { name = "hidden_find" })
		openDialogue(player, "Hidden Nook", { RoomConfig.SecretNookText }, Color3.fromRGB(255, 214, 140))
		RoomService.pushState(player)
		return
	end

	if kind == "Drawing" then
		feedback(player, "sound", { name = "interact" })
		local complete = profile.flags.allRoomsComplete == true
		openDialogue(player, "Old Drawing", { complete and RoomConfig.DrawingComplete or RoomConfig.DrawingDefault }, Color3.fromRGB(190, 222, 255))
		return
	end

	if kind == "MemoryHall" then
		if profile.upgrades.memory_hall then
			feedback(player, "sound", { name = "ui_open" })
			feedback(player, "openMemories", {})
		else
			feedback(player, "sound", { name = "ui_close" })
			feedback(player, "toast", { text = "The Memory Hall is still dusty and dark. Restore it from the Restoration Stand.", icon = "hint" })
		end
		return
	end
end

function InteractionService.handleInteract(player, interactId)
	if type(interactId) ~= "string" or #interactId > 64 then
		return
	end
	if not DataService.getProfile(player) then
		return
	end
	local entry = registry[interactId]
	if not entry or entry.disabled then
		return
	end
	if not allowRequest(player) then
		return
	end
	if not withinRange(player, entry) then
		return
	end

	if entry.roomId then
		RoomService.handleInteract(player, entry)
		return
	end
	handleBuilding(player, entry)
end

remotes.Interact.OnServerEvent:Connect(function(player, interactId)
	local ok, err = pcall(InteractionService.handleInteract, player, interactId)
	if not ok then
		warn("[EVERROOM] Interact handler error: " .. tostring(err))
	end
end)

remotes.RestoreRequest.OnServerInvoke = function(player, upgradeId)
	if type(upgradeId) ~= "string" or #upgradeId > 40 then
		return false, "Unknown restoration."
	end
	local ok, success, message = pcall(ProgressionService.restore, player, upgradeId)
	if not ok then
		warn("[EVERROOM] Restore handler error: " .. tostring(success))
		return false, "Something went wrong. Please try again."
	end
	if success then
		feedback(player, "sound", { name = "restore" })
		feedback(player, "restoreSuccess", { upgradeId = upgradeId, message = message })
	end
	return success, message
end

remotes.PurchaseRequest.OnServerInvoke = function(player, itemId)
	local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
	if type(itemId) ~= "string" or #itemId > 40 then
		return false, "Unknown item."
	end
	local ok, success, message = pcall(PurchaseService.requestPurchase, player, itemId)
	if not ok then
		warn("[EVERROOM] Purchase handler error: " .. tostring(success))
		return false, "Something went wrong. Please try again."
	end
	return success, message
end

remotes.RequestState.OnServerInvoke = function(player)
	local state = ProgressionService.buildBaseState(player)
	if not state then
		return nil
	end
	local session = RoomService._sessions[player]
	if session then
		state.activeRoom = {
			id = session.roomId,
			name = session.cfg.name,
			number = session.cfg.number,
			objective = session.objective,
			progress = session.progress,
			total = session.total,
			hintUsed = session.hintsUsed > 0,
			finished = session.finished,
		}
	end
	return state
end

-- Clean up rate-limit state when players leave.
game:GetService("Players").PlayerRemoving:Connect(function(player)
	rateState[player] = nil
end)

return InteractionService
