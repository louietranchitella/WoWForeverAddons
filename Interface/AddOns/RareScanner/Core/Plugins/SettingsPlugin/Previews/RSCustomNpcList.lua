-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSCustomNpcList = private.NewLib("RareScannerCustomNpcList")

-- RareScanner database libraries
local RSMapDB = private.ImportLib("RareScannerMapDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSTooltipScanners = private.ImportLib("RareScannerTooltipScanners")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSScrollList = private.ImportLib("RareScannerScrollList")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")

-- RareScanner service libraries
local RSCustomNpcs = private.ImportLib("RareScannerCustomNpcs")

local ROW_HEIGHT = 22
local EXPORT_ICON_INDEX = 27 -- position in the atlas of the icons of the menu, from 0

local collapsedGroups = {}

function RSCustomNpcList.GetNpcName(npcID)
	return RSTooltipScanners.ReadNpcName(npcID) or string.format("NPC %s", npcID)
end

function RSCustomNpcList.GetZoneName(mapID)
	return mapID == RSConstants.ALL_ZONES_CUSTOM_NPC and AL["ALL_ZONES"] or RSMapDB.GetMapName(mapID) or tostring(mapID)
end

local function SortByName(a, b)
	if (a.name ~= b.name) then
		return a.name < b.name
	end
	return (a.npcID or a.group) < (b.npcID or b.group)
end

-- Groups sorted by name, each one with its NPCs sorted by name. The search ignores the collapsed groups
local function GetItems(search)
	local groups = {}
	for group, npcIDs in pairs(RSCustomNpcs.GetNpcsByGroup()) do
		local item = { group = group, name = RSNpcDB.GetCustomNpcGroupByKey(group), npcs = {}, isExportable = false }
		for _, npcID in ipairs(npcIDs) do
			local isSaved = RSCustomNpcs.IsSaved(npcID)
			item.isExportable = item.isExportable or isSaved
			local name = RSCustomNpcList.GetNpcName(npcID)
			if (search == "" or RSUtils.Contains(name, search) or tostring(npcID) == search) then
				tinsert(item.npcs, { npcID = npcID, name = name, isExportable = isSaved })
			end
		end
		if (search == "" or #item.npcs > 0) then
			table.sort(item.npcs, SortByName)
			tinsert(groups, item)
		end
	end
	table.sort(groups, SortByName)

	local items = {}
	for _, group in ipairs(groups) do
		tinsert(items, group)
		if (search ~= "" or not collapsedGroups[group.group]) then
			for _, npc in ipairs(group.npcs) do
				tinsert(items, npc)
			end
		end
	end
	return items
end

local function GetZonesText(npcID)
	local zones = RSCustomNpcs.GetEditInfo(npcID).zones
	local numZones = RSUtils.GetTableLength(zones)
	if (numZones == 0) then
		return "|cffff9933"..AL["DESIGNER_CNPC_NO_ZONES"].."|r"
	elseif (numZones == 1) then
		return RSCustomNpcList.GetZoneName((next(zones)))
	end
	return string.format(AL["DESIGNER_CNPC_ZONES"], numZones)
end

local function CreateRowButton(row, template, x, onClick, GetTooltip)
	local button = CreateFrame("Button", nil, row, template)
	button:SetSize(18, 18)
	button:SetPoint("RIGHT", row, "RIGHT", x, 0)
	button:SetScript("OnClick", function() onClick(row.item) end)
	button:SetScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:SetText(GetTooltip(row.item))
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return button
end

-- onSelect(item), onExport(item) and onDelete(item): item.npcID or item.group
function RSCustomNpcList.Create(parent, searchBox, onSelect, onExport, onDelete)
	local list

	local function CreateRow(row)
		row.Selected = row:CreateTexture(nil, "BORDER")
		row.Selected:SetAllPoints(row)
		row.Selected:SetColorTexture(0.47, 0.75, 1, 0.235)
		row.Highlight = row:CreateTexture(nil, "HIGHLIGHT")
		row.Highlight:SetAllPoints(row)
		row.Highlight:SetColorTexture(1, 1, 1, 0.08)

		row.Toggle = CreateFrame("Button", nil, row)
		row.Toggle:SetSize(16, 16)
		row.Toggle:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.Toggle:SetScript("OnClick", function()
			collapsedGroups[row.item.group] = not collapsedGroups[row.item.group] or nil
			list:Refresh()
		end)
		row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.Name:SetPoint("LEFT", row, "LEFT", 30, 0)
		row.Name:SetPoint("RIGHT", row, "RIGHT", -240, 0)
		row.Name:SetJustifyH("LEFT")
		row.Name:SetWordWrap(false)
		row.Info = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.Info:SetPoint("RIGHT", row, "RIGHT", -52, 0)
		row.Info:SetWidth(180)
		row.Info:SetJustifyH("RIGHT")
		row.Info:SetWordWrap(false)

		row.Delete = CreateRowButton(row, "UIPanelCloseButtonNoScripts", -4, onDelete, function(item)
			return item.group and AL["CUSTOM_NPC_GROUP_DELETE"] or AL["CUSTOM_NPC_DELETE_NPC"]
		end)
		row.Export = CreateRowButton(row, nil, -26, onExport, function(item)
			return item.group and AL["CUSTOM_NPC_EXPORT_GROUP"] or AL["CUSTOM_NPC_EXPORT_NPC"]
		end)
		row.Export:SetNormalTexture(RSButtonStyles.MENU_ICONS_ATLAS.file)
		row.Export:GetNormalTexture():SetTexCoord(RSButtonStyles.GetAtlasCoords(RSButtonStyles.MENU_ICONS_ATLAS, EXPORT_ICON_INDEX))

		row:EnableMouse(true)
		row:SetScript("OnMouseDown", function() onSelect(row.item) end)
	end

	local function UpdateRow(row, item)
		row.item = item
		row.Selected:SetShown(item.npcID == list.selectedNpcID and item.group == list.selectedGroup)
		row.Toggle:SetShown(item.group ~= nil and #item.npcs > 0 and searchBox:GetText() == "")
		row.Export:SetShown(item.isExportable)
		if (item.group) then
			row.Toggle:SetNormalTexture(collapsedGroups[item.group] and [[Interface\Buttons\UI-PlusButton-Up]] or [[Interface\Buttons\UI-MinusButton-Up]])
			row.Name:SetText("|cffffd100"..item.name.."|r")
			row.Info:SetText(#item.npcs)
		else
			row.Name:SetText(string.format("   %s  |cff909090%s|r", item.name, item.npcID))
			row.Info:SetText(GetZonesText(item.npcID))
		end
	end

	list = RSScrollList.Create(parent, ROW_HEIGHT, function() return GetItems(searchBox:GetText()) end, CreateRow, UpdateRow)

	-- Shows the NPC even if its group is collapsed
	function list:Select(npcID, group)
		self.selectedNpcID, self.selectedGroup = npcID, group
		if (npcID) then
			collapsedGroups[RSCustomNpcs.GetEditInfo(npcID).group] = nil
		end
		self:Refresh()
	end
	return list
end
