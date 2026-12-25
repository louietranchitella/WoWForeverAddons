-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSMapPreview = private.NewLib("RareScannerMapPreview")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local MEDIA = [[Interface\AddOns\RareScanner\Media\Textures\Designer\]]
RSMapPreview.MAP_ASPECT = 2 / 3
RSMapPreview.MINIMAP_SIZE = 165
RSMapPreview.MINIMAP_MAP_WIDTH = 700
local GAME_MINIMAP_SIZE = 198
local MINIMAP_ALONE_SCALE = 2
local MINIMAP_BORDER = "UI-HUD-Minimap-Frame"
local CIRCLE_MASK = [[Interface\CharacterFrame\TempPortraitAlphaMask]]
local ICON_SIZE = 32
local HIGHLIGHT_RING_SCALE = 28 / ICON_SIZE
RSMapPreview.WORLDMAP_ICON_SIZE = ICON_SIZE * 0.75 -- the icons of the world map without zoom

local function CreateMap(parent)
	local map = CreateFrame("Frame", nil, parent)
	map:SetPoint("TOP", parent, "TOP", 0, -RSSettingsSections.PREVIEW_MARGIN)

	map.Art = CreateFrame("Frame", nil, map)
	map.Art:SetAllPoints(map)
	map.Art:SetClipsChildren(true)
	map.Background = map.Art:CreateTexture(nil, "BACKGROUND")
	map.Background:SetAllPoints(map.Art)
	map.Background:SetColorTexture(0.2, 0.17, 0.12, 1)
	map.Tiles = CreateFrame("Frame", nil, map.Art)
	map.Tiles:SetAllPoints(map.Art)
	map.tiles = {}

	map.Zones = CreateFrame("Frame", nil, map)
	map.Zones:SetAllPoints(map)
	map.Zones:SetFrameLevel(map:GetFrameLevel() + 5)
	map.zones = {}
	map.Route = CreateFrame("Frame", nil, map)
	map.Route:SetAllPoints(map)
	map.Route:SetFrameLevel(map:GetFrameLevel() + 5)
	map.lines = {}
	map.Pins = CreateFrame("Frame", nil, map)
	map.Pins:SetAllPoints(map)
	map.Pins:SetFrameLevel(map:GetFrameLevel() + 10)
	map.pins = {}
	return map
end

local function LoadMapArt(mapID, parent, tiles, width, x, y, mask)
	local layers = C_Map.GetMapArtLayers(mapID)
	local textures = C_Map.GetMapArtLayerTextures(mapID, 1)
	if (not layers or not layers[1] or not textures) then
		return
	end

	local layer = layers[1]
	local scale = width / layer.layerWidth
	local columns = math.ceil(layer.layerWidth / layer.tileWidth)
	for i, file in ipairs(textures) do
		local tile = tiles[i]
		if (not tile) then
			tile = parent:CreateTexture(nil, "ARTWORK")
			tiles[i] = tile
			if (mask) then
				tile:AddMaskTexture(mask)
			end
		end
		tile:SetTexture(file)
		tile:SetSize(layer.tileWidth * scale, layer.tileHeight * scale)
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT", parent, "TOPLEFT", x + (i - 1) % columns * layer.tileWidth * scale, y - math.floor((i - 1) / columns) * layer.tileHeight * scale)
	end
end

local function HidePins(owner)
	for _, pin in ipairs(owner.pins) do
		pin.PulseAnim:Stop()
		if (pin.HighlightRing) then
			pin.HighlightRingAnim:Stop()
			pin.HighlightRing:Hide()
		end
		pin:Hide()
	end
	owner.numPins = 0
end

local function CreatePin(parent)
	local pin = CreateFrame("Frame", nil, parent)
	pin.Texture = pin:CreateTexture(nil, "ARTWORK")
	pin.Texture:SetAllPoints(pin)
	pin.Number = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
	pin.Number:SetPoint("TOP", pin, "BOTTOM", 0, 2)

	pin.PulseAnim = pin:CreateAnimationGroup()
	pin.PulseAnim:SetLooping("BOUNCE")
	local scale = pin.PulseAnim:CreateAnimation("Scale")
	scale:SetDuration(0.6)
	scale:SetScaleFrom(1, 1)
	scale:SetScaleTo(1.6, 1.6)
	return pin
end

function RSMapPreview.AddPin(owner, parent, texture, texCoords, size, x, y, number)
	owner.numPins = owner.numPins + 1
	local pin = owner.pins[owner.numPins] or CreatePin(parent)
	owner.pins[owner.numPins] = pin
	pin:SetSize(size, size)
	pin:ClearAllPoints()
	pin:SetPoint("CENTER", parent, "TOPLEFT", x * owner:GetWidth(), -y * owner:GetHeight())
	pin.Texture:SetTexture(texture)
	pin.Texture:SetTexCoord(unpack(texCoords))
	pin.Number:SetText(number or "")
	pin:Show()
	return pin
end

-- The same ring of RSEntityPinTemplate
function RSMapPreview.HighlightPin(pin)
	if (not pin.HighlightRing) then
		pin.HighlightRing = pin:CreateTexture(nil, "OVERLAY")
		pin.HighlightRing:SetTexture([[Interface\Minimap\UI-Minimap-Ping-Expand]])
		pin.HighlightRing:SetBlendMode("ADD")
		pin.HighlightRing:SetAlpha(0)
		pin.HighlightRing:SetPoint("CENTER")

		pin.HighlightRingAnim = pin.HighlightRing:CreateAnimationGroup()
		pin.HighlightRingAnim:SetLooping("REPEAT")
		local scale = pin.HighlightRingAnim:CreateAnimation("Scale")
		scale:SetDuration(1)
		scale:SetScaleFrom(0.8, 0.8)
		scale:SetScaleTo(1.8, 1.8)
		local fadeIn = pin.HighlightRingAnim:CreateAnimation("Alpha")
		fadeIn:SetDuration(0.3)
		fadeIn:SetFromAlpha(0)
		fadeIn:SetToAlpha(0.8)
		local fadeOut = pin.HighlightRingAnim:CreateAnimation("Alpha")
		fadeOut:SetStartDelay(0.3)
		fadeOut:SetDuration(0.7)
		fadeOut:SetFromAlpha(0.8)
		fadeOut:SetToAlpha(0)
	end
	local size = pin:GetWidth() * HIGHLIGHT_RING_SCALE
	pin.HighlightRing:SetSize(size, size)
	pin.HighlightRing:Show()
	pin.HighlightRingAnim:Play()
end

function RSMapPreview.AddEntityPin(map, getIcon, column, x, y, number)
	local texture, texCoords = getIcon(column)
	local size = RSMapPreview.WORLDMAP_ICON_SIZE * RSConfigDB.GetIconsWorldMapScale()
	return RSMapPreview.AddPin(map, map.Pins, texture, texCoords, size, x, y, number)
end

local function CreateMinimap(parent)
	local minimap = CreateFrame("Frame", nil, parent)
	minimap:SetSize(RSMapPreview.MINIMAP_SIZE, RSMapPreview.MINIMAP_SIZE)
	minimap.Background = minimap:CreateTexture(nil, "BACKGROUND")
	minimap.Background:SetAllPoints(minimap)
	minimap.Background:SetTexture(MEDIA.."BgCircle")
	minimap.Background:SetVertexColor(0.25, 0.36, 0.2, 1)
	minimap.Mask = minimap:CreateMaskTexture()
	minimap.Mask:SetAllPoints(minimap)
	minimap.Mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	minimap.tiles = {}
	minimap.zone = { fill = {}, glow = {}, border = {} }

	minimap.Zone = CreateFrame("Frame", nil, minimap)
	minimap.Zone:SetAllPoints(minimap)
	minimap.Zone:SetFrameLevel(minimap:GetFrameLevel() + 2)
	minimap.Pins = CreateFrame("Frame", nil, minimap)
	minimap.Pins:SetAllPoints(minimap)
	minimap.Pins:SetFrameLevel(minimap:GetFrameLevel() + 4)

	local border = CreateFrame("Frame", nil, minimap)
	border:SetPoint("CENTER")
	border:SetFrameLevel(minimap:GetFrameLevel() + 10)
	minimap.Border = border:CreateTexture(nil, "OVERLAY")
	minimap.Border:SetAllPoints(border)
	local atlas = C_Texture.GetAtlasInfo(MINIMAP_BORDER)
	if (atlas) then
		local scale = RSMapPreview.MINIMAP_SIZE / GAME_MINIMAP_SIZE
		border:SetSize(atlas.width * scale, atlas.height * scale)
		minimap.Border:SetAtlas(MINIMAP_BORDER)
	else
		border:SetSize(RSMapPreview.MINIMAP_SIZE, RSMapPreview.MINIMAP_SIZE)
		minimap.Border:SetTexture(MEDIA.."BorderCircleBevel")
		minimap.Border:SetVertexColor(0.8, 0.65, 0.35, 1)
	end

	minimap.Label = minimap:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	minimap.Label:SetPoint("RIGHT", minimap, "LEFT", -34, 0)
	minimap.Label:SetText(AL["DESIGNER_PREVIEW_MINIMAP"])
	minimap.Player = minimap.Pins:CreateTexture(nil, "OVERLAY")
	minimap.Player:SetTexture([[Interface\Minimap\MinimapArrow]])
	minimap.Player:SetSize(26, 26)
	minimap.Player:SetPoint("CENTER")
	minimap.Player:Hide()
	minimap.Route = minimap.Zone
	minimap.lines = {}
	minimap.pins = {}
	minimap.numPins = 0
	return minimap
end

-- mapID: optional, the map by default is PREVIEW_MAP_ID
function RSMapPreview.Show(preview, mapID)
	if (not preview.Map) then
		preview.Map = CreateMap(preview)
		preview.Minimap = CreateMinimap(preview)
	end

	local map = preview.Map
	local width = preview:GetWidth() - RSSettingsSections.PREVIEW_MARGIN * 2
	map:SetSize(width, width * RSMapPreview.MAP_ASPECT)
	LoadMapArt(mapID or RSConstants.PREVIEW_MAP_ID, map.Tiles, map.tiles, width, 0, 0)
	HidePins(map)
	HidePins(preview.Minimap)
	map:Show()
	return map
end

function RSMapPreview.Hide(preview)
	HidePins(preview.Map)
	HidePins(preview.Minimap)
	preview.Map:Hide()
	preview.Minimap:Hide()
end

-- x and y: part of the map in the center of the minimap
-- isAlone: bigger and without the map
function RSMapPreview.ShowMinimap(preview, x, y, isAlone)
	local minimap = preview.Minimap
	minimap:ClearAllPoints()
	if (isAlone) then
		minimap:SetPoint("CENTER", preview, "CENTER", 0, 0)
	else
		minimap:SetPoint("TOPRIGHT", preview.Map, "BOTTOMRIGHT", -40, -31)
	end
	minimap:SetScale(isAlone and MINIMAP_ALONE_SCALE or 1)
	minimap:SetAlpha((isAlone or RSConfigDB.IsShowingMinimapIcons()) and 1 or 0.4)
	minimap.Label:SetShown(not isAlone)
	minimap:Show()
	preview.Map:SetShown(not isAlone)
	LoadMapArt(RSConstants.PREVIEW_MAP_ID, minimap, minimap.tiles, RSMapPreview.MINIMAP_MAP_WIDTH, RSMapPreview.MINIMAP_SIZE / 2 - x * RSMapPreview.MINIMAP_MAP_WIDTH, y * RSMapPreview.MINIMAP_MAP_WIDTH * RSMapPreview.MAP_ASPECT - RSMapPreview.MINIMAP_SIZE / 2, minimap.Mask)
	return minimap
end

function RSMapPreview.AddMinimapPin(minimap, getIcon, column, x, y)
	if (not RSConfigDB.IsShowingMinimapIcons()) then
		return
	end

	local texture, texCoords = getIcon(column)
	RSMapPreview.AddPin(minimap, minimap.Pins, texture, texCoords, ICON_SIZE * RSConfigDB.GetIconsMinimapScale(), x, y)
end

function RSMapPreview.ShowMinimapIcons(preview, isAlone)
	local minimap = RSMapPreview.ShowMinimap(preview, 0.5, 0.5, isAlone)
	for i, icon in ipairs({ { RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON }, { RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON },
		{ RSIcons.GetEventIcon, RSConstants.NORMAL_EVENT_ICON }, { RSIcons.GetNpcIcon, RSConstants.RED_NPC_ICON } }) do
		RSMapPreview.AddMinimapPin(minimap, icon[1], icon[2], i % 2 == 0 and 0.68 or 0.32, i <= 2 and 0.34 or 0.68)
	end
end
