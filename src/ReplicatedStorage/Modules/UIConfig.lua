--[[
	UIConfig
	Shared colors, fonts and sizes for the cozy EVERROOM interface.
]]

local UIConfig = {}

UIConfig.Palette = {
	Navy = Color3.fromRGB(38, 42, 74), -- main readable text
	NavySoft = Color3.fromRGB(96, 100, 146),
	Cream = Color3.fromRGB(255, 249, 238),
	Panel = Color3.fromRGB(255, 251, 244),
	PanelSoft = Color3.fromRGB(245, 240, 255),
	Pink = Color3.fromRGB(255, 196, 210),
	PinkSoft = Color3.fromRGB(255, 226, 234),
	Blue = Color3.fromRGB(184, 224, 255),
	BlueSoft = Color3.fromRGB(224, 242, 255),
	Lavender = Color3.fromRGB(214, 200, 255),
	LavenderSoft = Color3.fromRGB(236, 229, 255),
	Mint = Color3.fromRGB(190, 236, 216),
	MintSoft = Color3.fromRGB(227, 247, 238),
	Gold = Color3.fromRGB(255, 203, 112),
	GoldDeep = Color3.fromRGB(206, 142, 48),
	Cyan = Color3.fromRGB(140, 224, 240),
	CyanDeep = Color3.fromRGB(46, 150, 182),
	White = Color3.fromRGB(255, 255, 255),
	Overlay = Color3.fromRGB(26, 28, 54),
	Shadow = Color3.fromRGB(38, 42, 74),
	Success = Color3.fromRGB(116, 208, 158),
	Fail = Color3.fromRGB(255, 146, 158),
	Disabled = Color3.fromRGB(196, 198, 214),
}

UIConfig.Fonts = {
	Title = Enum.Font.FredokaOne,
	Body = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
}

UIConfig.Corner = {
	Small = UDim.new(0, 10),
	Medium = UDim.new(0, 16),
	Large = UDim.new(0, 24),
	Pill = UDim.new(1, 0),
}

-- Transparencies / sizes shared by several screens.
UIConfig.BackdropTransparency = 0.35
UIConfig.PanelStrokeTransparency = 0.55

return UIConfig
