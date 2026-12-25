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
local RSRoutePreview = private.ImportLib("RareScannerRoutePreview")

-- RareScanner service libraries
local RSRoute = private.ImportLib("RareScannerRoute")

local function GetOptions()
	return {
		routeStyleNote = {
			order = 0,
			type = "description",
			name = string.format(AL["DESIGNER_MINIMAP_ROUTES_NOTE"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_CUSTOMIZATION"], AL["DESIGNER_GROUP_MAP"], AL["DESIGNER_SECTION_ROUTES"] })),
			arg = "routes/routeColour",
		},
		displayMinimapRoute = {
			order = 1,
			type = "toggle",
			name = AL["MAP_ROUTES_SHOW_MINIMAP"],
			desc = AL["MAP_ROUTES_SHOW_MINIMAP_DESC"],
			get = function() return RSConfigDB.IsShowingMinimapRoute() end,
			set = function(_, value)
				RSConfigDB.SetShowingMinimapRoute(value)
				RSRoute.RefreshRoute()
			end,
			width = "full",
		},
	}
end

RSSettingsSections.Add("minimapRoutes", { GetOptions = GetOptions, ShowPreview = RSRoutePreview.ShowMinimap, HidePreview = RSRoutePreview.Hide })
