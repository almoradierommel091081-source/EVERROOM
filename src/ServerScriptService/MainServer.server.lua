--[[
	MainServer
	Server entry point for EVERROOM.

	Start-up order:
	  1. Create the remote objects.
	  2. Load the services.
	  3. Build the world (building + ten rooms) and register interactables.
	  4. Start player data loading; when a player is ready, wire up
	     progression, purchases and the first state snapshot.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local Net = require(Modules:WaitForChild("Net"))

-- 1. Remotes first, so every service can grab them immediately.
Net.serverSetup()

-- 2. Services
local DataService = require(ServerScriptService:WaitForChild("DataService"))
local RewardService = require(ServerScriptService:WaitForChild("RewardService"))
local ProgressionService = require(ServerScriptService:WaitForChild("ProgressionService"))
local RoomService = require(ServerScriptService:WaitForChild("RoomService"))
local InteractionService = require(ServerScriptService:WaitForChild("InteractionService"))
local PurchaseService = require(ServerScriptService:WaitForChild("PurchaseService"))
local WorldBuilder = require(ServerScriptService:WaitForChild("World"):WaitForChild("WorldBuilder"))

-- 3. Build the building and all ten rooms.
local world = WorldBuilder.build()

RoomService.setRegistry(world.registry)
RoomService.LobbySpawn = world.building.lobbySpawn
InteractionService.setRegistry(world.registry)
InteractionService.setWorldHooks({
	revealBookshelf = world.building.revealBookshelf,
})
ProgressionService.setVisualApplier(world.building.applyRestoration)
ProgressionService.setStatePusher(function(player)
	RoomService.pushState(player)
end)

-- 4. Purchases (cosmetic only, safe placeholder IDs).
PurchaseService.start(function(player)
	RoomService.pushState(player)
end)

-- 5. Player data
DataService.start(function(player, session)
	ProgressionService.onPlayerReady(player)
	PurchaseService.onPlayerReady(player)
	RoomService.onPlayerReady(player)

	if session.fallback then
		local remotes = Net.serverSetup()
		remotes.RoomFeedback:FireClient(player, "toast", {
			text = "Saving is unavailable right now. You can play, but progress may not be kept this session.",
			icon = "hint",
		})
	end

	-- Tell clients the world is ready.
	local remotes = Net.serverSetup()
	remotes.RoomFeedback:FireClient(player, "worldReady", { building = world.info })
end)

local interactableCount = 0
for _ in pairs(world.registry) do
	interactableCount = interactableCount + 1
end
print(string.format("[EVERROOM] Server ready: %d interactables, %d players so far.", interactableCount, #Players:GetPlayers()))

-- Keep references so all loaded services stay alive with the server script.
MainServerServices = {
	DataService = DataService,
	RewardService = RewardService,
	ProgressionService = ProgressionService,
	RoomService = RoomService,
	InteractionService = InteractionService,
	PurchaseService = PurchaseService,
}
