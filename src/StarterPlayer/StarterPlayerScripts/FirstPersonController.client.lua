--[[
	FirstPersonController
	Comfortable first-person camera.

	* Camera is always Classic mode with zoom locked to 0.5 studs, which
	  gives a stable first-person view without the camera ever zooming out.
	* While playing, the mouse is locked to the centre. When a menu or
	  dialogue opens (a "modal"), the cursor is freed so buttons can be
	  clicked, and movement is paused.
	* Mouse sensitivity follows the Settings slider.
	* Touch devices use Roblox's built-in first-person controls (virtual
	  joystick + swipe to look).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ClientState = require(Modules:WaitForChild("ClientState"))

local player = Players.LocalPlayer

local DEFAULT_WALK_SPEED = 16
local DEFAULT_JUMP_POWER = 50
local BASE_MOUSE_SENSITIVITY = 1

local function applyCameraMode()
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 0.5
	player.CameraMaxZoomDistance = 0.5
end

local function getHumanoid()
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function applyMovementState()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if ClientState.isModalOpen() then
		humanoid.UseJumpPower = true
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
	else
		humanoid.UseJumpPower = true
		humanoid.WalkSpeed = DEFAULT_WALK_SPEED
		humanoid.JumpPower = DEFAULT_JUMP_POWER
	end
end

local function applyCursorMode()
	if ClientState.isModalOpen() then
		-- Free cursor for menus, dialogue and completion screens.
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	elseif not ClientState.IsTouch then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
	applyMovementState()
end

local function applySensitivity()
	local sensitivity = ClientState.Settings.Sensitivity or 1
	UserInputService.MouseDeltaSensitivity = math.clamp(BASE_MOUSE_SENSITIVITY * sensitivity, 0.2, 4)
end

applyCameraMode()
applyCursorMode()
applySensitivity()

player.CharacterAdded:Connect(function()
	task.wait(0.1)
	applyCameraMode()
	applyCursorMode()
end)

ClientState.CursorSignal:Connect(function()
	applyCursorMode()
end)

ClientState.SettingsSignal:Connect(function()
	applySensitivity()
end)

-- Keep the cursor in the right state if the window loses and regains focus.
UserInputService.WindowFocused:Connect(function()
	applyCursorMode()
end)
