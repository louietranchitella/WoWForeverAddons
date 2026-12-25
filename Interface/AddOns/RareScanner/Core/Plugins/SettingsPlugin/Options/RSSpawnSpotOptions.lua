-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSOverlayZone = private.ImportLib("RareScannerOverlayZone")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

local SPAWN_ZONE_RADIUS = 0.06 -- part of the width of the map
local SPAWN_SPOTS_DISTANCE = 0.02
local SPAWN_OUTLINE_SPOTS = 48
local MINIMAP_SPAWN_ZONE = 2

local function GetOptions()
	local args = {
		borderThickness = {
			order = 0,
			type = "range",
			name = AL["MAP_SPAWN_SPOTS_BORDER"],
			desc = AL["MAP_SPAWN_SPOTS_BORDER_DESC"],
			min	= 0,
			max	= 2,
			step = 0.1,
			get = function() return RSConfigDB.GetWorldMapOverlayBorderThickness() end,
			set = function(_, value)
				RSConfigDB.SetWorldMapOverlayBorderThickness(value)
				RSMinimap.RefreshAllData(true)
			end,
			width = "full",
		},
	}
	for i = 1, private.db.map.overlayMaxColours do
		args["colour"..i] = {
			order = i,
			type = "color",
			name = string.format(AL["MAP_SPAWN_SPOTS_COLOUR"], i),
			get = function() return RSConfigDB.GetWorldMapOverlayColour(i) end,
			set = function(_, r, g, b)
				RSConfigDB.SetWorldMapOverlayColour(i, r, g, b)
				RSMinimap.RefreshAllData(true)
			end,
			width = "full",
		}
	end
	return args
end

---============================================================================
-- Preview
---============================================================================

local function CreateSpawnZone(index)
	local centerX, centerY = 0.12 + (index - 1) % 5 * 0.19, 0.28 + math.floor((index - 1) / 5) * 0.42
	local overlay = {}
	local function AddSpot(x, y)
		tinsert(overlay, string.format("%.4f-%.4f", centerX + x, centerY + y / RSMapPreview.MAP_ASPECT))
	end
	local function GetRadius(angle)
		return SPAWN_ZONE_RADIUS * (1 + 0.15 * math.sin(angle * 3 + index) + 0.12 * math.cos(angle * 2 + index * 2))
	end

	for i = 1, SPAWN_OUTLINE_SPOTS do
		local angle = i / SPAWN_OUTLINE_SPOTS * 2 * math.pi
		AddSpot(math.cos(angle) * GetRadius(angle), math.sin(angle) * GetRadius(angle))
	end
	local steps = math.ceil(SPAWN_ZONE_RADIUS * 1.3 / SPAWN_SPOTS_DISTANCE)
	for i = -steps, steps do
		for j = -steps, steps do
			local x, y = i * SPAWN_SPOTS_DISTANCE, j * SPAWN_SPOTS_DISTANCE
			if (math.sqrt(x * x + y * y) < GetRadius(math.atan2(y, x)) - SPAWN_SPOTS_DISTANCE / 3) then
				AddSpot(x, y)
			end
		end
	end
	return { overlay = overlay, x = centerX, y = centerY, regions = { fill = {}, glow = {}, border = {} } }
end

local function DrawSpawnZone(frame, regions, zone, index, getX, getY, thickness)
	RSOverlayZone.ShowZone(frame, regions, zone, RSConfigDB.GetWorldMapOverlayColour(index))
	RSOverlayZone.PlaceZone(frame, regions, zone, getX, getY)
	RSOverlayZone.PlaceBorder(frame, regions, zone, getX, getY, thickness)
end

local function ShowMinimapZone(preview, spawnZone, zone)
	local minimap = RSMapPreview.ShowMinimap(preview, spawnZone.x, spawnZone.y)
	local function GetX(x) return (x - spawnZone.x) * RSMapPreview.MINIMAP_MAP_WIDTH + RSMapPreview.MINIMAP_SIZE / 2 end
	local function GetY(y) return -(y - spawnZone.y) * RSMapPreview.MINIMAP_MAP_WIDTH * RSMapPreview.MAP_ASPECT - RSMapPreview.MINIMAP_SIZE / 2 end
	DrawSpawnZone(minimap.Zone, minimap.zone, zone, MINIMAP_SPAWN_ZONE, GetX, GetY, RSConfigDB.GetWorldMapOverlayBorderThickness() * RSConstants.OVERLAY_ZONE_MINIMAP_BORDER_SCALE)
	RSMapPreview.AddMinimapPin(minimap, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.5, 0.5)
end

local function ShowPreview(preview)
	local map = RSMapPreview.Show(preview)
	local width, height = map:GetSize()
	local function GetX(x) return x * width end
	local function GetY(y) return -y * height end

	for i = 1, private.db.map.overlayMaxColours do
		local spawnZone = map.zones[i] or CreateSpawnZone(i)
		map.zones[i] = spawnZone
		local zone = RSOverlayZone.GetZone(spawnZone.overlay, RSMapPreview.MAP_ASPECT)
		DrawSpawnZone(map.Zones, spawnZone.regions, zone, i, GetX, GetY, RSConfigDB.GetWorldMapOverlayBorderThickness())
		RSMapPreview.AddEntityPin(map, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, spawnZone.x, spawnZone.y, i)
		if (i == MINIMAP_SPAWN_ZONE) then
			ShowMinimapZone(preview, spawnZone, zone)
		end
	end
end

local function HidePreview(preview)
	for _, spawnZone in ipairs(preview.Map.zones) do
		RSOverlayZone.HideZone(spawnZone.regions)
	end
	RSOverlayZone.HideZone(preview.Minimap.zone)
	RSMapPreview.Hide(preview)
end

RSSettingsSections.Add("spawnSpots", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
