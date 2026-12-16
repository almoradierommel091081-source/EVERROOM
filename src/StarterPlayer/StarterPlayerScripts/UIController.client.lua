--[[
	UIController
	Starts the shared client state (connects the remotes) and owns the
	soft fade transition that plays when the player moves between the
	building and a room.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local ClientState = require(Modules:WaitForChild("ClientState"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "EverroomFade"
gui.ResetOnSpawn = false
gui.DisplayOrder = 200
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local fade = Instance.new("Frame")
fade.Name = "Fade"
fade.Size = UDim2.fromScale(1, 1)
fade.BackgroundColor3 = Color3.fromRGB(20, 22, 44)
fade.BorderSizePixel = 0
fade.BackgroundTransparency = 1
fade.ZIndex = 10
fade.Active = false
fade.Parent = gui

-- Connect the remotes first, then let the other UI scripts read the state.
ClientState.start()

local busy = false
local function playFade()
	if busy then
		return
	end
	busy = true
	local outTween = TweenService:Create(fade, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.1 })
	outTween:Play()
	outTween.Completed:Wait()
	task.wait(0.06)
	local inTween = TweenService:Create(fade, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
	inTween:Play()
	inTween.Completed:Wait()
	busy = false
end

ClientState.FeedbackSignal:Connect(function(kind, data)
	if kind == "teleport" and not ClientState.Settings.ReduceMotion then
		task.spawn(playFade)
	end
end)
