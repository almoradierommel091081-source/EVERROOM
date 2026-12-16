--[[
	DataService
	Server-authoritative player data with DataStoreService.

	* Loads a versioned profile per player (with retries).
	* Falls back to a safe in-memory session when DataStore is unavailable.
	  A fallback session NEVER saves, so valid saved data is never replaced
	  by empty defaults.
	* Autosaves on an interval, saves on leave, and saves on important
	  events (room completion, restoration, purchases).
	* All DataStore calls are wrapped in pcall.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataConfig = require(Modules:WaitForChild("DataConfig"))
local TableUtil = require(Modules:WaitForChild("TableUtil"))

local DataService = {}

DataService.Sessions = {} -- [player] = session
DataService._onReady = nil
DataService._started = false

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DataConfig.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[EVERROOM] DataStore is not available:", result)
	end
end

local function keyFor(userId)
	return "Player_" .. tostring(userId)
end

-- Try to load a profile. Returns profile, err.
-- profile == nil means loading failed and the caller should use a fallback session.
local function loadProfile(userId)
	if not store then
		return nil, "datastore_unavailable"
	end
	local key = keyFor(userId)
	local lastErr = nil
	for attempt = 1, DataConfig.LoadRetries do
		local ok, result = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			if result == nil then
				-- New player: no saved data yet.
				return DataConfig.newProfile(), nil
			end
			local migrated, migratedOk = pcall(DataConfig.migrate, result)
			if migratedOk then
				return migrated, nil
			end
			lastErr = "migrate_failed: " .. tostring(migrated)
		else
			lastErr = result
		end
		if attempt < DataConfig.LoadRetries then
			task.wait(DataConfig.RetryDelay)
		end
	end
	return nil, lastErr
end

-- Save one session. Returns true on success.
local function saveSession(session, reason)
	if not session or not session.canSave or not session.loaded then
		return false
	end
	if not store then
		return false
	end
	local key = keyFor(session.userId)
	local snapshot = TableUtil.deepCopy(session.profile)
	local lastErr = nil
	for attempt = 1, DataConfig.SaveRetries do
		local ok, err = pcall(function()
			store:UpdateAsync(key, function(oldData)
				-- Last write from this server wins. Keep the version stamped.
				snapshot.version = DataConfig.CurrentVersion
				return snapshot
			end)
		end)
		if ok then
			session.dirty = false
			session.lastSaved = os.time()
			return true
		end
		lastErr = err
		if attempt < DataConfig.SaveRetries then
			task.wait(0.8)
		end
	end
	warn(string.format("[EVERROOM] Save failed for user %s (%s): %s", tostring(session.userId), tostring(reason), tostring(lastErr)))
	return false
end

-- Forward declaration: saves every active session.
local saveAllSessions

local function handleJoin(player)
	if DataService.Sessions[player] then
		return
	end
	local profile, loadErr = loadProfile(player.UserId)
	local session
	if profile then
		session = {
			player = player,
			userId = player.UserId,
			profile = profile,
			loaded = true,
			canSave = true,
			fallback = false,
			dirty = false,
			lastSaved = 0,
			joinedAt = os.time(),
		}
	else
		-- Safe fallback: the player can still play this session, but nothing is saved.
		warn(string.format("[EVERROOM] Load failed for user %s: %s. Using a fallback session without saving.", tostring(player.UserId), tostring(loadErr)))
		session = {
			player = player,
			userId = player.UserId,
			profile = DataConfig.newProfile(),
			loaded = true,
			canSave = false,
			fallback = true,
			dirty = false,
			lastSaved = 0,
			joinedAt = os.time(),
		}
	end
	if not player.Parent then
		-- Player left while loading.
		return
	end
	DataService.Sessions[player] = session
	if DataService._onReady then
		local ok, err = pcall(DataService._onReady, player, session)
		if not ok then
			warn("[EVERROOM] onReady failed for " .. player.Name .. ": " .. tostring(err))
		end
	end
end

local function handleLeave(player)
	local session = DataService.Sessions[player]
	if session then
		DataService.savePlayer(player, "leave")
		DataService.Sessions[player] = nil
	end
end

-- Public API -------------------------------------------------------------

function DataService.start(onReady)
	if DataService._started then
		return
	end
	DataService._started = true
	DataService._onReady = onReady

	Players.PlayerAdded:Connect(function(player)
		task.spawn(handleJoin, player)
	end)
	Players.PlayerRemoving:Connect(handleLeave)

	-- Players who joined before this script ran (rare, but possible in Studio).
	for _, player in ipairs(Players:GetPlayers()) do
		if not DataService.Sessions[player] then
			task.spawn(handleJoin, player)
		end
	end

	-- Autosave loop.
	task.spawn(function()
		while true do
			task.wait(DataConfig.AutosaveInterval)
			saveAllSessions("autosave")
		end
	end)

	-- Save everything on server shutdown.
	game:BindToClose(function()
		task.spawn(function()
			saveAllSessions("close")
		end)
		task.wait(1.5)
	end)
end

function DataService.getSession(player)
	return DataService.Sessions[player]
end

function DataService.getProfile(player)
	local session = DataService.Sessions[player]
	if session and session.loaded then
		return session.profile
	end
	return nil
end

function DataService.markDirty(player)
	local session = DataService.Sessions[player]
	if session then
		session.dirty = true
	end
end

function DataService.savePlayer(player, reason)
	local session = DataService.Sessions[player]
	if not session then
		return false
	end
	return saveSession(session, reason or "manual")
end

function DataService.isFallback(player)
	local session = DataService.Sessions[player]
	return session ~= nil and session.fallback == true
end

saveAllSessions = function(reason)
	for _, session in pairs(DataService.Sessions) do
		saveSession(session, reason or "all")
	end
end

function DataService.saveAll(reason)
	saveAllSessions(reason)
end

return DataService
