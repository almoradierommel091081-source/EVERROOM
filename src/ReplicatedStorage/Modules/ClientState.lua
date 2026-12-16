--[[
	ClientState
	Shared client-side state hub. Every client script requires this same
	module instance, so it is the clean way for UI screens, the audio
	controller, the first-person controller and the interaction controller
	to talk to each other without tight coupling.

	It also owns the single connection to the server remotes:
	  * RequestState / StateChanged  -> public state snapshot
	  * RoomFeedback                 -> toasts, dialogue, screens, sounds
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Net = require(Modules:WaitForChild("Net"))
local AudioConfig = require(Modules:WaitForChild("AudioConfig"))

local ClientState = {}

ClientState.State = nil
ClientState.Remotes = nil
ClientState._started = false
ClientState._modals = {}
ClientState._prompt = nil

-- Player settings (session only; see docs/TESTING.md).
ClientState.Settings = {
	MusicVolume = AudioConfig.DefaultVolumes.Music,
	SFXVolume = AudioConfig.DefaultVolumes.SFX,
	Sensitivity = 1.0, -- 0.25 .. 2.0 multiplier for mouse delta
	ReduceMotion = false,
	ShowHints = true,
}

-- Signals (BindableEvents). Connect with :Connect(function(...) end).
ClientState.StateSignal = Instance.new("BindableEvent") -- (state)
ClientState.FeedbackSignal = Instance.new("BindableEvent") -- (kind, data)
ClientState.ScreenSignal = Instance.new("BindableEvent") -- (screenName, open, data)
ClientState.SoundSignal = Instance.new("BindableEvent") -- (soundName, volumeOverride?)
ClientState.CursorSignal = Instance.new("BindableEvent") -- (free: boolean)
ClientState.PromptSignal = Instance.new("BindableEvent") -- (promptText: string?, data?)
ClientState.SettingsSignal = Instance.new("BindableEvent") -- (settings)

ClientState.IsTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

function ClientState.start()
	if ClientState._started then
		return
	end
	ClientState._started = true

	task.spawn(function()
		local remotes = Net.clientGet(30)
		if not remotes then
			warn("[EVERROOM] Remotes were not found. Is the server running?")
			return
		end
		ClientState.Remotes = remotes

		remotes.StateChanged.OnClientEvent:Connect(function(state)
			ClientState.State = state
			ClientState.StateSignal:Fire(state)
			ClientState.FeedbackSignal:Fire("state", state)
		end)

		remotes.RoomFeedback.OnClientEvent:Connect(function(kind, data)
			if kind == "sound" then
				ClientState.playSound(data and data.name, data and data.volume)
				return
			end
			ClientState.FeedbackSignal:Fire(kind, data)
		end)

		local ok, state = pcall(function()
			return remotes.RequestState:InvokeServer()
		end)
		if ok and type(state) == "table" then
			ClientState.State = state
			ClientState.StateSignal:Fire(state)
		end
	end)
end

function ClientState.getState()
	return ClientState.State
end

-- Ask the server for a fresh snapshot.
function ClientState.refresh()
	if not ClientState.Remotes then
		return
	end
	task.spawn(function()
		local ok, state = pcall(function()
			return ClientState.Remotes.RequestState:InvokeServer()
		end)
		if ok and type(state) == "table" then
			ClientState.State = state
			ClientState.StateSignal:Fire(state)
		end
	end)
end

-- Play one of the sounds defined in AudioConfig (silently ignored if unset).
function ClientState.playSound(soundName, volumeOverride)
	if not soundName or soundName == "" then
		return
	end
	ClientState.SoundSignal:Fire(soundName, volumeOverride)
end

-- Modals: while any modal is open, the cursor is freed and movement pauses.
function ClientState.setModal(name, open)
	if open then
		ClientState._modals[name] = true
	else
		ClientState._modals[name] = nil
	end
	ClientState.CursorSignal:Fire(ClientState.isModalOpen())
end

function ClientState.isModalOpen()
	return next(ClientState._modals) ~= nil
end

function ClientState.closeAllModals()
	ClientState._modals = {}
	ClientState.CursorSignal:Fire(false)
end

-- Ask a screen to open or close. Screens listen to ScreenSignal.
function ClientState.setScreen(screenName, open, data)
	ClientState.ScreenSignal:Fire(screenName, open, data)
end

-- The interaction controller publishes the current prompt here.
function ClientState.setPrompt(promptText, data)
	ClientState._prompt = promptText
	ClientState.PromptSignal:Fire(promptText, data)
end

function ClientState.getPrompt()
	return ClientState._prompt
end

function ClientState.updateSettings(changes)
	for key, value in pairs(changes or {}) do
		ClientState.Settings[key] = value
	end
	ClientState.SettingsSignal:Fire(ClientState.Settings)
end

return ClientState
