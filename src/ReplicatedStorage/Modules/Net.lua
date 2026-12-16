--[[
	Net
	Names and lookup helpers for the remote objects created by the server.
	Every remote lives inside ReplicatedStorage/Remotes.
]]

local Net = {}

Net.RemoteNames = {
	-- RemoteFunction: returns the player's public state snapshot.
	RequestState = "RequestState",
	-- RemoteEvent (server -> client): public state snapshot.
	StateChanged = "StateChanged",
	-- RemoteEvent (client -> server): (interactId) player interacts with an object.
	Interact = "Interact",
	-- RemoteEvent (client -> server): (action, payload) room/session actions.
	RoomAction = "RoomAction",
	-- RemoteEvent (server -> client): (kind, data) feedback, toasts, dialogue, screens, sounds.
	RoomFeedback = "RoomFeedback",
	-- RemoteFunction (client -> server): (upgradeId) -> (ok, message)
	RestoreRequest = "RestoreRequest",
	-- RemoteFunction (client -> server): (cosmeticId) -> (ok, message)
	PurchaseRequest = "PurchaseRequest",
}

-- Server: create the Remotes folder and all remote objects (idempotent).
function Net.serverSetup()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	local remotes = {}
	for key, name in pairs(Net.RemoteNames) do
		local remote = folder:FindFirstChild(name)
		if not remote then
			local isFunction = key == "RequestState" or key == "RestoreRequest" or key == "PurchaseRequest"
			remote = Instance.new(isFunction and "RemoteFunction" or "RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		remotes[key] = remote
	end
	return remotes
end

-- Client: wait until the server has created all remotes.
function Net.clientGet(timeout)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local folder = ReplicatedStorage:WaitForChild("Remotes", timeout or 30)
	if not folder then
		return nil
	end
	local remotes = {}
	for key, name in pairs(Net.RemoteNames) do
		local remote = folder:WaitForChild(name, timeout or 30)
		if not remote then
			return nil
		end
		remotes[key] = remote
	end
	return remotes
end

return Net
