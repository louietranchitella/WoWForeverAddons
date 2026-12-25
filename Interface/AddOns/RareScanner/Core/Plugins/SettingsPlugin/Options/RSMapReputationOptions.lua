-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

local ICONS = {
	{ RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.22, 0.34, true },
	{ RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.4, 0.62 },
	{ RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON, 0.5, 0.3, true },
	{ RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.64, 0.56, true },
	{ RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON, 0.78, 0.36 },
}

local function GetOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = AL["DESIGNER_REPUTATION_NOTE"],
		},
		highlight = {
			order = 1,
			type = "toggle",
			name = AL["MAP_REPUTATION_HIGHLIGHT"],
			desc = AL["MAP_REPUTATION_HIGHLIGHT_DESC"],
			get = function() return RSConfigDB.IsHighlightingReputation() end,
			set = function(_, value)
				RSConfigDB.SetHighlightingReputation(value)
			end,
			width = "full",
		},
	}
end

---============================================================================
-- Preview
---============================================================================

local function ShowPreview(preview)
	local map = RSMapPreview.Show(preview)
	for _, icon in ipairs(ICONS) do
		local getIcon, column, x, y, hasReputation = unpack(icon)
		local pin = RSMapPreview.AddEntityPin(map, getIcon, column, x, y)
		if (hasReputation and RSConfigDB.IsHighlightingReputation()) then
			RSMapPreview.HighlightPin(pin)
		end
	end
end

RSSettingsSections.Add("mapReputation", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = RSMapPreview.Hide })
