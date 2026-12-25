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

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

local function GetOptions()
	return {
		timers = RSSettingsSections.Group(1, AL["MAP_TIMERS"], {
			maxSeenTime = {
				order = 1,
				type = "range",
				name = AL["MAP_SHOW_ICON_MAX_SEEN_TIME"],
				desc = AL["MAP_SHOW_ICON_MAX_SEEN_TIME_DESC"],
				min	= 0,
				max	= 30,
				step = 1,
				bigStep = 1,
				get = function() return RSConfigDB.GetMaxSeenTimeFilter() end,
				set = function(_, value)
					RSConfigDB.SetMaxSeenTimeFilter(value, true)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
				disabled = function() return (not RSConfigDB.IsShowingNpcs()) end,
			},
			maxSeenTimeContainer = {
				order = 2,
				type = "range",
				name = AL["MAP_SHOW_ICON_CONTAINER_MAX_SEEN_TIME"],
				desc = AL["MAP_SHOW_ICON_CONTAINER_MAX_SEEN_TIME_DESC"],
				min	= 0,
				max	= 15,
				step = 1,
				bigStep = 1,
				get = function() return RSConfigDB.GetMaxSeenContainerTimeFilter() end,
				set = function(_, value)
					RSConfigDB.SetMaxSeenContainerTimeFilter(value, true)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
				disabled = function() return (not RSConfigDB.IsShowingContainers()) end,
			},
			maxSeenTimeEvent = {
				order = 3,
				type = "range",
				name = AL["MAP_SHOW_ICON_EVENT_MAX_SEEN_TIME"],
				desc = AL["MAP_SHOW_ICON_EVENT_MAX_SEEN_TIME_DESC"],
				min	= 0,
				max	= 15,
				step = 1,
				bigStep = 1,
				get = function() return RSConfigDB.GetMaxSeenEventTimeFilter() end,
				set = function(_, value)
					RSConfigDB.SetMaxSeenEventTimeFilter(value, true)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
				disabled = function() return (not RSConfigDB.IsShowingEvents()) end,
			},
		}),
	}
end

RSSettingsSections.Add("iconTimers", { GetOptions = GetOptions })
