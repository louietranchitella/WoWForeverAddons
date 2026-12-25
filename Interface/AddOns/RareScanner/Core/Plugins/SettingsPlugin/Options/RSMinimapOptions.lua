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
		minimapButton = {
			order = 1,
			type = "toggle",
			name = AL["DISPLAY_MINIMAP_BUTTON"],
			desc = AL["DISPLAY_MINIMAP_BUTTON_DESC"],
			get = function() return RSConfigDB.IsShowingMinimapButton() end,
			set = function(_, value)
				RSConfigDB.SetShowingMinimapButton(value)
				RSMinimap.ToggleMinimapButton()
			end,
			width = "full",
		},
		ignoreWmOnMinimap = {
			order = 2,
			type = "toggle",
			name = string.format(AL["IGNORE_WORLDMAP_SHOW_ON_MINIMAP"], AL["MAP_MENU_SHOW"]),
			desc = string.format(AL["IGNORE_WORLDMAP_SHOW_ON_MINIMAP_DESC"], AL["MAP_MENU_SHOW"]),
			get = function() return RSConfigDB.IsIgnoringWorldMapFiltersOnMinimap() end,
			set = function(_, value)
				RSConfigDB.SetIgnoringWorldMapFiltersOnMinimap(value)
				RSMinimap.RefreshAllData(true)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsShowingMinimapIcons() end,
		},
		showTomtomMinimapIcon = {
			order = 3,
			type = "toggle",
			name = AL["SHOW_TOMTOM_MINIMAP_ICON"],
			desc = AL["SHOW_TOMTOM_MINIMAP_ICON_DESC"],
			get = function() return RSConfigDB.IsShowingTomtomMinimapIcon() end,
			set = function(_, value)
				RSConfigDB.SetShowingTomtomMinimapIcon(value)
			end,
			width = "full",
			disabled = function() return not TomTom end,
		},
	}
end

RSSettingsSections.Add("minimap", { GetOptions = GetOptions })
