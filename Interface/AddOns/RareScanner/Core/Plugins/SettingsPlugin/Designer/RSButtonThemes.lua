-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")

local Art = RSButtonStyles.CreateArt
local Panel = RSButtonStyles.CreatePanel
local Merge = RSButtonStyles.Merge
local CopyTable = RSButtonStyles.CopyTable

local function Derive(changes, target)
	local style = target or CopyTable(RSButtonStyles.PRESETS.classic)
	for k, v in pairs(changes) do
		if (type(v) == "table" and type(style[k]) == "table" and #v == 0) then
			Derive(v, style[k])
		else
			style[k] = type(v) == "table" and CopyTable(v) or v
		end
	end
	return style
end

local GOLD = { 1, 0.82, 0.3, 1 }
local WHITE = { 1, 1, 1, 1 }
local NARROW_FONT = "Arial Narrow"
local NO_BAR = Art("none", nil, { 1, 1, 1, 0.8 }, { height = 10 })

local function BoxArrows(color, backgroundColor, borderColor)
	return {
		key = "chevron", color = color, iconScale = 0.65, width = 22, height = 30, x = 11, y = 0,
		background = Art("rs", "roundedsmall", backgroundColor, { size = 8 }),
		border = Art("rs", "linesmall", borderColor, { size = 8 }),
	}
end

local function CounterBox(size, x, text, background, border)
	return Merge({ show = true, counterFormat = "short", width = size, height = size, justify = "CENTER", point = "LEFT", relativePoint = "RIGHT", x = x, y = 0,
		background = background, border = border }, text)
end

local function LightLine(x, y, width, color, isLeft)
	local transparent = { color[1], color[2], color[3], 0 }
	return Panel(x, y, width, 2, Art("color", nil, isLeft and transparent or color, { gradient = true, gradientColor = isLeft and color or transparent }))
end

local SLATE_LINE = { 0.36, 0.43, 0.5, 1 }
local INSET = { 0.05, 0.07, 0.09, 0.96 }

local function Slate(size, extra)
	return Art("rs", "rounded", { 0.11, 0.14, 0.18, 0.98 }, Merge({ gradient = true, gradientColor = { 0.2, 0.24, 0.29, 0.98 }, orientation = "VERTICAL", size = size }, extra))
end

local function SlateLine(size, extra)
	return Art("rs", "line", SLATE_LINE, Merge({ size = size }, extra))
end

local function Inset(size, inset)
	return Art("rs", "rounded", INSET, { size = size, inset = inset })
end

local function RedButton(x, y, width, height, point, fontSize)
	return { iconType = "none", text = { show = true, font = NARROW_FONT, size = fontSize or 11 }, point = point, relativePoint = point, x = x, y = y, width = width, height = height,
		background = Art("rs", "roundedsmall", { 0.36, 0.08, 0.06, 1 }, { gradient = true, gradientColor = { 0.62, 0.17, 0.12, 1 }, orientation = "VERTICAL", size = 6 }),
		border = Art("rs", "linesmall", { 0.8, 0.36, 0.28, 0.9 }, { size = 6 }) }
end

local GREEN_BUTTON = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 10 },
	background = Art("rs", "roundedsmall", { 0.1, 0.3, 0.14, 1 }, { size = 6 }), border = Art("rs", "linesmall", { 0.3, 0.6, 0.35, 0.9 }, { size = 6 }) }

local function RedClose(x, y, size, point)
	return { iconType = "game", iconKey = "xbold", iconColor = { 1, 0.88, 0.6, 1 }, iconScale = 0.6, point = point, relativePoint = point, x = x, y = y, width = size, height = size,
		background = Art("rs", "roundedsmall", { 0.42, 0.1, 0.07, 1 }, { size = 5 }), border = Art("rs", "linesmall", { 0.8, 0.45, 0.3, 1 }, { size = 5 }) }
end

local ROSE = { 0.95, 0.32, 0.36, 1 }

local function Wanted(background, border, shadow)
	return {
		background = Merge(Art("rs", "rounded", { 0.16, 0.03, 0.05, 0.98 }, { gradient = true, gradientColor = { 0.42, 0.08, 0.12, 0.98 }, orientation = "VERTICAL" }), background),
		border = Merge(Art("rs", "line", ROSE, { hoverColor = { 1, 0.7, 0.65, 1 } }), border),
		shadow = Merge(Art("rs", "soft", { 0.95, 0.1, 0.16, 0.85 }, { size = 14 }), shadow),
	}
end

local function Small(name, atlas, wantedAtlas, width, height, changes)
	local style = {
		name = name,
		frame = { width = width, height = height, background = Art("game", atlas, nil, { stretch = true }), border = Art("none", "line", nil, { hoverColor = WHITE }) },
		title = { size = 13, width = width - 40, bar = NO_BAR },
		subtitle = { size = 10, width = width - 70, x = 0 },
		wanted = { background = Art("game", wantedAtlas, nil, { stretch = true }) },
	}
	return Derive(changes, Derive(style))
end

local function RedLight(size, extraWidth, extraHeight, radius)
	return Art("rs", "soft", { 1, 0.1, 0.14, 0.9 }, { size = size, extraWidth = extraWidth, extraHeight = extraHeight, radius = radius or 4 })
end

local TITLE_BOX = Art("rs", "rounded", { 0.6, 0.7, 0.8, 0.1 }, { size = 6 })

local CONNECTOR = Art("color", nil, { 0.36, 0.42, 0.49, 1 })

local PRESETS = {
	darkglass = Derive({
		name = "Dark glass",
		wanted = Wanted({ size = 12, color = { 0.16, 0.03, 0.06, 0.92 } }, { size = 12 }, { radius = 10 }),
		frame = {
			width = 330, height = 144,
			background = Art("rs", "rounded", { 0.08, 0.14, 0.18, 0.9 }, { gradient = true, gradientColor = { 0.14, 0.18, 0.24, 0.9 }, orientation = "VERTICAL", size = 12 }),
			border = Art("rs", "line", { 0.36, 0.46, 0.56, 0.9 }, { size = 12, hoverColor = { 0.5, 0.85, 1, 1 } }),
			shadow = Art("rs", "soft", { 0, 0, 0, 0.6 }, { size = 12, radius = 10 }),
		},
		title = { font = NARROW_FONT, size = 17, color = GOLD, justify = "LEFT", width = 160, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 147, y = -11, bar = NO_BAR },
		subtitle = { font = NARROW_FONT, size = 11, color = { 0.78, 0.82, 0.86, 1 }, justify = "LEFT", width = 170, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 147, y = -31 },
		model = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 13, y = -13, width = 122, height = 118,
			background = Art("rs", "rounded", { 0.1, 0.4, 0.48, 0.9 }, { gradient = true, gradientColor = { 0.07, 0.12, 0.17, 0.9 }, orientation = "VERTICAL", size = 8 }),
			border = Art("rs", "line", { 0.42, 0.54, 0.62, 0.8 }, { size = 8 }) },
		arrows = BoxArrows({ 0.9, 0.95, 1, 1 }, { 0.13, 0.18, 0.23, 1 }, { 0.36, 0.46, 0.56, 1 }),
		loot = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 145, y = -48, iconSize = 23, spacing = 5, iconShape = "rounded", rarityBorder = true, perRow = 6, max = 9 },
		lootCounter = { show = true, font = NARROW_FONT, size = 11, color = { 0.85, 0.9, 0.95, 1 }, width = 60, height = 18, point = "LEFT", relativePoint = "TOPLEFT", x = 88, y = -42,
			background = Art("rs", "circle", { 0.05, 0.09, 0.13, 0.7 }), border = Art("rs", "circle", { 0.42, 0.54, 0.62, 0.7 }) },
		navCounter = { show = true, font = NARROW_FONT, size = 10, width = 36, height = 15, point = "CENTER", relativePoint = "TOPLEFT", x = 74, y = -120,
			background = Art("rs", "circle", { 0.05, 0.09, 0.13, 0.8 }), border = Art("rs", "circle", { 0.42, 0.54, 0.62, 0.7 }) },
		panel1 = LightLine(65, 1, 100, { 0.45, 0.9, 1, 0.9 }, true),
		panel2 = LightLine(165, 1, 100, { 0.45, 0.9, 1, 0.9 }, false),
		panel3 = LightLine(65, -143, 100, { 1, 0.72, 0.25, 0.9 }, true),
		panel4 = LightLine(165, -143, 100, { 1, 0.72, 0.25, 0.9 }, false),
		close = { iconType = "game", iconKey = "x", iconColor = { 0.8, 0.84, 0.88, 1 }, point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -10, y = -10, width = 13, height = 13 },
		stop = { iconType = "game", iconKey = "filter", iconColor = { 0.9, 0.94, 0.98, 1 }, iconScale = 0.5, text = { show = true, font = NARROW_FONT, size = 12 },
			point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 147, y = 13, width = 80, height = 21,
			background = Art("rs", "roundedsmall", { 0.24, 0.32, 0.38, 0.95 }, { size = 8 }), border = Art("rs", "linesmall", { 0.5, 0.6, 0.68, 0.9 }, { size = 8 }) },
		resume = { iconType = "game", iconKey = "undo", iconColor = { 0.7, 1, 0.75, 1 }, iconScale = 0.5, text = { show = true, font = NARROW_FONT, size = 12 },
			background = Art("rs", "roundedsmall", { 0.14, 0.34, 0.24, 0.95 }, { size = 8 }), border = Art("rs", "linesmall", { 0.4, 0.7, 0.5, 0.9 }, { size = 8 }) },
	}),
	flat = Derive({
		name = "Flat",
		wanted = { background = Art("color", nil, { 0.04, 0.02, 0.03, 0.97 }, { gradient = true, gradientColor = { 0.3, 0.04, 0.08, 0.97 }, inset = 1 }), border = Art("game", "pixel", ROSE, { size = 1, hoverColor = WHITE }) },
		frame = {
			width = 330, height = 144,
			background = Art("color", nil, { 0.05, 0.05, 0.06, 0.96 }, { inset = 1 }),
			border = Art("game", "pixel", { 0.3, 0.3, 0.33, 1 }, { size = 1, hoverColor = { 0.95, 0.72, 0.25, 1 } }),
			shadow = Art("rs", "soft", { 0, 0, 0, 0.5 }, { size = 10 }),
		},
		title = { font = NARROW_FONT, size = 17, color = WHITE, justify = "LEFT", width = 160, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 147, y = -11, shadow = false, bar = NO_BAR },
		subtitle = { font = NARROW_FONT, size = 11, color = { 0.7, 0.7, 0.72, 1 }, justify = "LEFT", width = 170, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 147, y = -31, shadow = false },
		model = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 13, y = -13, width = 122, height = 118,
			background = Art("color", nil, { 0.1, 0.1, 0.11, 1 }), border = Art("game", "pixel", { 0.3, 0.3, 0.33, 1 }, { size = 1 }) },
		arrows = { key = "chevron", color = WHITE, iconScale = 0.65, width = 18, height = 28, x = 9, y = 0,
			background = Art("color", nil, { 0.05, 0.05, 0.06, 1 }), border = Art("game", "pixel", { 0.3, 0.3, 0.33, 1 }, { size = 1 }) },
		loot = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 145, y = -48, iconSize = 23, spacing = 5, rarityBorder = true, perRow = 6, max = 9 },
		lootCounter = CounterBox(23, 0, { font = NARROW_FONT, size = 12, color = WHITE, shadow = false, relativePoint = "TOPLEFT", x = 86, y = -42 },
			Art("color", nil, { 0.1, 0.1, 0.11, 1 }), Art("game", "pixel", { 0.3, 0.3, 0.33, 1 }, { size = 1 })),
		navCounter = { show = true, font = NARROW_FONT, size = 11, outline = "OUTLINE", shadow = false, point = "CENTER", relativePoint = "TOPLEFT", x = 74, y = -121 },
		timer = { show = true, width = 328, height = 2, color = { 0.95, 0.72, 0.25, 1 }, backgroundColor = { 0.2, 0.2, 0.22, 1 }, y = 1 },
		close = { iconType = "game", iconKey = "x", iconColor = { 0.8, 0.8, 0.82, 1 }, point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -9, y = -9, width = 13, height = 13 },
		stop = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 12 }, point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 147, y = 13, width = 80, height = 21,
			background = Art("color", nil, { 0.48, 0.1, 0.12, 1 }), border = Art("game", "pixel", { 0.72, 0.2, 0.22, 1 }, { size = 1 }) },
		resume = { iconType = "game", iconKey = "undo", iconScale = 0.5, text = { show = true, font = NARROW_FONT, size = 12 },
			background = Art("color", nil, { 0.1, 0.3, 0.14, 1 }), border = Art("game", "pixel", { 0.25, 0.55, 0.3, 1 }, { size = 1 }) },
	}),
	compact = Derive({
		name = "Compact",
		wanted = Wanted({ size = 8 }, { size = 8 }, { size = 12, radius = 6 }),
		frame = {
			width = 330, height = 70,
			background = Art("rs", "rounded", { 0.08, 0.12, 0.16, 0.95 }, { gradient = true, gradientColor = { 0.12, 0.16, 0.21, 0.95 }, orientation = "VERTICAL", size = 8 }),
			border = Art("rs", "line", { 0.33, 0.42, 0.5, 1 }, { size = 8, hoverColor = { 0.5, 0.85, 1, 1 } }),
			shadow = Art("rs", "soft", { 0, 0, 0, 0.5 }, { size = 10, radius = 6 }),
		},
		title = { font = NARROW_FONT, size = 15, color = WHITE, justify = "LEFT", width = 130, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 108, y = -7, bar = NO_BAR },
		subtitle = { font = NARROW_FONT, size = 10, color = { 0.72, 0.77, 0.82, 1 }, justify = "LEFT", width = 130, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 108, y = -23 },
		model = { point = "LEFT", relativePoint = "LEFT", x = 3, y = 0, width = 96, height = 64,
			background = Art("rs", "roundedsmall", { 0.1, 0.36, 0.44, 0.9 }, { gradient = true, gradientColor = { 0.06, 0.1, 0.14, 0.9 }, orientation = "VERTICAL", size = 8 }) },
		arrows = { key = "chevron", color = { 0.9, 0.95, 1, 1 }, iconScale = 0.8, width = 12, height = 14, grouped = true, gap = 24, x = 105, y = 21 },
		navCounter = { show = true, font = NARROW_FONT, size = 10, width = 24, point = "CENTER", relativePoint = "CENTER", x = 105, y = 21 },
		panel1 = Panel(244, -6, 52, 16, Art("rs", "roundedsmall", { 0.05, 0.08, 0.11, 0.8 }, { size = 6 }), Art("rs", "linesmall", { 0.33, 0.42, 0.5, 1 }, { size = 6 }), { visibility = "alerts" }),
		panel2 = Panel(267, -32, 1, 30, Art("color", nil, { 0.33, 0.42, 0.5, 0.8 }), nil, { visibility = "stop" }),
		loot = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 106, y = -37, iconSize = 21, spacing = 5, iconShape = "rounded", rarityBorder = true, perRow = 5, max = 5 },
		lootCounter = CounterBox(21, 1, { font = NARROW_FONT, size = 10, color = { 0.85, 0.9, 0.95, 1 } },
			Art("rs", "roundedsmall", { 0.05, 0.08, 0.11, 0.8 }, { size = 6 }), Art("rs", "linesmall", { 0.33, 0.42, 0.5, 1 }, { size = 6 })),
		close = { iconType = "game", iconKey = "x", iconColor = { 0.8, 0.84, 0.88, 1 }, point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -10, y = -7, width = 11, height = 11 },
		stop = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 10 }, point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -11, y = 9, width = 44, height = 17,
			background = Art("rs", "roundedsmall", { 0.55, 0.11, 0.13, 0.98 }, { size = 6 }), border = Art("rs", "linesmall", { 0.75, 0.25, 0.25, 0.9 }, { size = 6 }) },
		resume = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 10 },
			background = Art("rs", "roundedsmall", { 0.13, 0.38, 0.18, 0.98 }, { size = 6 }), border = Art("rs", "linesmall", { 0.3, 0.6, 0.35, 0.9 }, { size = 6 }) },
	}),
	modern = Derive({
		name = "Modern",
		wanted = Wanted({ key = "vignette", size = 14, gradient = false, color = { 0.2, 0.04, 0.08, 0.96 } }, { key = "glow", size = 14, color = { 1, 0.28, 0.4, 1 } }, { radius = 10 }),
		frame = {
			width = 300, height = 76,
			background = Art("rs", "vignette", { 0.08, 0.09, 0.12, 0.96 }, { size = 14 }),
			border = Art("rs", "glow", { 0.35, 0.6, 1, 0.9 }, { size = 14, hoverColor = { 0.6, 0.8, 1, 1 } }),
			shadow = Art("rs", "soft", { 0, 0, 0, 0.7 }, { size = 12, radius = 10 }),
		},
		title = { size = 14, justify = "LEFT", width = 150, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 82, y = -12,
			bar = Art("none", nil, { 1, 1, 1, 0.8 }, { height = 10 }) },
		subtitle = { size = 10, color = { 0.6, 0.75, 1, 1 }, justify = "LEFT", width = 150, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 82, y = -31 },
		model = { mode = "portrait", mask = "circle", point = "LEFT", relativePoint = "LEFT", x = 12, y = 0, width = 58, height = 58,
			background = Art("none"), border = Art("none", nil, { 0, 0, 0, 1 }),
			overlay = { key = "ring", scale = 1.15, x = 0, y = 0, mirror = false, color = { 0.35, 0.6, 1, 1 } }, star = true },
		arrows = BoxArrows({ 0.6, 0.8, 1, 1 }, { 0.1, 0.12, 0.17, 1 }, { 0.35, 0.6, 1, 0.9 }),
		loot = { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 96, y = 9, iconSize = 18, spacing = 3, iconShape = "rounded", rarityBorder = true, glow = 0.4, layout = "pages", perRow = 4 },
		lootArrows = { color = { 0.6, 0.8, 1, 1 }, width = 12, height = 18, x = 14 },
		lootPage = { pageFormat = "short", color = { 0.6, 0.75, 1, 1 }, width = 36, point = "LEFT", relativePoint = "RIGHT", x = 18, y = 0 },
		close = { iconType = "game", iconKey = "x", iconColor = { 0.75, 0.75, 0.78, 1 }, point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -8, y = -8, width = 12, height = 12 },
		stop = { iconType = "none", text = { show = true }, point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -9, y = 9, width = 54, height = 17,
			background = Art("rs", "roundedsmall", { 0.55, 0.1, 0.12, 0.95 }, { size = 8 }) },
		resume = { iconType = "none", text = { show = true }, background = Art("rs", "roundedsmall", { 0.15, 0.45, 0.15, 0.95 }, { size = 8 }) },
	}),
	elite = Derive({
		name = "Elite",
		wanted = Wanted({ size = 12 }, { type = "none" }, { radius = 4 }),
		frame = {
			width = 304, height = 80,
			background = Art("rs", "rounded", { 0.08, 0.06, 0.04, 0.95 }, { gradient = true, gradientColor = { 0.2, 0.14, 0.08, 0.95 }, orientation = "VERTICAL", size = 12 }),
			border = Art("rs", "corners", { 1, 0.82, 0.3, 1 }, { size = 16, hoverColor = { 1, 0.95, 0.7, 1 } }),
			shadow = Art("rs", "soft", { 0, 0, 0, 0.75 }, { size = 12, radius = 4 }),
		},
		title = { size = 14, color = GOLD, justify = "LEFT", width = 160, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 100, y = -13,
			bar = Art("none", nil, { 1, 1, 1, 0.8 }, { height = 10 }) },
		subtitle = { size = 10, color = { 0.85, 0.8, 0.7, 1 }, justify = "LEFT", width = 160, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 100, y = -32 },
		model = { mode = "portrait", mask = "circle", point = "LEFT", relativePoint = "LEFT", x = 25, y = 0, width = 46, height = 46,
			background = Art("none"), border = Art("none", nil, { 0, 0, 0, 1 }),
			overlay = { key = "explorergold", scale = 2.05, x = 0, y = 0, mirror = true, behind = true, color = { 1, 1, 1, 1 } }, star = true },
		arrows = BoxArrows(GOLD, { 0.14, 0.1, 0.06, 1 }, { 1, 0.82, 0.3, 0.9 }),
		loot = { point = "BOTTOMLEFT", relativePoint = "BOTTOMLEFT", x = 100, y = 9, iconSize = 18, spacing = 3, iconShape = "rounded", rarityBorder = true, glow = 0.4, perRow = 4, max = 4 },
		lootCounter = { show = true, color = { 0.85, 0.8, 0.7, 1 }, width = 50, justify = "LEFT", point = "LEFT", relativePoint = "RIGHT", x = 4, y = 0 },
		close = { iconType = "game", iconKey = "common-icon-redx", point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -8, y = -8, width = 12, height = 12 },
		stop = { iconType = "none", text = { show = true }, point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -10, y = 9, width = 54, height = 17,
			background = Art("rs", "roundedsmall", { 0.5, 0.12, 0.08, 0.95 }, { size = 8 }),
			border = Art("rs", "linesmall", { 1, 0.82, 0.3, 0.8 }, { size = 8 }) },
		resume = { iconType = "none", text = { show = true },
			background = Art("rs", "roundedsmall", { 0.15, 0.4, 0.12, 0.95 }, { size = 8 }),
			border = Art("rs", "linesmall", { 1, 0.82, 0.3, 0.8 }, { size = 8 }) },
	}),
	modular = Derive({
		name = "Modular",
		wanted = Wanted({ size = 8 }, { size = 8 }, { size = 12, radius = 6 }),
		frame = { width = 260, height = 36, background = Slate(8), border = SlateLine(8, { hoverColor = { 0.95, 0.8, 0.45, 1 } }), shadow = Art("rs", "soft", { 0, 0, 0, 0.5 }, { size = 8, radius = 6 }) },
		title = { font = NARROW_FONT, size = 12, color = GOLD, width = 224, point = "LEFT", relativePoint = "LEFT", x = 8, y = 0, bar = NO_BAR },
		subtitle = { inline = true, font = NARROW_FONT, size = 11, color = { 0.88, 0.9, 0.93, 1 } },
		model = { y = 9, width = 250, height = 92, background = Inset(8, -3), border = Art("rs", "thick", { 0.3, 0.36, 0.42, 1 }, { size = 12, extraWidth = 10, extraHeight = 10 }) },
		arrows = { key = "chevron", color = { 0.9, 0.93, 0.97, 1 }, iconScale = 0.65, width = 22, height = 26, x = 21, y = 73, background = Slate(6), border = SlateLine(6) },
		navCounter = { show = true, font = NARROW_FONT, size = 10, width = 28, height = 15, x = -12, y = 81, point = "BOTTOMRIGHT", relativePoint = "TOPRIGHT", background = Slate(5), border = SlateLine(5) },
		loot = { y = -11, iconSize = 23, spacing = 5, iconShape = "rounded", rarityBorder = true, perRow = 6, max = 6, padding = 6, background = Slate(8), border = SlateLine(8) },
		close = RedClose(-9, 0, 15, "RIGHT"),
		stop = RedButton(74, 0, 62, 20, "RIGHT"),
		resume = GREEN_BUTTON,
		panel1 = Panel(40, 7, 26, 10, CONNECTOR, nil, { behind = true, visibility = "model" }),
		panel2 = Panel(194, 7, 26, 10, CONNECTOR, nil, { behind = true, visibility = "model" }),
		panel3 = Panel(62, -33, 26, 10, CONNECTOR, nil, { behind = true, visibility = "loot" }),
		panel4 = Panel(172, -33, 26, 10, CONNECTOR, nil, { behind = true, visibility = "loot" }),
		panel5 = Panel(264, 0, 78, 36, Slate(8), SlateLine(8), { visibility = "stop" }),
		panel6 = Panel(4, -4, 252, 28, TITLE_BOX, Art("rs", "line", { 0.5, 0.57, 0.64, 0.9 }, { size = 6 })),
	}),
	unified = Derive({
		name = "All in one",
		wanted = Wanted({ size = 10 }, { size = 10 }, { radius = 8 }),
		frame = { width = 356, height = 118, background = Slate(10), border = SlateLine(10, { hoverColor = { 0.95, 0.8, 0.45, 1 } }), shadow = Art("rs", "soft", { 0, 0, 0, 0.55 }, { size = 10, radius = 8 }) },
		title = { font = NARROW_FONT, size = 13, color = GOLD, width = 160, point = "TOP", relativePoint = "TOPLEFT", x = 189, y = -30, bar = NO_BAR },
		subtitle = { font = NARROW_FONT, size = 9, color = { 0.82, 0.85, 0.89, 1 }, width = 160, point = "TOP", relativePoint = "TOPLEFT", x = 189, y = -45 },
		model = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 8, y = -8, width = 90, height = 102, background = Inset(8), border = SlateLine(8) },
		arrows = { key = "chevron", color = { 0.9, 0.93, 0.97, 1 }, iconScale = 0.65, width = 21, height = 26, x = 20, y = 0, background = Slate(6), border = SlateLine(6) },
		navCounter = { show = true, font = NARROW_FONT, size = 10, width = 28, height = 14, point = "TOP", relativePoint = "TOPLEFT", x = 189, y = -9, background = Inset(5), border = SlateLine(5) },
		loot = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 111, y = -71, iconSize = 21, spacing = 5, iconShape = "rounded", rarityBorder = true, perRow = 5, max = 5 },
		lootCounter = CounterBox(21, 2, { font = NARROW_FONT, size = 10, color = { 1, 0.88, 0.6, 1 } }, Inset(5), SlateLine(5)),
		close = RedClose(-7, -7, 14, "TOPRIGHT"),
		stop = RedButton(-11, 0, 58, 20, "RIGHT"),
		resume = GREEN_BUTTON,
		panel1 = Panel(106, -26, 166, 33, TITLE_BOX, Art("rs", "line", { 0.5, 0.57, 0.64, 0.9 }, { size = 6 })),
		panel2 = Panel(106, -66, 166, 36, Inset(8), nil, { visibility = "loot" }),
		panel3 = Panel(279, -14, 1, 90, Art("color", nil, { 0.36, 0.43, 0.5, 0.6 }), nil, { visibility = "stop" }),
	}),
	minimal = Derive({
		name = "Minimal",
		wanted = { background = Art("color", nil, { 0.3, 0.04, 0.08, 0.97 }, { gradient = true, gradientColor = { 0.06, 0.03, 0.04, 0.97 } }), border = Art("game", "pixel", ROSE, { size = 1, hoverColor = WHITE }) },
		frame = { width = 260, height = 30, background = Art("color", nil, { 0.04, 0.05, 0.06, 0.97 }), border = Art("game", "pixel", { 0.28, 0.3, 0.33, 1 }, { size = 1, hoverColor = { 0.95, 0.72, 0.25, 1 } }) },
		title = { font = NARROW_FONT, size = 12, color = GOLD, shadow = false, width = 226, point = "LEFT", relativePoint = "LEFT", x = 8, y = 0, bar = NO_BAR },
		subtitle = { inline = true, font = NARROW_FONT, size = 11, shadow = false },
		model = { y = 4, width = 260, height = 96, background = Art("color", nil, { 0.04, 0.05, 0.06, 0.97 }), border = Art("game", "pixel", { 0.28, 0.3, 0.33, 1 }, { size = 1 }) },
		arrows = { key = "chevron", color = { 0.85, 0.87, 0.9, 1 }, iconScale = 0.7, width = 14, height = 14, grouped = true, gap = 26, x = -96, y = 101,
			background = Art("color", nil, { 0.15, 0.16, 0.18, 1 }) },
		navCounter = { show = true, font = NARROW_FONT, size = 11, shadow = false, width = 26, point = "CENTER", relativePoint = "CENTER", x = -96, y = 101 },
		loot = { y = -10, iconSize = 23, spacing = 5, rarityBorder = true, perRow = 6, max = 6, padding = 5,
			background = Art("color", nil, { 0.04, 0.05, 0.06, 0.97 }), border = Art("game", "pixel", { 0.28, 0.3, 0.33, 1 }, { size = 1 }) },
		close = { iconType = "game", iconKey = "x", iconColor = { 0.85, 0.87, 0.9, 1 }, point = "RIGHT", relativePoint = "RIGHT", x = -8, y = 0, width = 12, height = 12 },
		stop = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 11 }, point = "RIGHT", relativePoint = "RIGHT", x = 64, y = 0, width = 56, height = 20,
			background = Art("color", nil, { 0.5, 0.13, 0.12, 1 }) },
		resume = { iconType = "none", text = { show = true, font = NARROW_FONT, size = 10 }, background = Art("color", nil, { 0.13, 0.35, 0.17, 1 }) },
		panel1 = Panel(264, 0, 64, 30, Art("color", nil, { 0.04, 0.05, 0.06, 0.97 }), Art("game", "pixel", { 0.28, 0.3, 0.33, 1 }, { size = 1 }), { visibility = "stop" }),
	}),
	stacked = Derive({
		name = "Stacked cards",
		wanted = Wanted({ size = 8 }, { size = 8 }, { size = 12, radius = 6 }),
		frame = { width = 300, height = 86, background = Slate(8), border = SlateLine(8, { hoverColor = { 0.95, 0.8, 0.45, 1 } }), shadow = Art("rs", "soft", { 0, 0, 0, 0.5 }, { size = 8, radius = 6 }) },
		title = { font = NARROW_FONT, size = 12, color = GOLD, width = 146, point = "LEFT", relativePoint = "LEFT", x = 144, y = -11, bar = NO_BAR },
		subtitle = { inline = true, font = NARROW_FONT, size = 11, color = { 0.88, 0.9, 0.93, 1 } },
		model = { point = "LEFT", relativePoint = "LEFT", x = 8, y = 0, width = 122, height = 70, background = Inset(8), border = SlateLine(8) },
		arrows = { key = "chevron", color = { 0.9, 0.93, 0.97, 1 }, iconScale = 0.7, width = 14, height = 14, grouped = true, gap = 24, x = 91, y = 28, background = Inset(5), border = SlateLine(5) },
		navCounter = { show = true, font = NARROW_FONT, size = 10, width = 24, point = "CENTER", relativePoint = "CENTER", x = 91, y = 28 },
		loot = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 96, y = -97, iconSize = 22, spacing = 5, iconShape = "rounded", rarityBorder = true, perRow = 7, max = 7, padding = 4, background = Inset(8) },
		close = RedClose(-8, -8, 14, "TOPRIGHT"),
		stop = RedButton(10, -100, 70, 21, "TOPLEFT"),
		resume = GREEN_BUTTON,
		panel1 = Panel(0, -89, 300, 43, Slate(8), SlateLine(8)),
		panel2 = Panel(138, -36, 154, 36, TITLE_BOX, Art("rs", "line", { 0.5, 0.57, 0.64, 0.9 }, { size = 6 })),
	}),
}

local INK = { 0.24, 0.11, 0.04, 1 }

PRESETS.parchment = Small("Parchment", "TalkingHeads-Neutral-TextBackground", "TalkingHeads-Horde-TextBackground", 232, 63, {
	title = { font = "Morpheus", size = 15, color = INK, shadow = false, y = -13 },
	subtitle = { color = { 0.36, 0.2, 0.09, 1 }, shadow = false, y = -35 },
	arrows = { key = "feather", width = 30, height = 30, x = 32 },
	loot = { y = 0, iconSize = 21, spacing = 2, iconShape = "rounded", perRow = 10, max = 10 },
	close = { x = -14, y = 12 }, stop = { x = 14, y = 12 },
	wanted = { shadow = RedLight(12, -14, -14, 4) },
})
PRESETS.ribbon = Small("Ribbon", "UI-Frame-Neutral-Ribbon", "UI-Frame-Horde-Ribbon", 264, 79, {
	title = { font = "Morpheus", size = 15, color = INK, shadow = false, width = 162, y = -19 },
	subtitle = { color = { 0.36, 0.2, 0.09, 1 }, shadow = false, width = 160, y = -39 },
	model = { y = -8 },
	arrows = { key = "gold", width = 30, height = 30, x = 26 },
	loot = { y = 6, iconShape = "circle", iconSize = 22, spacing = 3, rarityBorder = true, perRow = 8, max = 8 },
	close = { point = "CENTER", relativePoint = "CENTER", x = 92, y = 4 }, stop = { point = "CENTER", relativePoint = "CENTER", x = -92, y = 4 },
	wantedText = { custom = true, point = "TOP", relativePoint = "TOP", x = 6, y = -39, width = 190 },
	wanted = { background = Art("game", "UI-Frame-Horde-Ribbon", { 1, 0.72, 0.66, 1 }, { stretch = true }), shadow = RedLight(16, -60, -34, 10) },
})
PRESETS.leather = Small("Leather", "themed-scenario-frame", "embercourtscenario-trackerheader", 216, 64, {
	title = { color = GOLD, y = -14 },
	subtitle = { color = { 0.93, 0.85, 0.7, 1 }, y = -36 },
	arrows = { key = "gem", width = 26, height = 26, x = 28 },
	loot = { y = -1, rarityBorder = true, spacing = 2, perRow = 10, max = 10 },
	close = { x = -11, y = 11 }, stop = { x = 11, y = 11 },
	wanted = { shadow = RedLight(12, -10, -10, 4) },
})
PRESETS.achievement = Small("Achievement", "ui-achievement-alert-background-mini", "ui-achievement-alert-background-mini", 224, 72, {
	title = { color = WHITE, y = -14 },
	subtitle = { color = GOLD, y = -38 },
	arrows = { key = "gold", width = 28, height = 28, x = 28 },
	loot = { y = 1, rarityBorder = true, spacing = 2, perRow = 10, max = 10 },
	close = { x = -15, y = 17 }, stop = { x = 15, y = 17 },
	wanted = { background = Art("game", "ui-achievement-alert-background-mini", { 1, 0.42, 0.42, 1 }, { stretch = true }), shadow = RedLight(14, -14, -14, 4) },
})
PRESETS.legendary = Small("Legendary", "legendarytoast-background", "legendarytoast-background", 252, 99, {
	title = { color = { 1, 0.62, 0.2, 1 }, justify = "LEFT", width = 126, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 98, y = -32 },
	subtitle = { color = { 0.9, 0.85, 0.75, 1 }, size = 9, justify = "LEFT", width = 106, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 98, y = -51 },
	model = { mode = "portrait", point = "TOPLEFT", relativePoint = "TOPLEFT", x = 43, y = -29, width = 38, height = 38 },
	arrows = { key = "gold", width = 28, height = 28, x = 22 },
	loot = { x = 6, y = 8, iconShape = "rounded", rarityBorder = true, spacing = 3, perRow = 8, max = 8 },
	close = { point = "CENTER", relativePoint = "TOPRIGHT", x = -18, y = -18 },
	stop = { point = "BOTTOMRIGHT", relativePoint = "BOTTOMRIGHT", x = -25, y = 32, width = 15, height = 15 },
	panel1 = Panel(42, -28, 40, 40, Art("color", nil, { 0.04, 0.03, 0.03, 1 }), nil, { behind = true }),
	wantedText = { custom = true, point = "TOPLEFT", relativePoint = "TOPLEFT", x = 96, y = -51, width = 130 },
	wanted = { background = Art("game", "legendarytoast-background", { 1, 0.4, 0.4, 1 }, { stretch = true }), shadow = RedLight(16, -60, -44, 6) },
})
PRESETS.horde = Small("Horde", "hordescenario-trackerheader", "hordescenario-trackerheader", 216, 68, {
	title = { font = "Morpheus", size = 15, color = { 1, 0.85, 0.55, 1 }, y = -14 },
	subtitle = { y = -38 },
	arrows = { key = "fire", width = 28, height = 28, x = 28 },
	loot = { y = -1, rarityBorder = true, spacing = 2, perRow = 10, max = 10 },
	close = { x = -11, y = 11 }, stop = { x = 11, y = 11 },
	wanted = { shadow = Art("rs", "soft", { 1, 0.7, 0.2, 0.95 }, { size = 14, extraWidth = -10, extraHeight = -10, radius = 4 }) },
})
PRESETS.alliance = Small("Alliance", "alliancescenario-trackerheader", "alliancescenario-trackerheader", 216, 68, {
	title = { font = "Morpheus", size = 15, color = { 1, 0.85, 0.55, 1 }, y = -14 },
	subtitle = { y = -38 },
	arrows = { key = "gold", width = 28, height = 28, x = 28 },
	loot = { y = -1, rarityBorder = true, spacing = 2, perRow = 10, max = 10 },
	close = { x = -11, y = 11 }, stop = { x = 11, y = 11 },
	wanted = { shadow = Art("rs", "soft", { 1, 0.7, 0.2, 0.95 }, { size = 14, extraWidth = -10, extraHeight = -10, radius = 4 }) },
})

---============================================================================
-- Treasures and events: the themes don't have a model for them
---============================================================================

local POINT_X = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, CENTER = 0.5, TOP = 0.5, BOTTOM = 0.5, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local POINT_Y = { BOTTOM = 0, BOTTOMLEFT = 0, BOTTOMRIGHT = 0, CENTER = 0.5, LEFT = 0.5, RIGHT = 0.5, TOP = 1, TOPLEFT = 1, TOPRIGHT = 1 }
local GAP = 4

-- left, bottom, right and top of an element, from the bottom left corner of the frame
local function GetRect(element, width, height, style)
	local x = POINT_X[element.relativePoint] * style.frame.width + element.x - POINT_X[element.point] * width
	local y = POINT_Y[element.relativePoint] * style.frame.height + element.y - POINT_Y[element.point] * height
	return x, y, x + width, y + height
end

local function IsThumbnailInside(style)
	local left, bottom, right, top = GetRect(style.model, style.model.width, style.model.height, style)
	return left >= -GAP and bottom >= -GAP and right <= style.frame.width + GAP and top <= style.frame.height + GAP
end

local function StretchToLeft(element, height, left, variant)
	local elementLeft = GetRect(element, element.width, height, variant)
	if (elementLeft > left) then
		element.width = element.width + elementLeft - left
		element.x = element.x - (elementLeft - left) * (1 - POINT_X[element.point])
	end
	return elementLeft
end

-- The texts use the place of the thumbnail, and the panels that are their boxes too
local function StretchTexts(variant)
	local thumbnailLeft = GetRect(variant.model, variant.model.width, variant.model.height, variant)
	local textLefts = {}
	for _, key in ipairs({ "title", "subtitle" }) do
		tinsert(textLefts, StretchToLeft(variant[key], 0, thumbnailLeft, variant))
	end
	for _, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel = variant[key]
		local panelLeft = GetRect(panel, panel.width, panel.height, variant)
		for _, textLeft in ipairs(textLefts) do
			if (panel.show and math.abs(panelLeft - textLeft) <= GAP * 3) then
				StretchToLeft(panel, panel.height, thumbnailLeft - (textLeft - panelLeft), variant)
				break
			end
		end
	end
end

-- The panels behind the thumbnail would be empty
local function HidePanelsOfThumbnail(variant)
	local left, bottom, right, top = GetRect(variant.model, variant.model.width, variant.model.height, variant)
	for _, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel = variant[key]
		local panelLeft, panelBottom, panelRight, panelTop = GetRect(panel, panel.width, panel.height, variant)
		if (panel.visibility == "always" and panelLeft >= left - GAP and panelBottom >= bottom - GAP and panelRight <= right + GAP and panelTop <= top + GAP) then
			panel.show = false
		end
	end
end

-- left and right of the arrows of navigation
local function GetArrowRanges(variant)
	local arrows, width = variant.arrows, variant.frame.width
	if (arrows.grouped) then
		local center = width / 2 + arrows.x
		return { { center - arrows.width - arrows.gap / 2, center + arrows.width + arrows.gap / 2 } }
	end
	return { { -arrows.x, -arrows.x + arrows.width }, { width + arrows.x - arrows.width, width + arrows.x } }
end

-- Without the thumbnail over the frame, the arrows go down to the frame, and the counter over them or the frame
local function MoveDownToFrame(variant)
	local arrows, counter, height = variant.arrows, variant.navCounter, variant.frame.height
	local arrowsBottom = height / 2 + arrows.y - arrows.height / 2
	local shift = 0
	if (arrowsBottom > height) then
		shift = height + GAP - arrowsBottom
	end

	-- The counter in the middle of the arrows moves with them
	local counterLeft, counterBottom, counterRight, counterTop = GetRect(counter, counter.width, counter.height, variant)
	local isBetweenArrows = counterTop > arrowsBottom and counterBottom < arrowsBottom + arrows.height
	arrows.y = arrows.y + shift
	if (isBetweenArrows) then
		counter.y = counter.y + shift
	elseif (counterBottom > height) then
		local bottom = height + GAP
		for _, range in ipairs(GetArrowRanges(variant)) do
			if (counterRight > range[1] and counterLeft < range[2]) then
				bottom = math.max(bottom, height / 2 + arrows.y + arrows.height / 2 + GAP)
			end
		end
		counter.y = counter.y + bottom - counterBottom
	end
end

---============================================================================
-- Compact themes: their elements are smaller and closer than in the first design (it's not the scale of the
-- button). The texts are reduced less, so they are still easy to read
---============================================================================

local COMPACT_FACTORS = { darkglass = 0.72, flat = 0.72, unified = 0.8, stacked = 0.82, modular = 0.8, minimal = 0.8 }
local GEOMETRY_KEYS = { "width", "height", "x", "y", "spacing", "padding", "gap" }
local TEXT_KEYS = { "title", "subtitle", "navCounter", "lootCounter", "lootPage", "wantedText" }
local MIN_LOOT_ICON = 18

local function Round(value)
	return math.floor(value * 2 + 0.5) / 2
end

-- The icons of the loot are reduced less than the rest: the row can't reach the arrow of the right
local function LimitLootColumns(style)
	local loot, arrows = style.loot, style.arrows
	local cell = loot.iconSize + loot.spacing
	local _, lootBottom, _, lootTop = GetRect(loot, loot.perRow * cell, cell, style)
	local arrowsBottom = style.frame.height / 2 + arrows.y - arrows.height / 2
	if (arrows.grouped or lootTop < arrowsBottom or lootBottom > arrowsBottom + arrows.height) then
		return
	end

	local limit = style.frame.width - math.max(arrows.width - arrows.x, 0) - GAP
	while (loot.perRow > 1 and select(3, GetRect(loot, loot.perRow * cell, cell, style)) > limit) do
		loot.perRow = loot.perRow - 1
	end

	-- The counter of the hidden items goes after the last icon of the last row, and it has to fit too
	local counter = style.lootCounter
	if (counter.point ~= "LEFT" or counter.relativePoint ~= "TOPLEFT") then
		return
	end
	local lootLeft = GetRect(loot, loot.perRow * cell, cell, style)
	local rows = math.ceil(loot.max / loot.perRow)
	local lastRow = loot.max - loot.perRow * (rows - 1)
	while (lastRow > 1 and lootLeft + lastRow * cell + loot.spacing + counter.width > limit) do
		lastRow = lastRow - 1
	end
	loot.max = loot.perRow * (rows - 1) + lastRow
	counter.x = lastRow * cell + loot.spacing
	counter.y = -((rows - 1) * cell + cell / 2)
end

local function Compact(style, factor)
	local textFactor = 1 - (1 - factor) / 2
	for key, element in pairs(style) do
		if (type(element) == "table" and key ~= "variants" and key ~= "fontSources") then
			for _, geometryKey in ipairs(GEOMETRY_KEYS) do
				if (type(element[geometryKey]) == "number") then
					element[geometryKey] = Round(element[geometryKey] * factor)
				end
			end
		end
	end
	for _, key in ipairs(TEXT_KEYS) do
		if (style[key].size) then
			style[key].size = Round(style[key].size * textFactor)
		end
	end
	for _, key in ipairs({ "stop", "resume" }) do
		style[key].text.size = Round(style[key].text.size * textFactor)
	end
	style.loot.iconSize = math.max(Round(style.loot.iconSize * factor), MIN_LOOT_ICON)
	LimitLootColumns(style)
end


local function ModularWithoutThumbnail(variant)
	local box, stop, counter = variant.panel5, variant.stop, variant.navCounter
	box.point, box.relativePoint, box.x, box.y = "TOPLEFT", "BOTTOMLEFT", 0, -GAP
	stop.point, stop.relativePoint = "CENTER", "BOTTOMLEFT"
	stop.x, stop.y = box.width / 2, box.y - box.height / 2
	variant.arrows.y = 0
	counter.point, counter.relativePoint, counter.x, counter.y = "BOTTOMRIGHT", "TOPRIGHT", 0, GAP
end

-- The loot on the right, at the same distance as the stop button, and its connectors at a quarter of its sides
local function ModularLoot(variant)
	local loot = variant.loot
	local cell = loot.iconSize + loot.spacing
	local width = math.min(loot.max, loot.perRow) * cell + loot.padding * 2
	loot.point, loot.relativePoint, loot.x, loot.y = "TOPRIGHT", "BOTTOMRIGHT", -loot.padding, -GAP - loot.padding
	local lootLeft = variant.frame.width - width
	for i, key in ipairs({ "panel3", "panel4" }) do
		local connector = variant[key]
		connector.x = lootLeft + width * (i == 1 and 0.25 or 0.75) - connector.width / 2
		connector.y = connector.height / 2 - GAP / 2 - variant.frame.height
	end
end


local function GetElements(variant)
	local elements = {}
	local function Add(element, width, height)
		local left, bottom, right, top = GetRect(element, width, height, variant)
		tinsert(elements, { element = element, bottom = bottom, top = top, isLine = right - left <= 2 or top - bottom <= 2 })
	end
	for _, key in ipairs({ "title", "subtitle" }) do
		if (variant[key].show) then
			Add(variant[key], variant[key].width, variant[key].size + 4)
		end
	end
	for _, key in ipairs({ "close", "stop" }) do
		Add(variant[key], variant[key].width, variant[key].height)
	end
	if (variant.navCounter.show) then
		Add(variant.navCounter, variant.navCounter.width, variant.navCounter.height)
	end
	for _, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel = variant[key]
		if (panel.show and panel.visibility ~= "loot" and panel.visibility ~= "model") then
			Add(panel, panel.width, panel.height)
		end
	end
	return elements
end

-- Moves an element so it keeps its distance to the top (or to the bottom) of a frame with less height
local function KeepDistance(element, shrink, toBottom)
	local fromBottom = POINT_Y[element.relativePoint or "CENTER"]
	element.y = toBottom and element.y + fromBottom * shrink or element.y - (1 - fromBottom) * shrink
end

-- Events: the biggest empty space between the elements of the frame (the one of the thumbnail) is closed, leaving
-- SPACING. The elements over it keep their place from the top, the ones under it from the bottom, and the ones that
-- cross it (lines) are shorter. The arrows at the sides stay in the middle
local SPACING = 8

local function GetLargestGap(elements, height)
	table.sort(elements, function(a, b) return a.bottom < b.bottom end)
	local gapBottom, gapTop, reached = 0, 0, 0
	for _, item in ipairs(elements) do
		if (not item.isLine) then
			if (item.bottom - reached > gapTop - gapBottom) then
				gapBottom, gapTop = reached, item.bottom
			end
			reached = math.max(reached, item.top)
		end
	end
	return gapBottom, gapTop
end

local function ShrinkHeight(variant)
	local height = variant.frame.height
	local inside = {}
	for _, item in ipairs(GetElements(variant)) do
		if (item.top > GAP and item.bottom < height - GAP) then
			tinsert(inside, item)
		end
	end
	local gapBottom, gapTop = GetLargestGap(inside, height)
	local shrink = gapTop - gapBottom - SPACING
	if (shrink <= 0) then
		return
	end

	local elements = GetElements(variant)
	variant.frame.height = height - shrink
	for _, item in ipairs(elements) do
		local isUnder = item.top <= GAP or (gapBottom > 0 and item.top <= gapBottom + GAP)
		if (isUnder) then
			KeepDistance(item.element, shrink, true)
		else
			if (item.isLine and item.bottom < gapTop - GAP) then
				item.element.height = item.element.height - shrink
			end
			KeepDistance(item.element, shrink, false)
		end
	end
	if (variant.arrows.grouped) then
		KeepDistance(variant.arrows, shrink, false)
	end
end

-- The events of the small themes: only the height of the texts. The stop button and its line go up with the bottom,
-- the rest keeps its distance to the top, and the texts at the height of the stop button end before it
local function FitEventToTexts(variant, height, toLeft)
	local shrink = variant.frame.height - height
	if (shrink <= 0) then
		return
	end

	variant.frame.height = height
	local stop = variant.stop
	KeepDistance(stop, shrink, true)
	-- Away from the arrow of the right side, that is at their height now
	if (toLeft) then
		stop.x = stop.x - toLeft
		variant.close.x = variant.close.x - toLeft
	end
	for _, key in ipairs({ "title", "subtitle", "close", "navCounter" }) do
		KeepDistance(variant[key], shrink, false)
	end
	if (variant.arrows.grouped) then
		KeepDistance(variant.arrows, shrink, false)
	end
	local stopLeft, stopBottom, _, stopTop = GetRect(stop, stop.width, stop.height, variant)
	for _, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel = variant[key]
		if (panel.visibility == "stop") then
			KeepDistance(panel, shrink, true)
			panel.x = panel.x - (toLeft or 0)
			local _, bottom, _, top = GetRect(panel, panel.width, panel.height, variant)
			local overflow = top - (height - GAP)
			if (overflow > 0) then
				panel.height = panel.height - overflow
				panel.y = panel.y - (1 - POINT_Y[panel.point]) * overflow
			end
		elseif (panel.visibility ~= "loot") then
			KeepDistance(panel, shrink, false)
		end
	end
	for _, key in ipairs({ "title", "subtitle" }) do
		local text = variant[key]
		local left, bottom, right, top = GetRect(text, text.width, text.size + 4, variant)
		if (bottom < stopTop - GAP and top > stopBottom + GAP and right > stopLeft - GAP) then
			local reduction = right - stopLeft + GAP
			text.width = text.width - reduction
			text.x = text.x - reduction * POINT_X[text.point]
		end
	end
end


-- Changes of a theme for a kind, after the general ones
local function GetElementHeight(variant, key)
	return (key == "title" or key == "subtitle") and variant[key].size + 4 or variant[key].height
end

local function SetBottom(variant, key, bottom)
	local _, currentBottom = GetRect(variant[key], variant[key].width, GetElementHeight(variant, key), variant)
	variant[key].y = variant[key].y + bottom - currentBottom
end

-- Changes the height of an event: the elements keep their distance to the top, unless moves says how much they go up
-- or down
local function ResizeEvent(variant, height, moves)
	local keys = { "title", "subtitle", "close", "stop", "navCounter" }
	for _, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel = variant[key]
		if (panel.show and panel.visibility ~= "loot" and panel.visibility ~= "model") then
			tinsert(keys, key)
		end
	end
	local bottoms = {}
	for _, key in ipairs(keys) do
		local _, bottom = GetRect(variant[key], variant[key].width, GetElementHeight(variant, key), variant)
		bottoms[key] = bottom
	end
	local keepTop = height - variant.frame.height
	variant.frame.height = height
	for _, key in ipairs(keys) do
		SetBottom(variant, key, bottoms[key] + (moves[key] or keepTop))
	end
end

-- The row of the stop button under the texts, near the bottom
local function GlassEvent(variant)
	ResizeEvent(variant, 53, { stop = -6.5, navCounter = -6.5, panel3 = 0, panel4 = 0 })
end

-- The box of the texts in the middle, the counter next to the close button and the line between both columns shorter
local function UnifiedEvent(variant)
	ResizeEvent(variant, 40, { title = -9, subtitle = -9, panel1 = -9, stop = -5 })
	variant.panel3.height = 22.5
	SetBottom(variant, "panel3", 8.75)
	local closeLeft = GetRect(variant.close, variant.close.width, variant.close.height, variant)
	local _, _, counterRight = GetRect(variant.navCounter, variant.navCounter.width, variant.navCounter.height, variant)
	variant.navCounter.x = variant.navCounter.x + closeLeft - 9 - counterRight
end

-- The card of the texts only as tall as the line of the texts. The card of the stop button doesn't change
local function StackedEvent(variant)
	local shrink = variant.frame.height - 48
	ResizeEvent(variant, 48, { title = -7.25, subtitle = -7.25, stop = 0, panel1 = 0 })
	KeepDistance(variant.arrows, shrink, false)
	variant.panel2.height = 21
	SetBottom(variant, "panel2", 5)
end

local VARIANT_CHANGES = {
	-- Arrows at the height of the text, the counter over the right corner, and the stop button under the frame on the left
	-- (on the right, the loot of the treasures)
	modular = {
		container = function(variant)
			ModularWithoutThumbnail(variant)
			ModularLoot(variant)
		end,
		event = function(variant)
			ModularWithoutThumbnail(variant)
		end,
	},
	compact = { event = function(variant) FitEventToTexts(variant, 47) end },
	modern = { event = function(variant) FitEventToTexts(variant, 49, 7) end },
	elite = { event = function(variant) FitEventToTexts(variant, 54, 7) end },
	darkglass = { event = GlassEvent },
	flat = { event = GlassEvent },
	unified = { event = UnifiedEvent },
	stacked = { event = StackedEvent },
}

local function GetVariant(style, kind)
	local variant = RSButtonStyles.CopyForKind(style, kind)
	local isInside = IsThumbnailInside(style)
	-- The hole of the portrait is drawn in some textures of the game: the event shows its image there too
	local hasHole = isInside and style.frame.background.type == "game"
	variant.model.entityShow = isInside and (kind == "container" or hasHole)
	if (not isInside) then
		MoveDownToFrame(variant)
	elseif (kind == "event" and not hasHole) then
		StretchTexts(variant)
		HidePanelsOfThumbnail(variant)
		ShrinkHeight(variant)
	end
	local changes = VARIANT_CHANGES[style.key] and VARIANT_CHANGES[style.key][kind]
	if (changes) then
		changes(variant)
	end
	return variant
end

for key, factor in pairs(COMPACT_FACTORS) do
	Compact(PRESETS[key], factor)
end

for key, preset in pairs(PRESETS) do
	preset.key = key
	preset.title.fit = true
	preset.subtitle.fit = true
	preset.variants = { container = GetVariant(preset, "container"), event = GetVariant(preset, "event") }
	RSButtonStyles.PRESETS[key] = preset
end

RSButtonStyles.PRESET_ORDER = { "classic", "parchment", "ribbon", "leather", "achievement", "legendary", "horde", "alliance", "compact", "modern", "elite", "darkglass", "flat",
	"modular", "unified", "minimal", "stacked" }
