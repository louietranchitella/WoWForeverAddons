-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local function GetOptions()
	return {
		ingame = {
			order = 1,
			type = "toggle",
			name = AL["MAP_WAYPOINT_INGAME"],
			desc = AL["MAP_WAYPOINT_INGAME_DESC"],
			get = function() return RSConfigDB.IsAddingWorldMapIngameWaypoints() end,
			set = function(_, value)
				RSConfigDB.SetAddingWorldMapIngameWaypoints(value)
			end,
			width = "full",
		},
		tomtom = {
			order = 2,
			type = "toggle",
			name = AL["MAP_WAYPOINT_TOMTOM"],
			desc = AL["MAP_WAYPOINT_TOMTOM_DESC"],
			get = function() return RSConfigDB.IsAddingWorldMapTomtomWaypoints() end,
			set = function(_, value)
				RSConfigDB.SetAddingWorldMapTomtomWaypoints(value)
			end,
			width = "full",
			disabled = function() return not TomTom end,
		},
		waypointUI = {
			order = 3,
			type = "toggle",
			name = AL["MAP_WAYPOINT_WAYPOINTUI"],
			desc = AL["MAP_WAYPOINT_WAYPOINTUI_DESC"],
			get = function() return RSConfigDB.IsAddingWorldMapWaypointUIWaypoints() end,
			set = function(_, value)
				RSConfigDB.SetAddingWorldMapWaypointUIWaypoints(value)
			end,
			width = "full",
			disabled = function() return not WaypointUIAPI end,
		},
	}
end

RSSettingsSections.Add("mapWaypoints", { GetOptions = GetOptions })
