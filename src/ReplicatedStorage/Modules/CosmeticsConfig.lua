--[[
	CosmeticsConfig
	Optional cosmetic purchases. These are the ONLY paid items in EVERROOM
	and none of them affect gameplay, rooms, rewards, or progression.

	Prices below are PROPOSALS, not verified final Roblox prices.

	Roblox IDs are intentionally 0 (placeholders). The game works fully
	without them. See docs/ASSET_SETUP.md for how to create the passes and
	developer products and paste their real IDs here.
]]

local CosmeticsConfig = {}

CosmeticsConfig.PricesArePlaceholders = true

CosmeticsConfig.Items = {
	supporter_pass = {
		id = "supporter_pass",
		name = "Supporter Pass",
		description = "A warm thank-you badge, a soft pastel door theme and a golden Mallow glow.",
		priceRobux = 99,
		productType = "GamePass",
		robuxId = 0, -- PLACEHOLDER: paste the Game Pass ID
		grants = { "supporter_badge", "door_theme_pastel", "mallow_glow_gold" },
		cosmetic = true,
	},
	premium_decor = {
		id = "premium_decor",
		name = "Premium Building Decorations",
		description = "Extra cozy decorations for the EVERROOM building. Purely visual.",
		priceRobux = 149,
		productType = "GamePass",
		robuxId = 0, -- PLACEHOLDER: paste the Game Pass ID
		grants = { "decor_premium", "door_theme_starry" },
		cosmetic = true,
	},
	mallow_accessories = {
		id = "mallow_accessories",
		name = "Exclusive Mallow Accessories",
		description = "Cute accessories for Mallow: a tiny scarf and a star hairclip.",
		priceRobux = 79,
		productType = "GamePass",
		robuxId = 0, -- PLACEHOLDER: paste the Game Pass ID
		grants = { "mallow_scarf", "mallow_star_clip" },
		cosmetic = true,
	},
	door_themes = {
		id = "door_themes",
		name = "Special Door Themes",
		description = "Extra decorative door trims for the doors of EVERROOM.",
		priceRobux = 99,
		productType = "GamePass",
		robuxId = 0, -- PLACEHOLDER: paste the Game Pass ID
		grants = { "door_theme_rainbow", "door_theme_midnight" },
		cosmetic = true,
	},
	cosmetic_bundle = {
		id = "cosmetic_bundle",
		name = "Cosmetic Bundle",
		description = "Everything cosmetic in one cozy bundle.",
		priceRobux = 199,
		productType = "DeveloperProduct",
		robuxId = 0, -- PLACEHOLDER: paste the Developer Product ID
		grants = {
			"supporter_badge",
			"door_theme_pastel",
			"mallow_glow_gold",
			"decor_premium",
			"door_theme_starry",
			"mallow_scarf",
			"mallow_star_clip",
			"door_theme_rainbow",
			"door_theme_midnight",
		},
		cosmetic = true,
	},
}

CosmeticsConfig.Order = { "supporter_pass", "premium_decor", "mallow_accessories", "door_themes", "cosmetic_bundle" }

function CosmeticsConfig.get(itemId)
	return CosmeticsConfig.Items[itemId]
end

function CosmeticsConfig.isConfigured(itemId)
	local item = CosmeticsConfig.Items[itemId]
	return item ~= nil and type(item.robuxId) == "number" and item.robuxId > 0
end

-- Find the item that owns a Game Pass or Developer Product ID.
function CosmeticsConfig.findByRobuxId(productType, robuxId)
	if type(robuxId) ~= "number" or robuxId <= 0 then
		return nil
	end
	for _, item in pairs(CosmeticsConfig.Items) do
		if item.productType == productType and item.robuxId == robuxId then
			return item
		end
	end
	return nil
end

return CosmeticsConfig
