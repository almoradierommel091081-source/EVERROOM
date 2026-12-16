--[[
	WorldBuilder
	Builds the whole EVERROOM world from Roblox parts:

	  EVERROOM_World/Building       - the three-floor home building
	  EVERROOM_World/RoomTemplates  - the ten room areas (far from the building)

	Returns a handle with:
		registry   - interactable lookup table (id -> entry)
		building   - building handle (lobby spawn, visuals, bookshelf reveal)
		rooms      - room handles registered with RoomService
]]

local Workspace = game:GetService("Workspace")

local BuildingBuilder = require(script.Parent:WaitForChild("BuildingBuilder"))
local RoomBuilder = require(script.Parent:WaitForChild("RoomBuilder"))

local WorldBuilder = {}

function WorldBuilder.build()
	-- Rebuild cleanly if build() is ever called twice (e.g. in Studio tests).
	local existing = Workspace:FindFirstChild("EVERROOM_World")
	if existing then
		existing:Destroy()
	end

	-- Remove the default Studio baseplate / spawn so players start inside the building.
	for _, inst in ipairs(Workspace:GetChildren()) do
		if inst:IsA("SpawnLocation") or inst.Name == "Baseplate" then
			inst:Destroy()
		end
	end

	local root = Instance.new("Folder")
	root.Name = "EVERROOM_World"
	root.Parent = Workspace

	local buildingRoot = Instance.new("Folder")
	buildingRoot.Name = "Building"
	buildingRoot.Parent = root

	local roomRoot = Instance.new("Folder")
	roomRoot.Name = "RoomTemplates"
	roomRoot.Parent = root

	local registry = {}
	local building = BuildingBuilder.build(buildingRoot, registry)
	local rooms = RoomBuilder.build(roomRoot, registry)

	return {
		root = root,
		registry = registry,
		building = building,
		rooms = rooms,
	}
end

return WorldBuilder
