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
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

local function GetOptions()
	return {
		iconStyleNote = {
			order = 0,
			type = "description",
			name = string.format(AL["DESIGNER_MINIMAP_ICONS_NOTE"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_CUSTOMIZATION"], AL["DESIGNER_GROUP_MAP"], AL["DESIGNER_SECTION_MAPICONS"] })),
			arg = "mapIcons/iconStyles",
		},
		displayMinimapIcons = {
			order = 1,
			type = "toggle",
			name = AL["DISPLAY_MINIMAP_ICONS"],
			desc = AL["DISPLAY_MINIMAP_ICONS_DESC"],
			get = function() return RSConfigDB.IsShowingMinimapIcons() end,
			set = function(_, value)
				RSConfigDB.SetShowingMinimapIcons(value)
				RSMinimap.RefreshAllData(true)
			end,
			width = "full",
		},
		minimapscale = {
			order = 2,
			type = "range",
			name = AL["MINIMAP_SCALE_ICONS"],
			desc = AL["MINIMAP_SCALE_ICONS_DESC"],
			min	= 0.3,
			max	= 1.4,
			step = 0.01,
			bigStep = 0.05,
			get = function() return RSConfigDB.GetIconsMinimapScale() end,
			set = function(_, value)
				private.db.map.minimapscale = value
				RSMinimap.RefreshAllData(true)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsShowingMinimapIcons() end,
		},
	}
end

local function ShowPreview(preview)
	RSMapPreview.Show(preview)
	RSMapPreview.ShowMinimapIcons(preview, true)
end

RSSettingsSections.Add("minimapIcons", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = RSMapPreview.Hide })
