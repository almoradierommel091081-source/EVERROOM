--[[
	PurchaseService
	Safe, cosmetic-only purchase handling.

	* Nothing here sells gameplay. Paid items only add cosmetic flags to
	  the profile.
	* IDs are placeholders (0) in CosmeticsConfig. While an ID is 0, the
	  game runs normally and the purchase buttons politely say that the
	  extra is not available yet.
	* Developer product receipts are validated and granted on the server
	  only (ProcessReceipt). Game Pass ownership is re-checked on the server.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CosmeticsConfig = require(Modules:WaitForChild("CosmeticsConfig"))
local Net = require(Modules:WaitForChild("Net"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local remotes = Net.serverSetup()
local PurchaseService = {}

local function feedback(player, kind, data)
	if player and player.Parent then
		remotes.RoomFeedback:FireClient(player, kind, data)
	end
end

local function pushState(player)
	local pusher = PurchaseService._statePusher
	if pusher then
		pusher(player)
	end
end

-- Grant cosmetic flags to a profile (server-side only).
local function grantItem(player, item)
	local profile = DataService.getProfile(player)
	if not profile then
		return false, "not_ready"
	end
	local changed = false
	for _, grant in ipairs(item.grants) do
		if not profile.cosmetics[grant] then
			profile.cosmetics[grant] = true
			changed = true
		end
	end
	if changed then
		DataService.markDirty(player)
		DataService.savePlayer(player, "purchase")
		pushState(player)
		feedback(player, "toast", { text = item.name .. " added! Thank you for supporting EVERROOM.", icon = "gift" })
	end
	return true
end

local function ownsItem(profile, item)
	if not profile then
		return false
	end
	for _, grant in ipairs(item.grants) do
		if not profile.cosmetics[grant] then
			return false
		end
	end
	return true
end

-- Client asks to open the Roblox purchase prompt for a cosmetic item.
function PurchaseService.requestPurchase(player, itemId)
	local item = CosmeticsConfig.get(itemId)
	if not item then
		return false, "Unknown item."
	end
	local profile = DataService.getProfile(player)
	if not profile then
		return false, "Your data is still loading. Try again in a moment."
	end
	if ownsItem(profile, item) then
		return false, "You already own this."
	end
	if not CosmeticsConfig.isConfigured(itemId) then
		return false, "This extra is not available yet. (No Roblox ID is configured.)"
	end
	if item.productType == "GamePass" then
		local ok, err = pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, item.robuxId)
		end)
		if not ok then
			warn("[EVERROOM] PromptGamePassPurchase failed:", err)
			return false, "Could not open the Roblox purchase window."
		end
		return true, "Opening the Roblox purchase window..."
	else
		local ok, err = pcall(function()
			MarketplaceService:PromptProductPurchase(player, item.robuxId)
		end)
		if not ok then
			warn("[EVERROOM] PromptProductPurchase failed:", err)
			return false, "Could not open the Roblox purchase window."
		end
		return true, "Opening the Roblox purchase window..."
	end
end

-- Developer Product receipt handling (server-side validation).
local function processReceipt(receiptInfo)
	local productId = receiptInfo.ProductId
	local item = CosmeticsConfig.findByRobuxId("DeveloperProduct", productId)
	if not item then
		warn("[EVERROOM] Receipt for unknown product:", tostring(productId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = DataService.getProfile(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Idempotent: if everything is already granted, just confirm the receipt.
	if ownsItem(profile, item) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local ok, granted = grantItem(player, item)
	if not ok or not granted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- Make sure the save reaches the DataStore before confirming the purchase.
	DataService.savePlayer(player, "receipt")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- When a Game Pass prompt finishes, re-check ownership on the server.
local function onPromptFinished(player, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	local item = CosmeticsConfig.findByRobuxId("GamePass", passId)
	if not item then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if ok and owns then
		grantItem(player, item)
	end
end

function PurchaseService.start(statePusher)
	PurchaseService._statePusher = statePusher
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPromptFinished)
end

-- Give returning supporters their Game Pass cosmetics (server check).
function PurchaseService.onPlayerReady(player)
	task.spawn(function()
		for _, itemId in ipairs(CosmeticsConfig.Order) do
			local item = CosmeticsConfig.get(itemId)
			if item and item.productType == "GamePass" and CosmeticsConfig.isConfigured(itemId) then
				local profile = DataService.getProfile(player)
				if profile and not ownsItem(profile, item) then
					local ok, owns = pcall(function()
						return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.robuxId)
					end)
					if ok and owns and player.Parent then
						grantItem(player, item)
					end
				end
			end
		end
	end)
end

return PurchaseService
