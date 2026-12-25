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
local RSWorldMap = private.ImportLib("RareScannerWorldMap")

local function GetOptions()
	return {
		supportIngameIcons = {
			order = 1,
			type = "toggle",
			name = AL["MAP_SUPPORT_INGAME_ICONS"],
			desc = AL["MAP_SUPPORT_INGAME_ICONS_DESC"],
			get = function() return RSConfigDB.IsSupportingMapIcons() end,
			set = function(_, value)
				RSConfigDB.SetSupportingMapIcons(value)
			end,
			width = "full",
		},
		displayFilteredIngameIcons = {
			order = 2,
			type = "toggle",
			name = AL["DISPLAY_MAP_FILTERED_INGAME_ICONS"],
			desc = AL["DISPLAY_MAP_FILTERED_INGAME_ICONS_DESC"],
			get = function() return RSConfigDB.IsShowingFilteredIngameMapIcons() end,
			set = function(_, value)
				RSConfigDB.SetShowingFilteredIngameMapIcons(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsSupportingMapIcons() end,
		},
		playerPin = {
			order = 3,
			type = "toggle",
			name = AL["MAP_PLAYER_KEEP_PLAYER_ONTOP"],
			desc = AL["MAP_PLAYER_KEEP_PLAYER_ONTOP_DESC"],
			get = function() return RSConfigDB.IsShowingPlayerPinOnTop() end,
			set = function(_, value)
				RSConfigDB.SetShowingPlayerPinOnTop(value)
				if (value) then
					RSWorldMap:CreatePlayerPin()
				else
					RSWorldMap:DisablePlayerPin()
				end
			end,
			width = "full",
		},
	}
end

RSSettingsSections.Add("blizzardIcons", { GetOptions = GetOptions })
