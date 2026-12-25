-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

local OTHER_ICONS = {
	{ RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.22, 0.34 },
	{ RSIcons.GetNpcIcon, RSConstants.RED_NPC_ICON, 0.4, 0.66 },
	{ RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON, 0.34, 0.5 },
	{ RSIcons.GetEventIcon, RSConstants.NORMAL_EVENT_ICON, 0.66, 0.7 },
	{ RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON, 0.78, 0.36 },
}

local function GetOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = AL["DESIGNER_SEARCHER_NOTE"],
		},
		displaySearch = {
			order = 1,
			type = "toggle",
			name = AL["MAP_SEARCHER_DISPLAY"],
			desc = AL["MAP_SEARCHER_DISPLAY_DESC"],
			get = function() return RSConfigDB.IsShowingWorldMapSearcher() end,
			set = function(_, value)
				RSConfigDB.SetShowingWorldMapSearcher(value)
			end,
			width = "full",
		},
		clearValueOnChange = {
			order = 2,
			type = "toggle",
			name = AL["MAP_SEARCHER_CLEAR"],
			desc = AL["MAP_SEARCHER_CLEAR_DESC"],
			get = function() return RSConfigDB.IsClearingWorldMapSearcher() end,
			set = function(_, value)
				RSConfigDB.SetClearingWorldMapSearcher(value)
			end,
			width = "full",
		},
	}
end

---============================================================================
-- Preview
---============================================================================

local function CreateSearcher(parent)
	local searcher = CreateFrame("EditBox", nil, parent, "RSSearchBoxTemplate")
	searcher:SetPoint("CENTER", parent, "TOP", 0, 0)
	searcher:SetFrameLevel(parent:GetFrameLevel() + 20)
	searcher:EnableMouse(false)
	searcher.clearButton:EnableMouse(false)
	return searcher
end

local function ShowPreview(preview)
	local map = RSMapPreview.Show(preview)
	map.Searcher = map.Searcher or CreateSearcher(map)
	map.Searcher:SetText(RSNpcDB.GetNpcName(RSConstants.PREVIEW_NPC_ID) or RSConstants.PREVIEW_NPC_NAME)

	local isSearching = RSConfigDB.IsShowingWorldMapSearcher()
	map.Searcher:SetShown(isSearching)
	local pin = RSMapPreview.AddEntityPin(map, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.54, 0.44)
	pin.PulseAnim:SetPlaying(isSearching == true)
	if (not isSearching) then
		for _, icon in ipairs(OTHER_ICONS) do
			RSMapPreview.AddEntityPin(map, unpack(icon))
		end
	end
end

local function HidePreview(preview)
	preview.Map.Searcher:Hide()
	RSMapPreview.Hide(preview)
end

RSSettingsSections.Add("mapSearcher", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
