-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local LSM = LibStub("LibSharedMedia-3.0")

local RSButtonStyles = private.NewLib("RareScannerButtonStyles")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")

---============================================================================
-- Game assets available for the styles
---============================================================================

RSButtonStyles.DEFAULT_FONT = "Friz Quadrata TT"

RSButtonStyles.POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
RSButtonStyles.OUTLINES = { "NONE", "OUTLINE", "THICKOUTLINE" }
RSButtonStyles.JUSTIFY = { "LEFT", "CENTER", "RIGHT" }
RSButtonStyles.ORIENTATIONS = { "HORIZONTAL", "VERTICAL" }
RSButtonStyles.ICON_TYPES = { "none", "default", "game" }
RSButtonStyles.MODEL_MODES = { "model", "portrait" }
RSButtonStyles.MASKS = { "none", "circle" }
-- Kinds of alert: a theme can have its own design for the treasures and the events (variants)
RSButtonStyles.ALERT_KINDS = { "npc", "container", "event" }
RSButtonStyles.VARIANT_KINDS = { "container", "event" }
-- Images of the game for the thumbnail of the treasures and the events, the first one by default
RSButtonStyles.ENTITY_IMAGES = {
	container = { "GarrMission-NeutralChest", "GarrMission-AllianceChest", "GarrMission-HordeChest", "BonusLoot-Chest", "Garr_TreasureIcon",
		"BfAMission-Icon-Treasure", "friends-RAF-chest-default", "delves-scenario-treasure-available", "VignetteLootElite" },
	event = { "UI-EventPoi-Horn-big", "Eventicon-Scheduler-Glowing", "QuestLog-tab-icon-event", "legioninvasion-map-icon-portal-large",
		"UI-EventPoi-Cave", "AllianceWarfrontMapBanner", "HordeWarfrontMapBanner", "VignetteEventElite" },
}
RSButtonStyles.BACKGROUND_TYPES = { "none", "color", "rs", "game" }
RSButtonStyles.BORDER_TYPES = { "none", "rs", "game" }
RSButtonStyles.BAR_TYPES = { "none", "color", "game" }
RSButtonStyles.SHADOW_TYPES = { "none", "rs" }
RSButtonStyles.ICON_SHAPES = { "square", "rounded", "roundedbig", "circle" }
RSButtonStyles.LOOT_LAYOUTS = { "rows", "pages" }
RSButtonStyles.PAGE_FORMATS = { "page", "pageof", "short" }
RSButtonStyles.COUNTER_FORMATS = { "of", "plus", "short" }
RSButtonStyles.PANEL_KEYS = { "panel1", "panel2", "panel3", "panel4", "panel5", "panel6" }
RSButtonStyles.PANEL_VISIBILITIES = { "always", "model", "loot", "stop", "alerts" }

-- Textures of RareScanner (white, tinted by the color). corner: size of the corner piece in the texture (cornerX if the width is different)
-- round: the corners use half of the element, a circle if it's a square
local MEDIA = [[Interface\AddOns\RareScanner\Media\Textures\Designer\]]

-- Small textures packed by LuaTests/PackDesignerTextures.py, in the same order (the first one is 0)
local ATLAS_WIDTH, ATLAS_HEIGHT, ATLAS_GUTTER = 512, 256, 2

local function CreateAtlas(file, size, height)
	local pitch = size + ATLAS_GUTTER * 2
	return { file = MEDIA..file, size = size, pitch = pitch, columns = math.floor(ATLAS_WIDTH / pitch), height = height or ATLAS_HEIGHT }
end
RSButtonStyles.SHADOWS_ATLAS = CreateAtlas("Shadows", 32)
RSButtonStyles.ICON_SHAPES_ATLAS = CreateAtlas("IconShapes", 64)
RSButtonStyles.ARROWS_ATLAS = CreateAtlas("Arrows", 64)
RSButtonStyles.MENU_ICONS_ATLAS = CreateAtlas("MenuIcons", 64, 512)

function RSButtonStyles.GetAtlasCoords(atlas, index)
	local x = index % atlas.columns * atlas.pitch + ATLAS_GUTTER
	local y = math.floor(index / atlas.columns) * atlas.pitch + ATLAS_GUTTER
	return x / ATLAS_WIDTH, (x + atlas.size) / ATLAS_WIDTH, y / atlas.height, (y + atlas.size) / atlas.height
end

RSButtonStyles.RS_BACKGROUNDS = {
	rounded = { file = MEDIA.."BgRounded", corner = 0.25 },
	roundedsmall = { file = MEDIA.."BgRoundedSmall", corner = 0.25 },
	vignette = { file = MEDIA.."BgVignette", corner = 0.25 },
	gloss = { file = MEDIA.."BgGloss", corner = 0.25, cornerX = 0.0625 },
	spotlight = { file = MEDIA.."BgSpotlight", corner = 0.25, cornerX = 0.0625 },
	fade = { file = MEDIA.."BgFade", corner = 0.25, cornerX = 0.0625 },
	smoke = { file = MEDIA.."BgSmoke", corner = 0.25, cornerX = 0.0625 },
	paper = { file = MEDIA.."BgPaper", corner = 0.25, cornerX = 0.0625 },
	brushed = { file = MEDIA.."BgBrushed", corner = 0.25, cornerX = 0.0625 },
	grain = { file = MEDIA.."BgGrain", corner = 0.25, cornerX = 0.0625 },
	stripes = { file = MEDIA.."BgStripes", corner = 0.25, cornerX = 0.0625 },
	hexagons = { file = MEDIA.."BgHexagons", corner = 0.25, cornerX = 0.0625 },
	circle = { file = MEDIA.."BgCircle", corner = 0.5, round = true },
	circlevignette = { file = MEDIA.."BgCircleVignette", corner = 0.5, round = true },
}

RSButtonStyles.RS_BORDERS = {
	line = { file = MEDIA.."BorderLine", corner = 0.25 },
	linesmall = { file = MEDIA.."BorderLineSmall", corner = 0.25 },
	thick = { file = MEDIA.."BorderThick", corner = 0.25 },
	double = { file = MEDIA.."BorderDouble", corner = 0.25 },
	corners = { file = MEDIA.."BorderCorners", corner = 0.25 },
	glow = { file = MEDIA.."BorderGlow", corner = 0.25 },
	bevel = { file = MEDIA.."BorderBevel", corner = 0.25 },
	frame = { file = MEDIA.."BorderFrame", corner = 0.25 },
	notched = { file = MEDIA.."BorderNotched", corner = 0.25 },
	studs = { file = MEDIA.."BorderStuds", corner = 0.25 },
	lines = { file = MEDIA.."BorderLines", corner = 0.25 },
	accent = { file = MEDIA.."BorderAccent", corner = 0.25 },
	circle = { file = MEDIA.."BorderCircle", corner = 0.5, round = true },
	circlethick = { file = MEDIA.."BorderCircleThick", corner = 0.5, round = true },
	circledouble = { file = MEDIA.."BorderCircleDouble", corner = 0.5, round = true },
	circlebevel = { file = MEDIA.."BorderCircleBevel", corner = 0.5, round = true },
}

-- Icons of the loot. atlasIndex: first texture of the shape in its atlas (4 borders, one for each thickness, and the glow)
RSButtonStyles.ICON_SHAPE_ASSETS = {
	square = { atlasIndex = 0 },
	rounded = { mask = MEDIA.."IconMaskRounded", atlasIndex = 5 },
	roundedbig = { mask = MEDIA.."IconMaskRoundedBig", atlasIndex = 10 },
	circle = { mask = MEDIA.."IconMaskCircle", atlasIndex = 15 },
}

-- sides: part of the size of the shadow at each side (left, right, top, bottom). If they are different the corners have their own files
local SHADOW_STEPS = RSConstants.BUTTON_STYLE_SHADOW_STEPS
RSButtonStyles.RS_SHADOWS = {
	soft = { atlasIndex = 0, sides = { 1, 1, 1, 1 } },
	wide = { atlasIndex = SHADOW_STEPS, sides = { 1, 1, 1, 1 } },
	hard = { atlasIndex = SHADOW_STEPS * 2, sides = { 1, 1, 1, 1 } },
	drop = { atlasIndex = 0, topIndex = SHADOW_STEPS * 4, bottomIndex = SHADOW_STEPS * 5, sides = { 0.4, 0.4, 0, 1 } },
	glow = { atlasIndex = SHADOW_STEPS * 3, sides = { 1, 1, 1, 1 } },
}

-- hole: center of the hole from the center of the atlas (part of its size).
-- Atlases of the target frame: offset of their TOPRIGHT from the TOPRIGHT of a portrait of PORTRAIT_REFERENCE_SIZE
RSButtonStyles.PORTRAIT_REFERENCE_SIZE = 58
RSButtonStyles.PORTRAIT_OVERLAYS = {
	none = {},
	explorer = { atlas = "Adventure-Mission-Silver-Dragon", hole = { -0.036, 0.038 }, scale = 1.75, behind = true },
	explorergold = { atlas = "Adventure-Mission-Gold-Dragon", hole = { -0.036, 0.038 }, scale = 1.75, behind = true },
	ring = { file = MEDIA.."Ring", scale = 1.15, color = { 1, 0.82, 0.3, 1 } },
	ringthick = { file = MEDIA.."RingThick", scale = 1.2, color = { 1, 0.82, 0.3, 1 } },
	ringdouble = { file = MEDIA.."RingDouble", scale = 1.2, color = { 1, 0.82, 0.3, 1 } },
	elite = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold", offset = { 15, 11 } },
	rareelite = { atlas = "ui-hud-unitframe-target-portraiton-boss-rare-silver", offset = { 15, 11 } },
	rareelitewinged = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged", offset = { 34, 11 } },
	boss = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged", offset = { 34, 11 } },
}
RSButtonStyles.PORTRAIT_OVERLAY_SCALE = 1.25
RSButtonStyles.PORTRAIT_SIZE = 64
RSButtonStyles.PORTRAIT_STAR_ATLASES = { "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star", "UnitFrame-Target-PortraitOn-Boss-Rare-Star" }

RSButtonStyles.BACKGROUNDS = {
	parchment = { file = [[Interface\AchievementFrame\UI-Achievement-Parchment-Horizontal-Desaturated]], texCoords = { 0, 1, 0, 0.25 } },
	wanted = { atlas = "UI-Frame-Venthyr-CardParchmentWider" },
	neutral = { atlas = "UI-Frame-Neutral-BackgroundTile" },
	dialog = { atlas = "UI-Frame-DialogBox-BackgroundTile" },
	card = { atlas = "UI-Frame-GenericPlayerChoice-CardParchment" },
	quest = { atlas = "QuestBG-Parchment" },
	wood = { atlas = "Garr_WoodFrame-BackgroundTile" },
	talkinghead = { atlas = "TalkingHeads-TextBackground" },
	dark = { atlas = "damagemeters-background" },
}

RSButtonStyles.BORDERS = {
	tooltip = { edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]] },
	pixel = { edgeFile = [[Interface\Buttons\WHITE8X8]] },
	tooltipdark = { layout = "TooltipDefaultDarkLayout" },
	dialog = { layout = "Dialog" },
	metal = { layout = "GenericMetal" },
	wood = { layout = "WoodenNeutralFrameTemplate" },
	runeforge = { layout = "Runeforge" },
	dragonflight = { layout = "DragonflightMissionFrame" },
	bubble = { layout = "ChatBubble" },
}

RSButtonStyles.BARS = {
	header = { file = [[Interface\AchievementFrame\UI-Achievement-RecentHeader]] },
	objectives = { atlas = "bonusobjectives-title-bg" },
	talkinghead = { atlas = "TalkingHeads-TextBackground" },
}

-- All of them point to the right. The white ones are tinted by the color
local ARROW_COLOR = { 1, 0.82, 0.3, 1 }
local function OwnArrow(index, color)
	return { file = RSButtonStyles.ARROWS_ATLAS.file, texCoords = { RSButtonStyles.GetAtlasCoords(RSButtonStyles.ARROWS_ATLAS, index) }, color = color }
end

RSButtonStyles.ARROWS = {
	classic = {
		file = [[Interface\AddOns\RareScanner\Media\Icons\RightArrowYellow.blp]],
		highlightFile = [[Interface\AddOns\RareScanner\Media\Icons\RightArrowBlue.blp]],
		leftFile = [[Interface\AddOns\RareScanner\Media\Icons\LeftArrowYellow.blp]],
		leftHighlightFile = [[Interface\AddOns\RareScanner\Media\Icons\LeftArrowBlue.blp]],
	},
	chevron = OwnArrow(0, ARROW_COLOR),
	chevronbold = OwnArrow(1, ARROW_COLOR),
	double = OwnArrow(2, ARROW_COLOR),
	triangle = OwnArrow(3, ARROW_COLOR),
	rounded = OwnArrow(4, ARROW_COLOR),
	simple = OwnArrow(5, ARROW_COLOR),
	dart = OwnArrow(6, ARROW_COLOR),
	circle = OwnArrow(7, ARROW_COLOR),
	gold = OwnArrow(8),
	gem = OwnArrow(9),
	feather = OwnArrow(10),
	fire = OwnArrow(11),
	common = { atlas = "common-icon-forwardarrow" },
	npe = { atlas = "NPE_ArrowRight" },
}

-- Icons of RareScanner for the close and filter buttons: atlas of 8 x 4 (the order is the one of the generator)
RSButtonStyles.BUTTON_ICON_ORDER = {
	"x", "xbold", "xcircle", "xsquare", "door", "minus", "minuscircle", "check",
	"octagon", "octagonx", "ban", "hand", "pause", "square", "trash", "lock",
	"eyeoff", "belloff", "soundoff", "filter", "filteroff", "eye", "bell", "sound",
	"play", "undo", "refresh", "plus", "stopsign", "redclose", "greenplay", "goldfilter",
}
RSButtonStyles.BUTTON_ICONS = {}
for i, key in ipairs(RSButtonStyles.BUTTON_ICON_ORDER) do
	local column, row = (i - 1) % 8, math.floor((i - 1) / 8)
	RSButtonStyles.BUTTON_ICONS[key] = { file = MEDIA.."ButtonIcons", texCoords = { column / 8, (column + 1) / 8, row / 4, (row + 1) / 4 } }
end

local STOP_FILE = [[Interface\AddOns\RareScanner\Media\Textures\stop_icons.blp]]
RSButtonStyles.DEFAULT_BUTTONS = {
	close = { normal = { atlas = "RedButton-Exit" }, pushed = { atlas = "RedButton-exit-pressed" } },
	stop = { normal = { file = STOP_FILE, texCoords = { 0, 0.3, 0, 0.3 } }, pushed = { file = STOP_FILE, texCoords = { 0, 0.3, 0.65, 0.95 } } },
	resume = { normal = { file = STOP_FILE, texCoords = { 0.36, 0.65, 0, 0.3 } }, pushed = { file = STOP_FILE, texCoords = { 0.36, 0.65, 0.65, 0.95 } } },
}
RSButtonStyles.DEFAULT_BUTTON_HIGHLIGHT = { atlas = "RedButton-Highlight" }

local function IsAssetAvailable(asset)
	if (not asset) then
		return false
	end

	local atlas = asset.atlas
	if (atlas and C_Texture and C_Texture.GetAtlasInfo) then
		return C_Texture.GetAtlasInfo(atlas) ~= nil
	end

	if (asset.layout and NineSliceUtil and NineSliceUtil.GetLayout) then
		return NineSliceUtil.GetLayout(asset.layout) ~= nil
	end

	return true
end

function RSButtonStyles.IsAssetAvailable(assets, key)
	return IsAssetAvailable(assets[key])
end

function RSButtonStyles.GetGameTexture(assets, key)
	if (assets[key]) then
		return IsAssetAvailable(assets[key]) and assets[key] or nil
	end
	return C_Texture.GetAtlasInfo(key) and { atlas = key } or nil
end

function RSButtonStyles.GetPortraitOverlay(key)
	return RSButtonStyles.GetGameTexture(RSButtonStyles.PORTRAIT_OVERLAYS, key)
end

function RSButtonStyles.GetArrow(key)
	return RSButtonStyles.GetGameTexture(RSButtonStyles.ARROWS, key)
end

function RSButtonStyles.GetButtonIcon(key)
	return RSButtonStyles.GetGameTexture(RSButtonStyles.BUTTON_ICONS, key)
end

local LEFT_ARROWS = { ["covenantsanctum-renown-arrow"] = true, ["covenantsanctum-renown-doublearrow"] = true, ["shop-header-arrow"] = true }
local OPPOSITE_DIRECTIONS = { { "Left", "Right" }, { "left", "right" }, { "Back", "Forward" }, { "back", "forward" } }

-- Returns if the atlas points to the left and the atlas of the opposite arrow, if it exists
function RSButtonStyles.GetArrowDirection(atlas)
	for _, directions in ipairs(OPPOSITE_DIRECTIONS) do
		for i, direction in ipairs(directions) do
			if (string.find(atlas, direction, 1, true)) then
				local opposite = string.gsub(atlas, direction, directions[3 - i])
				return i == 1, C_Texture.GetAtlasInfo(opposite) and opposite or nil
			end
		end
	end
	return LEFT_ARROWS[string.lower(atlas)] or false
end

-- Proportions of the element compared to the atlas: over 1 it's cut vertically and under 1 horizontally.
-- Tiles and atlases with slices are not cut
function RSButtonStyles.GetCropRatio(atlas, width, height)
	local info = C_Texture.GetAtlasInfo(atlas)
	if (info.tilesHorizontally or info.tilesVertically or info.sliceData or not (info.file or info.filename)) then
		return
	end
	return (math.max(width, 1) / math.max(height, 1)) / (info.width / info.height)
end

function RSButtonStyles.GetHeightForAtlas(atlas, width)
	local ratio = RSButtonStyles.GetCropRatio(atlas, width, 1)
	return ratio and math.floor(ratio + 0.5) or nil
end

local function FindAtlas(...)
	for _, atlas in ipairs({ ... }) do
		if (C_Texture.GetAtlasInfo(atlas)) then
			return atlas
		end
	end
end

local OPPOSITE_EDGES = { Top = "Top", Bottom = "Top", Left = "Left", Right = "Left" }
local EDGE_TILE_PREFIXES = { Top = "_", Bottom = "_", Left = "!", Right = "!" }

-- Layout of the frames of the game that have a piece "...CornerTopLeft", or only one mirrored "...NineSlice-Corner"
local function CreateAtlasLayout(cornerAtlas)
	local lowerName = string.lower(cornerAtlas)
	local isSingleCorner = string.find(lowerName, "nineslice%-corner$") ~= nil
	if (not C_Texture.GetAtlasInfo(cornerAtlas) or not (isSingleCorner or string.find(lowerName, "cornertopleft$"))) then
		return
	end

	local prefix = string.sub(cornerAtlas, 1, -string.len(isSingleCorner and "Corner" or "CornerTopLeft") - 1)
	local layout = {}
	for _, corner in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight" }) do
		local atlas = isSingleCorner and cornerAtlas or FindAtlas(prefix.."Corner"..corner)
		if (not atlas) then
			return
		end
		layout[corner.."Corner"] = { atlas = atlas, mirrorLayout = isSingleCorner }
	end

	for edge, oppositeEdge in pairs(OPPOSITE_EDGES) do
		local tilePrefix = EDGE_TILE_PREFIXES[edge]
		local atlas = FindAtlas(tilePrefix..prefix.."Edge"..edge, prefix.."Edge"..edge)
		local mirrorEdge = atlas == nil
		if (mirrorEdge and isSingleCorner) then
			atlas = FindAtlas(tilePrefix..prefix.."Edge"..oppositeEdge, prefix.."Edge"..oppositeEdge)
		end
		if (not atlas) then
			return
		end
		layout[edge.."Edge"] = { atlas = atlas, mirrorLayout = mirrorEdge }
	end
	return layout
end

local atlasLayouts = {}

function RSButtonStyles.GetGameBorder(key)
	local asset = RSButtonStyles.BORDERS[key]
	if (asset) then
		if (not IsAssetAvailable(asset)) then
			return
		end
		return asset.layout and { layout = NineSliceUtil.GetLayout(asset.layout) } or asset
	end

	if (atlasLayouts[key] == nil) then
		atlasLayouts[key] = CreateAtlasLayout(key) or false
	end
	return atlasLayouts[key] and { layout = atlasLayouts[key] } or nil
end

function RSButtonStyles.GetFittingScale(key, height)
	local border = RSButtonStyles.GetGameBorder(key)
	local corner = border and border.layout and border.layout.TopLeftCorner
	local info = corner and corner.atlas and C_Texture.GetAtlasInfo(corner.atlas)
	if (not info or info.height <= 0) then
		return 1
	end
	return math.min(math.max(math.floor(height * 0.45 / info.height * 100) / 100, 0.1), 1)
end

local ROUNDED_KEYS = { rounded = true, vignette = true, line = true, thick = true, double = true, glow = true }

function RSButtonStyles.IsRoundArt(art)
	local asset = art.type == "rs" and (RSButtonStyles.RS_BACKGROUNDS[art.key] or RSButtonStyles.RS_BORDERS[art.key])
	return asset and asset.round or false
end

function RSButtonStyles.GetCornerRadius(frame)
	local art = frame.border.type == "rs" and frame.border or frame.background
	if (RSButtonStyles.IsRoundArt(art)) then
		return math.floor(math.min(frame.width, frame.height) / 2)
	elseif (art.type == "rs") then
		return math.floor(art.size * (ROUNDED_KEYS[art.key] and 0.75 or 0.35) + 0.5)
	elseif (frame.border.type == "game" and frame.border.key == "tooltip") then
		return math.floor(frame.border.size * 0.3 + 0.5)
	end
	return 0
end

function RSButtonStyles.GetStarAtlas()
	for _, atlas in ipairs(RSButtonStyles.PORTRAIT_STAR_ATLASES) do
		if (IsAssetAvailable({ atlas = atlas })) then
			return atlas
		end
	end
end

RSButtonStyles.BACKGROUND_ASSETS = { game = RSButtonStyles.BACKGROUNDS, rs = RSButtonStyles.RS_BACKGROUNDS }
RSButtonStyles.BORDER_ASSETS = { game = RSButtonStyles.BORDERS, rs = RSButtonStyles.RS_BORDERS }
RSButtonStyles.BAR_ASSETS = { game = RSButtonStyles.BARS }
RSButtonStyles.SHADOW_ASSETS = { rs = RSButtonStyles.RS_SHADOWS }

---============================================================================
-- Parts of a style, and the original one
---============================================================================

local function Art(artType, key, color, extra)
	local art = {
		type = artType,
		key = key or "",
		color = color or { 1, 1, 1, 1 },
		gradient = false,
		gradientColor = { 0, 0, 0, 1 },
		orientation = "HORIZONTAL",
		inset = 0,
		size = 16,
		scale = 1,
		height = 10,
		stretch = false,
		textureX = 0.5,
		textureY = 0.5,
		extraWidth = 0,
		extraHeight = 0,
		offsetX = 0,
		offsetY = 0,
		additive = false,
		radius = 0,
	}
	if (extra) then
		for k, v in pairs(extra) do
			art[k] = v
		end
	end
	return art
end
RSButtonStyles.CreateArt = Art

local function Merge(target, extra)
	for k, v in pairs(extra or {}) do
		target[k] = v
	end
	return target
end
RSButtonStyles.Merge = Merge

local function Text(font, size, color, extra)
	local text = {
		show = true,
		font = font or RSButtonStyles.DEFAULT_FONT,
		size = size,
		outline = "NONE",
		shadow = true,
		color = color,
		justify = "CENTER",
		width = 180,
		point = "TOP",
		relativePoint = "TOP",
		x = 0,
		y = 0,
	}
	for k, v in pairs(extra) do
		text[k] = v
	end
	return text
end

local function Element(point, relativePoint, x, y, extra)
	local element = { point = point, relativePoint = relativePoint, x = x, y = y }
	for k, v in pairs(extra) do
		element[k] = v
	end
	return element
end

local function ActionButton(iconKey, backgroundColor, extra)
	local actionButton = {
		iconType = "default",
		iconKey = iconKey,
		iconColor = { 1, 1, 1, 1 },
		iconScale = 1,
		background = Art("none", "roundedsmall", backgroundColor, { size = 8 }),
		border = Art("none", "linesmall", { 1, 1, 1, 0.6 }, { size = 8 }),
	}
	for k, v in pairs(extra) do
		actionButton[k] = v
	end
	return actionButton
end

local function ButtonText()
	return { show = false, label = "", font = RSButtonStyles.DEFAULT_FONT, size = 10, color = { 1, 1, 1, 1 }, outline = "NONE", shadow = false }
end

local function Panel(x, y, width, height, background, border, extra)
	return Element("TOPLEFT", "TOPLEFT", x, y, Merge({
		show = true,
		behind = false,
		visibility = "always",
		width = width,
		height = height,
		background = background,
		border = border or Art("none", "line", { 0.36, 0.42, 0.48, 1 }, { size = 8 }),
	}, extra))
end

RSButtonStyles.CreatePanel = Panel

local function HiddenPanel(index)
	return Panel(10 * index, -60 - 10 * index, 100, 40, Art("rs", "rounded", { 0.1, 0.12, 0.17, 0.95 }, { size = 8 }), Art("rs", "line", { 0.36, 0.42, 0.48, 1 }, { size = 8 }), { show = false })
end

-- The classic style reproduces the original button and defines every field (sanitize walks it)
RSButtonStyles.PRESETS = {}
local CLASSIC = {
	version = RSConstants.BUTTON_STYLE_VERSION,
	name = "RareScanner",
	scale = RSConstants.BUTTON_STYLE_DEFAULT_SCALE,
	frame = {
		width = 200,
		height = 50,
		background = Art("game", "parchment", nil, { inset = 3 }),
		border = Art("game", "tooltip", { 0, 0, 0, 1 }, { size = 16, hoverColor = { 0.9, 0.9, 0.9, 1 } }),
		shadow = Art("none", "soft", { 0, 0, 0, 0.7 }, { size = 16 }),
	},
	title = Text(nil, 12, { 1, 1, 1, 1 }, {
		fit = false, width = 190, y = -7,
		bar = Art("game", "header", { 1, 1, 1, 0.8 }, { height = 10 }),
	}),
	subtitle = Text(nil, 9, { 1, 1, 1, 1 }, { inline = false, fit = false, width = 186, x = -1, y = -33 }),
	model = Element("BOTTOM", "TOP", 0, 2, {
		mode = "model",
		whole = true,
		width = 150,
		height = 150,
		mask = "none",
		background = Art("none"),
		border = Art("none", nil, { 0, 0, 0, 1 }),
		overlay = { key = "none", scale = 1, x = 0, y = 0, mirror = false, behind = false, color = { 1, 1, 1, 1 } },
		star = false,
		entityShow = false,
		entityAtlas = "",
	}),
	arrows = {
		show = true,
		key = "classic",
		color = { 1, 1, 1, 1 },
		mirror = false,
		iconScale = 1,
		width = 32,
		height = 32,
		x = 35,
		y = 0,
		grouped = false,
		gap = 30,
		background = Art("none", "roundedsmall"),
		border = Art("none", "linesmall"),
	},
	navCounter = Text(nil, 9, { 1, 1, 1, 1 }, { show = false, width = 32, height = 14, point = "BOTTOMRIGHT", relativePoint = "TOPRIGHT", y = 2,
		background = Art("none", "roundedsmall", { 0.05, 0.07, 0.1, 0.9 }, { size = 6 }),
		border = Art("none", "linesmall", nil, { size = 6 }),
	}),
	loot = Element("TOP", "BOTTOM", 0, -3, {
		show = true,
		layout = "rows",
		perRow = 10,
		max = 10,
		iconSize = 20,
		spacing = 1,
		iconShape = "square",
		rarityBorder = false,
		borderThickness = 1,
		glow = 0,
		padding = 4,
		background = Art("none", "rounded", { 0.05, 0.07, 0.1, 0.9 }, { size = 8 }),
		border = Art("none", "line", nil, { size = 8 }),
	}),
	lootArrows = {
		key = "chevron",
		color = { 1, 0.82, 0.3, 1 },
		mirror = false,
		iconScale = 1,
		width = 18,
		height = 18,
		x = 20,
		y = 0,
		grouped = false,
		gap = 30,
		background = Art("none", "roundedsmall"),
		border = Art("none", "linesmall"),
	},
	lootPage = Text(nil, 9, { 1, 1, 1, 1 }, { pageFormat = "page", width = 90, relativePoint = "BOTTOM", y = -3 }),
	lootCounter = Text(nil, 9, { 1, 1, 1, 1 }, { show = false, counterFormat = "plus", width = 90, height = 12, relativePoint = "BOTTOM", y = -15,
		background = Art("none", "roundedsmall", { 0.05, 0.07, 0.1, 0.9 }, { size = 6 }),
		border = Art("none", "linesmall", nil, { size = 6 }),
	}),
	timer = Element("BOTTOM", "BOTTOM", 0, 4, { show = false, width = 190, height = 3, color = { 1, 0.75, 0.25, 1 }, backgroundColor = { 0, 0, 0, 0.5 } }),
	panel1 = HiddenPanel(1),
	panel2 = HiddenPanel(2),
	panel3 = HiddenPanel(3),
	panel4 = HiddenPanel(4),
	panel5 = HiddenPanel(5),
	panel6 = HiddenPanel(6),
	wanted = {
		icon = true,
		background = Art("game", "wanted", { 0.45, 0.3, 0.3, 1 }, { inset = 3, stretch = true }),
		border = Art("none", "line", { 0.95, 0.32, 0.36, 1 }, { size = 8, hoverColor = { 1, 0.65, 0.6, 1 } }),
		shadow = Art("none", "soft", { 0.95, 0.12, 0.18, 0.8 }, { size = 14 }),
	},
	wantedText = Element("TOP", "TOP", -1, -33, { custom = false, width = 186 }),
	close = Element("BOTTOMRIGHT", "BOTTOMRIGHT", -4, 4, ActionButton("x", { 0.6, 0.1, 0.1, 0.95 }, { width = 16, height = 16 })),
	stop = Element("BOTTOMLEFT", "BOTTOMLEFT", 5, 5, ActionButton("octagonx", { 0.6, 0.1, 0.1, 0.95 }, { width = 16, height = 16, text = ButtonText() })),
	resume = ActionButton("play", { 0.15, 0.45, 0.15, 0.95 }, { text = ButtonText() }),
}

local function CopyTable(source)
	local copy = {}
	for k, v in pairs(source) do
		copy[k] = type(v) == "table" and CopyTable(v) or v
	end
	return copy
end
RSButtonStyles.CopyTable = CopyTable
RSButtonStyles.PRESETS.classic = CLASSIC

---============================================================================
-- Validation: every style (saved, imported or edited) goes through it
---============================================================================

local NUMBER_LIMITS = {
	version = { 1, 1000 },
	width = { 1, 800 },
	gap = { 0, 200 },
	height = { 0, 600 },
	x = { -800, 800 },
	y = { -800, 800 },
	size = { 1, 96 },
	inset = { -64, 32 },
	scale = { 0.1, 3 },
	iconSize = { 8, 64 },
	spacing = { 0, 20 },
	perRow = { 1, 30 },
	max = { 1, 30 },
	iconScale = { 0.1, 1 },
	borderThickness = { 1, 4 },
	glow = { 0, 1 },
	padding = { 0, 40 },
	textureX = { 0, 1 },
	textureY = { 0, 1 },
	extraWidth = { -400, 400 },
	extraHeight = { -400, 400 },
	radius = { 0, 64 },
	offsetX = { -200, 200 },
	offsetY = { -200, 200 },
}

local ENUMS = {
	point = RSButtonStyles.POINTS,
	relativePoint = RSButtonStyles.POINTS,
	outline = RSButtonStyles.OUTLINES,
	justify = RSButtonStyles.JUSTIFY,
	orientation = RSButtonStyles.ORIENTATIONS,
	mode = RSButtonStyles.MODEL_MODES,
	iconType = RSButtonStyles.ICON_TYPES,
	mask = RSButtonStyles.MASKS,
	iconShape = RSButtonStyles.ICON_SHAPES,
	layout = RSButtonStyles.LOOT_LAYOUTS,
	pageFormat = RSButtonStyles.PAGE_FORMATS,
	counterFormat = RSButtonStyles.COUNTER_FORMATS,
	visibility = RSButtonStyles.PANEL_VISIBILITIES,
}

local function Contains(list, value)
	for _, item in ipairs(list) do
		if (item == value) then
			return true
		end
	end
	return false
end

local function IsColor(value)
	return type(value) == "table" and #value == 4 and type(value[1]) == "number"
end

local function SanitizeNumber(key, value, default)
	if (type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge) then
		return default
	end

	local limits = NUMBER_LIMITS[key]
	if (limits) then
		return math.min(math.max(value, limits[1]), limits[2])
	end
	return value
end

local function SanitizeColor(value, default)
	if (type(value) ~= "table") then
		return CopyTable(default)
	end

	local color = {}
	for i = 1, 4 do
		local component = value[i]
		if (type(component) ~= "number" or component ~= component) then
			component = default[i]
		end
		color[i] = math.min(math.max(component, 0), 1)
	end
	return color
end

local function SanitizeString(key, value, default)
	if (type(value) ~= "string") then
		return default
	end

	if (ENUMS[key]) then
		return Contains(ENUMS[key], value) and value or default
	end

	value = string.gsub(value, "|", "")
	return string.sub(value, 1, (key == "key" or key == "iconKey") and 128 or 64)
end

local function SanitizeTable(default, input)
	local output = {}
	for key, defaultValue in pairs(default) do
		local value
		if (type(input) == "table") then
			value = input[key]
		end

		if (IsColor(defaultValue)) then
			output[key] = SanitizeColor(value, defaultValue)
		elseif (type(defaultValue) == "table") then
			output[key] = SanitizeTable(defaultValue, value)
		elseif (type(defaultValue) == "number") then
			output[key] = SanitizeNumber(key, value, defaultValue)
		elseif (type(defaultValue) == "boolean") then
			if (type(value) == "boolean") then
				output[key] = value
			else
				output[key] = defaultValue
			end
		else
			output[key] = SanitizeString(key, value, defaultValue)
		end
	end
	return output
end

local function SanitizeArt(art, types, assetsByType, default)
	if (not Contains(types, art.type)) then
		art.type = default.type
		art.key = default.key
	end

	local assets = assetsByType[art.type]
	if (assets and not assets[art.key] and (art.type ~= "game" or art.key == "")) then
		art.type = default.type
		art.key = default.key
	end
end

function RSButtonStyles.GetUsedFonts(style)
	local fonts = {}
	local function AddFont(font, isUsed)
		if (isUsed and font ~= RSButtonStyles.DEFAULT_FONT and not Contains(fonts, font)) then
			tinsert(fonts, font)
		end
	end
	AddFont(style.title.font, style.title.show)
	AddFont(style.subtitle.font, style.subtitle.show)
	AddFont(style.stop.text.font, style.stop.text.show)
	AddFont(style.resume.text.font, style.resume.text.show)
	AddFont(style.lootPage.font, style.loot.show and style.loot.layout == "pages" and style.lootPage.show)
	AddFont(style.lootCounter.font, style.loot.show and style.lootCounter.show)
	AddFont(style.navCounter.font, style.arrows.show and style.navCounter.show)
	return fonts
end

function RSButtonStyles.GetFontAddon(font)
	local file = LSM:Fetch("font", font, true)
	local addonName = file and string.match(file, "[Aa][Dd][Dd][Oo][Nn][Ss][\\/]+([^\\/]+)")
	return addonName ~= ADDON_NAME and addonName or nil
end

local function SanitizeFontSources(input, style)
	local sources = {}
	local inputSources = type(input) == "table" and type(input.fontSources) == "table" and input.fontSources or {}
	for _, font in ipairs(RSButtonStyles.GetUsedFonts(style)) do
		sources[font] = SanitizeString("fontSources", inputSources[font])
	end
	return sources
end

local function IsEqual(a, b)
	if (type(a) ~= "table" or type(b) ~= "table") then
		return a == b
	end
	for key, value in pairs(a) do
		if (not IsEqual(value, b[key])) then
			return false
		end
	end
	return true
end

-- Version 1: the close and stop buttons had other options, only their position is valid
local function UpdateOldStyle(input)
	if (type(input) ~= "table" or input.version ~= 1) then
		return input
	end

	local updated = CopyTable(input)
	for _, key in ipairs({ "close", "stop" }) do
		local element = type(updated[key]) == "table" and updated[key] or {}
		updated[key] = { point = element.point, relativePoint = element.relativePoint, x = element.x, y = element.y }
	end
	return updated
end

-- isVariant: the design of a kind of alert, that can't have variants
function RSButtonStyles.Sanitize(input, isVariant)
	input = UpdateOldStyle(input)
	local style = SanitizeTable(CLASSIC, input)
	style.version = RSConstants.BUTTON_STYLE_VERSION
	style.scale = math.min(math.max(style.scale, RSConstants.BUTTON_STYLE_MIN_SCALE), RSConstants.BUTTON_STYLE_MAX_SCALE)

	SanitizeArt(style.frame.background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC.frame.background)
	SanitizeArt(style.frame.border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC.frame.border)
	SanitizeArt(style.frame.shadow, RSButtonStyles.SHADOW_TYPES, RSButtonStyles.SHADOW_ASSETS, CLASSIC.frame.shadow)
	SanitizeArt(style.title.bar, RSButtonStyles.BAR_TYPES, RSButtonStyles.BAR_ASSETS, CLASSIC.title.bar)
	SanitizeArt(style.model.background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC.model.background)
	SanitizeArt(style.model.border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC.model.border)
	SanitizeArt(style.wanted.background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC.wanted.background)
	SanitizeArt(style.wanted.border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC.wanted.border)
	SanitizeArt(style.wanted.shadow, RSButtonStyles.SHADOW_TYPES, RSButtonStyles.SHADOW_ASSETS, CLASSIC.wanted.shadow)
	-- With another frame, the wanted rares look the same unless the player changes them
	if (IsEqual(CLASSIC.wanted.background, style.wanted.background) and not IsEqual(CLASSIC.frame, style.frame)) then
		style.wanted.background.type = "none"
	end
	SanitizeArt(style.loot.background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC.loot.background)
	SanitizeArt(style.loot.border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC.loot.border)
	for _, key in ipairs({ "close", "stop", "resume", "navCounter", "lootCounter", unpack(RSButtonStyles.PANEL_KEYS) }) do
		SanitizeArt(style[key].background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC[key].background)
		SanitizeArt(style[key].border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC[key].border)
	end
	for _, key in ipairs({ "arrows", "lootArrows" }) do
		local arrows = style[key]
		SanitizeArt(arrows.background, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, CLASSIC[key].background)
		SanitizeArt(arrows.border, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, CLASSIC[key].border)
		if (arrows.key == "") then
			arrows.key = CLASSIC[key].key
		end
	end
	if (style.model.overlay.key == "") then
		style.model.overlay.key = "none"
	end

	style.fontSources = SanitizeFontSources(input, style)

	if (style.name == "") then
		style.name = CLASSIC.name
	end
	if (isVariant) then
		style.model.mode = "portrait"
	end

	if (not isVariant and type(input) == "table" and type(input.variants) == "table") then
		for _, kind in ipairs(RSButtonStyles.VARIANT_KINDS) do
			if (type(input.variants[kind]) == "table") then
				style.variants = style.variants or {}
				style.variants[kind] = RSButtonStyles.Sanitize(input.variants[kind], true)
			end
		end
	end
	return style
end

-- The design of a kind of alert. The theme itself is the one of the rares, and of the kinds without their own design
function RSButtonStyles.GetKindStyle(theme, kind)
	return theme.variants and theme.variants[kind] or theme
end

-- Copy of a design for another kind of alert: only the rares have a model. The others use the portrait mode, the one
-- of the frame of the portrait (overlay). The image is kept between treasures and events, with the first one of the
-- other kind (the rares never have it)
function RSButtonStyles.CopyForKind(style, kind)
	local copy = CopyTable(style)
	copy.variants = nil
	if (kind == "npc") then
		copy.model.entityShow = false
		return copy
	end

	copy.model.mode = "portrait"
	if (not Contains(RSButtonStyles.ENTITY_IMAGES[kind], copy.model.entityAtlas)) then
		copy.model.entityAtlas = RSButtonStyles.ENTITY_IMAGES[kind][1]
	end
	return copy
end

function RSButtonStyles.GetPreset(presetKey)
	local preset = RSButtonStyles.PRESETS[presetKey]
	if (not preset) then
		return
	end
	return RSButtonStyles.Sanitize(preset)
end

function RSButtonStyles.GetDefaultStyle()
	return RSButtonStyles.GetPreset(RSConstants.BUTTON_STYLE_DEFAULT)
end

---============================================================================
-- Export / import
---============================================================================

function RSButtonStyles.IsExportAvailable()
	return C_EncodingUtil and C_EncodingUtil.SerializeCBOR and C_EncodingUtil.CompressString and C_EncodingUtil.EncodeBase64 and true or false
end

function RSButtonStyles.Export(style)
	if (not RSButtonStyles.IsExportAvailable()) then
		return
	end

	local ok, text = pcall(function()
		local exportedStyle = RSButtonStyles.Sanitize(style)
		for _, design in ipairs({ exportedStyle, unpack(exportedStyle.variants and { exportedStyle.variants.container, exportedStyle.variants.event } or {}) }) do
			for _, font in ipairs(RSButtonStyles.GetUsedFonts(design)) do
				design.fontSources[font] = RSButtonStyles.GetFontAddon(font) or design.fontSources[font]
			end
		end
		local serialized = C_EncodingUtil.SerializeCBOR(exportedStyle)
		local compressed = C_EncodingUtil.CompressString(serialized, Enum.CompressionMethod.Deflate)
		return RSConstants.BUTTON_STYLE_EXPORT_PREFIX..C_EncodingUtil.EncodeBase64(compressed)
	end)
	return ok and text or nil
end

function RSButtonStyles.Import(text)
	if (type(text) ~= "string" or not RSButtonStyles.IsExportAvailable()) then
		return
	end

	text = string.gsub(text, "%s", "")
	local prefix = RSConstants.BUTTON_STYLE_EXPORT_PREFIX
	if (string.len(text) > RSConstants.BUTTON_STYLE_MAX_IMPORT_LENGTH or string.sub(text, 1, string.len(prefix)) ~= prefix) then
		return
	end

	local ok, data = pcall(function()
		local compressed = C_EncodingUtil.DecodeBase64(string.sub(text, string.len(prefix) + 1))
		local serialized = C_EncodingUtil.DecompressString(compressed, Enum.CompressionMethod.Deflate)
		return C_EncodingUtil.DeserializeCBOR(serialized)
	end)
	if (not ok or type(data) ~= "table") then
		return
	end

	return RSButtonStyles.Sanitize(data)
end
