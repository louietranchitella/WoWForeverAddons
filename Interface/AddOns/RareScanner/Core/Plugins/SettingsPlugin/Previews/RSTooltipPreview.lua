-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSTooltipPreview = private.NewLib("RareScannerTooltipPreview")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

-- RareScanner service libraries
local RSNpcPOI = private.ImportLib("RareScannerNpcPOI")
local RSTooltip = private.ImportLib("RareScannerTooltip")

local function GetPreviewPOI()
	local npcID = RSConstants.PREVIEW_NPC_ID
	local POI = RSNpcPOI.GetNpcPOI(npcID, RSConstants.PREVIEW_NPC_MAP_ID, RSNpcDB.GetInternalNpcInfo(npcID))
	POI.name = POI.name or RSConstants.PREVIEW_NPC_NAME
	POI.isDiscovered = true
	POI.foundTime = time() - 3600
	return POI
end

function RSTooltipPreview.LoadItems(preview)
	if (preview.itemsRequested) then
		return
	end

	preview.itemsRequested = true
	local items = ContinuableContainer:Create()
	for _, itemID in ipairs(RSNpcDB.GetNpcLoot(RSConstants.PREVIEW_NPC_ID) or {}) do
		items:AddContinuable(Item:CreateFromItemID(itemID))
	end
	-- If they were already loaded it's called at once, before showing the tooltip
	local isWaiting = false
	items:ContinueOnLoad(function()
		if (isWaiting and preview:IsVisible()) then
			RSSettingsFrame:RefreshPreview()
		end
	end)
	isWaiting = true
end

local function PlaceTooltip(preview, tooltip, bottom)
	local position = RSConfigDB.GetWorldMapLootAchievTooltipPosition()
	local side = string.find(position, "LEFT") and "RIGHT" or (string.find(position, "RIGHT") and "LEFT" or "")
	local isUnder = string.find(position, "TOP") ~= nil
	local x = side == "RIGHT" and -RSSettingsSections.PREVIEW_MARGIN or (side == "LEFT" and RSSettingsSections.PREVIEW_MARGIN or 0)
	tooltip:ClearAllPoints()
	tooltip:SetPoint((isUnder and "BOTTOM" or "TOP")..side, preview, (isUnder and "BOTTOM" or "TOP")..side, x, isUnder and bottom or -RSSettingsSections.PREVIEW_MARGIN)
end

-- The close button, the loot and the drag of the tooltip would change the real one
local function BlockMouse(preview, tooltip)
	preview.TooltipBlocker = preview.TooltipBlocker or CreateFrame("Frame", nil, preview)
	local blocker = preview.TooltipBlocker
	blocker:SetFrameStrata(tooltip:GetFrameStrata())
	blocker:SetFrameLevel(tooltip:GetFrameLevel() + 100)
	blocker:SetAllPoints(tooltip)
	blocker:EnableMouse(true)
	blocker:Show()
end

-- pinKey: key of the pin of the tooltip in the preview. bottom: space used by other elements under the tooltip
function RSTooltipPreview.Show(preview, pinKey, sample, show, isLink, hasLoot, bottom)
	preview[pinKey] = preview[pinKey] or CreateFrame("Frame", nil, preview)
	local pin = preview[pinKey]
	pin.sample = sample
	RSTooltipPreview.LoadItems(preview)
	preview.shownTooltipPin = pin
	pin.POI = GetPreviewPOI()
	show(pin)
	if (not pin.tooltip) then
		return
	end

	PlaceTooltip(preview, pin.tooltip, bottom)
	BlockMouse(preview, pin.tooltip)
	pin.tooltip:SetScript("OnLeave", nil)
	if (hasLoot) then
		RSTooltip.ShowItemTooltip(pin.tooltip, RSConstants.PREVIEW_NPC_ID, RSConstants.PREVIEW_ITEM_ID, isLink)
	end
end

function RSTooltipPreview.Hide(preview)
	RSTooltip.HideItemTooltip()
	if (preview.TooltipBlocker) then
		preview.TooltipBlocker:ClearAllPoints()
		preview.TooltipBlocker:Hide()
	end
	local pin = preview.shownTooltipPin
	if (pin and pin.tooltip) then
		RSTooltip.HideTooltip(pin.tooltip, true)
		pin.tooltip = nil
	end
	preview.shownTooltipPin = nil
end
