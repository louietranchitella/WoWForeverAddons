-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSGuideDB = private.ImportLib("RareScannerGuideDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

-- RareScanner service libraries
local RSGuidePOI = private.ImportLib("RareScannerGuidePOI")
local RSNpcPOI = private.ImportLib("RareScannerNpcPOI")

local function GetNote()
	local name = RSNpcDB.GetNpcName(RSConstants.PREVIEW_GUIDE_NPC_ID) or RSConstants.PREVIEW_GUIDE_NPC_NAME
	return string.format("%s\n|T%s:16:16|t %s\n|T%s:16:16|t %s", string.format(AL["DESIGNER_GUIDE_NOTE"], name),
		RSConstants.GUIDE_FLAG_TEXTURE, AL["GUIDE_PATH_START"], RSConstants.GUIDE_ENTRANCE_TEXTURE, AL["GUIDE_ENTRANCE"])
end

local function GetOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = GetNote(),
		},
		automatic = {
			order = 1,
			type = "toggle",
			name = AL["MAP_GUIDE_AUTOMATIC"],
			desc = AL["MAP_GUIDE_AUTOMATIC_DESC"],
			get = function() return RSConfigDB.IsShowingAutoGuidanceIcons() end,
			set = function(_, value)
				RSConfigDB.SetShowingAutoGuidanceIcons(value)
			end,
			width = "full",
		},
	}
end

---============================================================================
-- Preview
---============================================================================

local function ShowPreview(preview)
	local npcID, mapID = RSConstants.PREVIEW_GUIDE_NPC_ID, RSConstants.PREVIEW_GUIDE_MAP_ID
	local map = RSMapPreview.Show(preview, mapID)
	local npcPOI = RSNpcPOI.GetNpcPOI(npcID, mapID, RSNpcDB.GetInternalNpcInfo(npcID))
	RSMapPreview.AddEntityPin(map, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, npcPOI.x, npcPOI.y)
	if (RSConfigDB.IsShowingAutoGuidanceIcons()) then
		for pinType, guideInfo in pairs(RSGuideDB.GetNpcGuide(npcID, mapID)) do
			local guidePOI = RSGuidePOI.GetGuidePOI(npcID, pinType, guideInfo)
			RSMapPreview.AddEntityPin(map, function() return guidePOI.texture, { 0, 1, 0, 1 } end, nil, guidePOI.x, guidePOI.y)
		end
	end
end

RSSettingsSections.Add("mapGuide", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = RSMapPreview.Hide })
