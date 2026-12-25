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
local RSMap = private.ImportLib("RareScannerMap")

local function GetOptions()
	return {
		worldmapButton = {
			order = 1,
			type = "toggle",
			name = AL["DISPLAY_WORLDMAP_BUTTON"],
			desc = AL["DISPLAY_WORLDMAP_BUTTON_DESC"],
			get = function() return RSConfigDB.IsShowingWorldmapButton() end,
			set = function(_, value)
				RSConfigDB.SetShowingWorldmapButton(value)
				RSMap.ToggleWorldmapButton()
			end,
			width = "full",
		},
	}
end

RSSettingsSections.Add("mapButton", { GetOptions = GetOptions })
