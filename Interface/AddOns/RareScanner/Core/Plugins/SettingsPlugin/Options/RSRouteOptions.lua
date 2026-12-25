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
		displayRouteArrows = {
			order = 2,
			type = "toggle",
			name = AL["MAP_ROUTES_SHOW_ARROWS"],
			desc = AL["MAP_ROUTES_SHOW_ARROWS_DESC"],
			get = function() return RSConfigDB.IsShowingRouteArrows() end,
			set = function(_, value)
				RSConfigDB.SetShowingRouteArrows(value)
				RSRoute.RefreshRoute()
			end,
			width = "full",
		},
		routeColour = {
			order = 3,
			type = "color",
			name = AL["MAP_ROUTES_COLOUR"],
			desc = AL["MAP_ROUTES_COLOUR_DESC"],
			get = function()
				return RSConfigDB.GetRouteColour()
			end,
			set = function(_, r, g, b)
				RSConfigDB.SetRouteColour(r, g, b)
				RSRoute.RefreshRoute()
			end,
			width = "full",
		},
		routeLineThickness = {
			order = 4,
			type = "range",
			name = AL["MAP_ROUTES_LINE_THICKNESS"],
			desc = AL["MAP_ROUTES_LINE_THICKNESS_DESC"],
			min = 1,
			max = 8,
			step = 0.1,
			bigStep = 0.1,
			get = function()
				return RSConfigDB.GetRouteLineThickness()
			end,
			set = function(_, value)
				RSConfigDB.SetRouteLineThickness(value)
				RSRoute.RefreshRoute()
			end,
			width = "full",
		},
	}
end

RSSettingsSections.Add("routes", { GetOptions = GetOptions, ShowPreview = RSRoutePreview.Show, HidePreview = RSRoutePreview.Hide })
