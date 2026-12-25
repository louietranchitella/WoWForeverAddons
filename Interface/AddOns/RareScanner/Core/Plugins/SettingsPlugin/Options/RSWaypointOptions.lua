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

-- The options of an addon that isn't loaded are disabled
local function MissingNote(addonName, IsLoaded)
	return {
		order = 0,
		type = "description",
		name = string.format("|cffff9933"..AL["DESIGNER_ADDON_MISSING"].."|r", addonName),
		hidden = IsLoaded,
	}
end

local function GetIngameOptions()
	return {
		enableWaypointsSupport = {
			order = 1,
			name = AL["ENABLE_WAYPOINTS_SUPPORT"],
			desc = AL["ENABLE_WAYPOINTS_SUPPORT_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsWaypointsSupportEnabled() end,
			set = function(_, value)
				RSConfigDB.SetWaypointsSupportEnabled(value)
				if (not value) then
					RSConfigDB.SetAddingWaypointsAutomatically(false)
				end
			end,
			width = "full",
		},
		autoWaypoints = {
			order = 2,
			name = AL["ENABLE_AUTO_WAYPOINTS"],
			desc = AL["ENABLE_AUTO_WAYPOINTS_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsAddingWaypointsAutomatically() end,
			set = function(_, value)
				RSConfigDB.SetAddingWaypointsAutomatically(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsWaypointsSupportEnabled() end,
		},
	}
end

local function GetTomtomOptions()
	return {
		note = MissingNote("TomTom", function() return TomTom ~= nil end),
		enableTomtomSupport = {
			order = 1,
			name = AL["ENABLE_TOMTOM_SUPPORT"],
			desc = AL["ENABLE_TOMTOM_SUPPORT_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsTomtomSupportEnabled() end,
			set = function(_, value)
				RSConfigDB.SetTomtomSupportEnabled(value)
				if (not value) then
					RSConfigDB.SetAddingTomtomWaypointsAutomatically(false)
				end
			end,
			width = "full",
			disabled = function() return not TomTom end,
		},
		autoTomtomWaypoints = {
			order = 2,
			name = AL["ENABLE_AUTO_TOMTOM_WAYPOINTS"],
			desc = AL["ENABLE_AUTO_TOMTOM_WAYPOINTS_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsAddingTomtomWaypointsAutomatically() end,
			set = function(_, value)
				RSConfigDB.SetAddingTomtomWaypointsAutomatically(value)
			end,
			width = "full",
			disabled = function() return not TomTom or not RSConfigDB.IsTomtomSupportEnabled() end,
		},
		showTomtomWorldmapIcon = {
			order = 3,
			name = AL["SHOW_TOMTOM_WORLDMAP_ICON"],
			desc = AL["SHOW_TOMTOM_WORLDMAP_ICON_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsShowingTomtomWorldmapIcon() end,
			set = function(_, value)
				RSConfigDB.SetShowingTomtomWorldmapIcon(value)
			end,
			width = "full",
			disabled = function() return not TomTom end,
		},
	}
end

local function GetWaypointUIOptions()
	return {
		note = MissingNote("WaypointUI", function() return WaypointUIAPI ~= nil end),
		enableWaypointUISupport = {
			order = 1,
			name = AL["ENABLE_WAYPOINTUI_SUPPORT"],
			desc = AL["ENABLE_WAYPOINTUI_SUPPORT_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsWaypointUISupportEnabled() end,
			set = function(_, value)
				RSConfigDB.SetWaypointUISupportEnabled(value)
				if (not value) then
					RSConfigDB.SetAddingWaypointUIWaypointsAutomatically(false)
				end
			end,
			width = "full",
			disabled = function() return not WaypointUIAPI end,
		},
		autoWaypointUIWaypoints = {
			order = 2,
			name = AL["ENABLE_AUTO_WAYPOINTUI_WAYPOINTS"],
			desc = AL["ENABLE_AUTO_WAYPOINTUI_WAYPOINTS_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsAddingWaypointUIWaypointsAutomatically() end,
			set = function(_, value)
				RSConfigDB.SetAddingWaypointUIWaypointsAutomatically(value)
			end,
			width = "full",
			disabled = function() return not WaypointUIAPI or not RSConfigDB.IsWaypointUISupportEnabled() end,
		},
	}
end

local function GetOptions()
	return {
		ingame = RSSettingsSections.Group(1, AL["INGAME_WAYPOINTS"], GetIngameOptions()),
		tomtom = RSSettingsSections.Group(2, AL["TOMTOM_WAYPOINTS"], GetTomtomOptions()),
		waypointUI = RSSettingsSections.Group(3, AL["WAYPOINTUI_WAYPOINTS"], GetWaypointUIOptions()),
	}
end

RSSettingsSections.Add("waypoints", { GetOptions = GetOptions })
