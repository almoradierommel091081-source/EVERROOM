--[[
	RoomService
	Owns room access, room sessions, per-room puzzle state, completion and
	the room-specific modules in ServerScriptService/World/Rooms.

	Each room module provides:
		build(b)                       -- creates geometry + interactables (WorldBuilder)
		start(ctx)                     -- resets the room for a new visit
		interact(ctx, entry)           -- handles an interaction inside the room
		onHidden(ctx, entry)           -- optional: extra effect when the hidden keepsake is found
		onLeave(ctx)                   -- optional: reset shared room visuals

	`ctx` is created here and gives the room module safe helpers only.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local RoomConfig = require(Modules:WaitForChild("RoomConfig"))
local RewardConfig = require(Modules:WaitForChild("RewardConfig"))
local Net = require(Modules:WaitForChild("Net"))
local RewardService = require(script.Parent:WaitForChild("RewardService"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))

local remotes = Net.serverSetup()

local RoomService = {}

RoomService._rooms = {} -- [roomId] = { module, objects, spawn, root }
RoomService._sessions = {} -- [player] = room session
RoomService._registry = {} -- [interactId] = entry

-- Root position (HumanoidRootPart) where players appear after leaving a room.
-- WorldBuilder overwrites this with the real lobby spawn.
RoomService.LobbySpawn = CFrame.new(0, 4, 22)

function RoomService.setRegistry(registry)
	RoomService._registry = registry
end

function RoomService.registerRoom(roomId, data)
	RoomService._rooms[roomId] = data
end

local function feedback(player, kind, data)
	if player and player.Parent then
		remotes.RoomFeedback:FireClient(player, kind, data)
	end
end

local function setDisabled(entry, disabled)
	if not entry then
		return
	end
	entry.disabled = disabled == true
	if entry.part and entry.part.Parent then
		entry.part:SetAttribute("Disabled", entry.disabled)
	end
end

--[[
	Push the full public state snapshot to one player.
	Includes the active room objective/progress when the player is in a room.
]]
function RoomService.pushState(player)
	if not player or not player.Parent then
		return
	end
	local state = ProgressionService.buildBaseState(player)
	if not state then
		return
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
	remotes.StateChanged:FireClient(player, state)
end

-- Teleport a player's character. Returns false when the character is missing.
local function teleportPlayer(player, cf)
	local character = player.Character
	if not character then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		local deadline = os.clock() + 5
		while os.clock() < deadline do
			task.wait(0.1)
			character = player.Character
			root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				break
			end
		end
	end
	if not (root and root:IsA("BasePart")) then
		return false
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(cf)
	return true
end

local function makeContext(player, session)
	local ctx = {}
	ctx.player = player
	ctx.session = session
	ctx.cfg = session.cfg
	ctx.objects = session.room.objects

	function ctx.entry(id)
		return RoomService._registry[id]
	end

	function ctx.part(id)
		local entry = RoomService._registry[id]
		return entry and entry.part or nil
	end

	function ctx.setDisabled(id, disabled)
		setDisabled(RoomService._registry[id], disabled)
	end

	function ctx.setPrompt(id, text)
		local entry = RoomService._registry[id]
		if entry then
			entry.prompt = text
			if entry.part and entry.part.Parent then
				entry.part:SetAttribute("Prompt", text)
			end
		end
	end

	function ctx.setProgress(progress, total)
		session.progress = progress
		if total then
			session.total = total
		end
		RoomService.pushState(player)
	end

	function ctx.setObjectiveText(text)
		session.objective = text
		RoomService.pushState(player)
	end

	function ctx.toast(text, icon)
		feedback(player, "toast", { text = text, icon = icon })
	end

	function ctx.feedback(kind, data)
		feedback(player, kind, data)
	end

	function ctx.sound(name, volume)
		feedback(player, "sound", { name = name, volume = volume })
	end

	function ctx.mistake()
		session.mistakes = session.mistakes + 1
	end

	function ctx.complete(extra)
		RoomService._complete(player, session, extra)
	end

	function ctx.push()
		RoomService.pushState(player)
	end

	return ctx
end

-- Enter a room. Returns ok, errorCode.
function RoomService.enterRoom(player, roomId)
	local cfg = RoomConfig.get(roomId)
	local room = RoomService._rooms[roomId]
	if not cfg or not room then
		return false, "unknown_room"
	end
	if RoomService._sessions[player] then
		return false, "already_in_room"
	end
	local allowed = ProgressionService.canEnterRoom(player, roomId)
	if not allowed then
		return false, "locked"
	end
	if not teleportPlayer(player, room.spawn) then
		return false, "no_character"
	end

	local session = {
		roomId = roomId,
		cfg = cfg,
		room = room,
		module = room.module,
		startedAt = os.clock(),
		progress = 0,
		total = cfg.total,
		objective = cfg.objective,
		mistakes = 0,
		hintsUsed = 0,
		data = {},
		finished = false,
		completedThisVisit = false,
	}
	RoomService._sessions[player] = session
	session.ctx = makeContext(player, session)

	if room.module.start then
		local ok, err = pcall(room.module.start, session.ctx)
		if not ok then
			warn("[EVERROOM] room start failed (" .. roomId .. "): " .. tostring(err))
		end
	end

	feedback(player, "teleport", { roomId = roomId })
	feedback(player, "sound", { name = "door_open" })
	RoomService.pushState(player)
	return true
end

-- Return to the building lobby and end the room session.
function RoomService.leaveRoom(player)
	local session = RoomService._sessions[player]
	if not session then
		return
	end
	if session.module.onLeave then
		local ok, err = pcall(session.module.onLeave, session.ctx)
		if not ok then
			warn("[EVERROOM] room onLeave failed (" .. session.roomId .. "): " .. tostring(err))
		end
	end
	RoomService._sessions[player] = nil
	teleportPlayer(player, RoomService.LobbySpawn)
	feedback(player, "teleport", { roomId = nil })
	feedback(player, "sound", { name = "ui_close" })
	RoomService.pushState(player)
end

function RoomService.getActiveRoom(player)
	local session = RoomService._sessions[player]
	return session and session.roomId or nil
end

function RoomService.isInRoom(player)
	return RoomService._sessions[player] ~= nil
end

-- Handle an interaction with an object inside a room.
function RoomService.handleInteract(player, entry)
	local session = RoomService._sessions[player]
	if not session or session.roomId ~= entry.roomId then
		return
	end
	local ctx = session.ctx
	local cfg = session.cfg

	if entry.kind == "Exit" then
		RoomService.leaveRoom(player)
		return
	end

	if entry.kind == "Hint" then
		if session.finished then
			return
		end
		session.hintsUsed = session.hintsUsed + 1
		ctx.toast(cfg.hint, "hint")
		ctx.sound("ui_open")
		RoomService.pushState(player)
		return
	end

	if entry.kind == "Hidden" then
		local result = RewardService.awardHidden(player, session.roomId)
		if result and result.new then
			setDisabled(entry, true)
			ctx.toast(string.format("Hidden keepsake found: %s  (+%d Starbits)", cfg.hiddenName, result.starbits), "star")
			ctx.sound("hidden_find")
			if session.module.onHidden then
				local ok, err = pcall(session.module.onHidden, ctx, entry)
				if not ok then
					warn("[EVERROOM] room onHidden failed (" .. session.roomId .. "): " .. tostring(err))
				end
			end
			RoomService.pushState(player)
		end
		return
	end

	if session.module.interact then
		local ok, err = pcall(session.module.interact, ctx, entry)
		if not ok then
			warn("[EVERROOM] room interact failed (" .. session.roomId .. "): " .. tostring(err))
		end
	end
end

-- Complete a room session (called by room modules through ctx.complete()).
function RoomService._complete(player, session, extra)
	if session.finished then
		return
	end
	session.finished = true

	local cfg = session.cfg
	local elapsed = os.clock() - session.startedAt
	local masteryCfg = cfg.mastery
	local masteryAchieved = true
	if masteryCfg then
		if masteryCfg.kind == "timeLimit" then
			masteryAchieved = elapsed <= masteryCfg.value
		elseif masteryCfg.kind == "noMistakes" then
			masteryAchieved = session.mistakes == 0
		elseif masteryCfg.kind == "noHint" then
			masteryAchieved = session.hintsUsed == 0
		end
	end

	local result = RewardService.awardRoomComplete(player, session.roomId, {
		masteryAchieved = masteryAchieved,
		elapsed = elapsed,
	})
	if not result then
		session.finished = false
		return
	end
	session.completedThisVisit = true

	-- Update shared building visuals (e.g. the drawing changes after 10 rooms).
	ProgressionService.applyVisualsFor(player)

	local payload = {
		roomId = session.roomId,
		name = cfg.name,
		number = cfg.number,
		memoryId = cfg.memoryId,
		memoryName = cfg.memoryName,
		memoryColor = cfg.memoryColor,
		isFirst = result.isFirstCompletion,
		memoryNew = result.memoryNew,
		earned = result.starbits,
		rewardFirst = result.rewardFirst,
		rewardReplay = result.rewardReplay,
		replayCapped = result.replayCapped,
		stars = result.stars,
		masteryAchieved = result.masteryAchieved,
		masteryNew = result.masteryNew,
		masteryLabel = masteryCfg and masteryCfg.label or nil,
		elapsed = elapsed,
		memoriesCount = result.memoriesCount,
		completedRooms = result.completedRooms,
		totalRooms = #RoomConfig.Order,
		isFinale = session.roomId == "moonlight_attic" and result.isFirstCompletion,
	}
	if type(extra) == "table" then
		for key, value in pairs(extra) do
			if payload[key] == nil then
				payload[key] = value
			end
		end
	end

	feedback(player, "roomComplete", payload)
	RoomService.pushState(player)
end

-- Called by MainServer once the player's data is ready.
function RoomService.onPlayerReady(player)
	-- If the character respawns while in a room, put it back in the room.
	player.CharacterAdded:Connect(function()
		local session = RoomService._sessions[player]
		if session then
			task.wait(0.25)
			teleportPlayer(player, session.room.spawn)
		end
	end)
	RoomService.pushState(player)
end

Players.PlayerRemoving:Connect(function(player)
	RoomService._sessions[player] = nil
end)

-- Client actions: leave room, close etc.
remotes.RoomAction.OnServerEvent:Connect(function(player, action)
	if type(action) ~= "string" then
		return
	end
	if action == "LeaveRoom" then
		RoomService.leaveRoom(player)
	end
end)

RoomService.RewardConfig = RewardConfig

return RoomService
