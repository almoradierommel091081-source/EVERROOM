--[[
	AudioController
	Plays building music, room ambience and sound effects using the
	catalogue in AudioConfig.

	Every asset ID in AudioConfig starts empty (placeholder). Entries with
	an empty assetId are skipped silently, so the game runs fine without
	any audio configured. See docs/ASSET_SETUP.md.
]]

local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local AudioConfig = require(Modules:WaitForChild("AudioConfig"))
local ClientState = require(Modules:WaitForChild("ClientState"))

local settings = ClientState.Settings

local musicSound = Instance.new("Sound")
musicSound.Name = "EverroomMusic"
musicSound.Looped = true
musicSound.Volume = 0
musicSound.Parent = SoundService

local currentTrack = nil

local function musicTargetVolume(trackName)
	local entry = AudioConfig.get(trackName)
	if not entry then
		return 0
	end
	return entry.volume * (settings.MusicVolume or 0)
end

local function switchTrack(trackName)
	if trackName == currentTrack then
		return
	end
	currentTrack = trackName
	local entry = AudioConfig.get(trackName)
	if not entry or entry.assetId == "" then
		musicSound:Stop()
		return
	end
	local ok = pcall(function()
		musicSound.SoundId = entry.assetId
	end)
	if not ok then
		musicSound:Stop()
		return
	end
	musicSound.Volume = 0
	musicSound:Play()
	local tween = TweenService:Create(musicSound, TweenInfo.new(AudioConfig.FadeTime), { Volume = musicTargetVolume(trackName) })
	tween:Play()
end

local function playSfx(soundName, volumeOverride)
	local entry = AudioConfig.get(soundName)
	if not entry or entry.assetId == "" then
		return
	end
	local volume = (volumeOverride or entry.volume) * (settings.SFXVolume or 0)
	if volume <= 0.001 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "SFX_" .. tostring(soundName)
	sound.SoundId = entry.assetId
	sound.Volume = volume
	sound.Looped = false
	sound.Parent = SoundService
	sound:Play()
	task.delay(6, function()
		if sound then
			sound:Destroy()
		end
	end)
end

-- Preload configured audio (ignored when placeholders are still empty).
task.spawn(function()
	local toPreload = {}
	local anyConfigured = false
	for _, entry in pairs(AudioConfig.Sounds) do
		if type(entry.assetId) == "string" and entry.assetId ~= "" then
			anyConfigured = true
			table.insert(toPreload, entry.assetId)
		end
	end
	if anyConfigured then
		pcall(function()
			ContentProvider:PreloadAsync(toPreload)
		end)
	else
		print("[EVERROOM] Audio placeholders are empty. Add sound IDs in AudioConfig.lua (see docs/ASSET_SETUP.md).")
	end
end)

-- Music / ambience follows the current room.
ClientState.StateSignal:Connect(function(state)
	if state and state.activeRoom then
		switchTrack("ambience_" .. state.activeRoom.id)
	else
		switchTrack("music_building")
	end
end)

-- Volume slider updates.
ClientState.SettingsSignal:Connect(function()
	if currentTrack and musicSound.IsPlaying then
		local target = musicTargetVolume(currentTrack)
		TweenService:Create(musicSound, TweenInfo.new(0.2), { Volume = target }):Play()
	end
end)

ClientState.SoundSignal:Connect(function(soundName, volumeOverride)
	playSfx(soundName, volumeOverride)
end)
