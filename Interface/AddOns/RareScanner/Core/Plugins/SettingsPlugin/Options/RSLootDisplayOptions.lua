-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSTooltipPreview = private.ImportLib("RareScannerTooltipPreview")

-- RareScanner service libraries
local RSLoot = private.ImportLib("RareScannerLoot")
local RSLootTooltip = private.ImportLib("RareScannerLootTooltip")

local ROW_HEIGHT = 22

local function GetOptions()
	return {
		note = { order = 0, type = "description", name = AL["DESIGNER_LOOT_ORDER_NOTE"] },
		lootOrder = {
			order = 1,
			type = "select",
			name = AL["LOOT_ORDER"],
			desc = AL["LOOT_ORDER_DESC"],
			values = {
				[RSConstants.LOOT_ORDER_UPGRADE] = AL["LOOT_ORDER_UPGRADE"],
				[RSConstants.LOOT_ORDER_QUALITY] = AL["LOOT_ORDER_QUALITY"],
				[RSConstants.LOOT_ORDER_DROP_CHANCE] = AL["LOOT_ORDER_DROP_CHANCE"],
			},
			get = function() return RSConfigDB.GetLootOrder() end,
			set = function(_, value)
				RSConfigDB.SetLootOrder(value)
			end,
			width = "full",
			disabled = RSConfigDB.IsLootHidden,
		},
		tooltips = RSSettingsSections.Group(2, AL["MAP_TOOLTIPS"], {
			commands = {
				order = 1,
				type = "toggle",
				name = AL["MAP_TOOLTIPS_COMMANDS"],
				desc = AL["MAP_TOOLTIPS_COMMANDS_DESC"],
				get = function() return RSConfigDB.IsShowingLootTooltipsCommands() end,
				set = function(_, value)
					RSConfigDB.SetShowingLootTooltipsCommands(value)
				end,
				width = "full",
				disabled = RSConfigDB.IsLootHidden,
			},
			dropChance = {
				order = 2,
				type = "toggle",
				name = AL["LOOT_TOOLTIPS_DROP_CHANCE"],
				desc = AL["LOOT_TOOLTIPS_DROP_CHANCE_DESC"],
				get = function() return RSConfigDB.IsShowingLootTooltipsDropChance() end,
				set = function(_, value)
					RSConfigDB.SetShowingLootTooltipsDropChance(value)
				end,
				width = "full",
				disabled = RSConfigDB.IsLootHidden,
			},
			canImogit = {
				order = 3,
				type = "toggle",
				name = AL["LOOT_TOOLTIPS_CANIMOGIT"],
				desc = AL["LOOT_TOOLTIPS_CANIMOGIT_DESC"],
				get = function() return RSConfigDB.IsShowingLootCanimogitTooltip() end,
				set = function(_, value)
					RSConfigDB.SetShowingLootCanimogitTooltip(value)
				end,
				width = "full",
				disabled = function() return not CanIMogIt or RSConfigDB.IsLootHidden() end,
			},
			tsm = {
				order = 4,
				type = "toggle",
				name = AL["LOOT_TOOLTIPS_TSM"],
				desc = AL["LOOT_TOOLTIPS_TSM_DESC"],
				get = function() return RSConfigDB.IsShowingLootTSMTooltip() end,
				set = function(_, value)
					RSConfigDB.SetShowingLootTSMTooltip(value)
				end,
				width = "full",
				disabled = function() return not TSM_API or not TSM_API.GetCustomPriceValue or RSConfigDB.IsLootHidden() end,
			},
		}),
	}
end

---============================================================================
-- Preview
---============================================================================

local function GetSortedLoot()
	local chances = RSNpcDB.GetNpcLootChance(RSConstants.PREVIEW_NPC_ID) or {}
	local items = {}
	for _, itemID in ipairs(RSNpcDB.GetNpcLoot(RSConstants.PREVIEW_NPC_ID) or {}) do
		local link, quality, _, icon, classID, subClassID = RSGeneralDB.GetItemInfo(itemID)
		if (link) then
			tinsert(items, {
				itemID = itemID, link = link, quality = quality, icon = icon, classID = classID, subClassID = subClassID,
				chance = tonumber(chances[itemID]), isUpgrade = itemID == RSConstants.PREVIEW_UPGRADE_ITEM_ID,
			})
		end
	end
	table.sort(items, function(a, b)
		return RSLoot.CompareItems(chances, a.itemID, a.quality, a.isUpgrade, b.itemID, b.quality, b.isUpgrade)
	end)
	return items
end

local function CreateRow(list, index)
	local row = CreateFrame("Frame", nil, list)
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
	row:SetPoint("RIGHT", list, "RIGHT", 0, 0)
	row.Background = row:CreateTexture(nil, "BACKGROUND")
	row.Background:SetAllPoints(row)
	row.Background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.06 or 0.02)
	row.Icon = row:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(18, 18)
	row.Icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.Name:SetPoint("LEFT", row.Icon, "RIGHT", 8, 0)
	row.Upgrade = row:CreateTexture(nil, "ARTWORK")
	row.Upgrade:SetAtlas("bags-greenarrow")
	row.Upgrade:SetSize(14, 16)
	row.Upgrade:SetPoint("LEFT", row.Name, "RIGHT", 6, 0)
	row.Chance = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.Chance:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	return row
end

local function CreateLootList(parent)
	local list = CreateFrame("Frame", nil, parent)
	list:SetPoint("TOPLEFT", parent, "TOPLEFT", RSSettingsSections.PREVIEW_MARGIN, -RSSettingsSections.PREVIEW_MARGIN)
	list:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -RSSettingsSections.PREVIEW_MARGIN, -RSSettingsSections.PREVIEW_MARGIN)
	list.rows = {}
	list.Tooltip = CreateFrame("GameTooltip", "RSSettingsLootTooltip", list, "GameTooltipTemplate")
	return list
end

local function ShowTooltip(list, item)
	local tooltip = list.Tooltip
	tooltip:SetOwner(list, "ANCHOR_NONE")
	tooltip:ClearAllPoints()
	tooltip:SetPoint("TOP", list, "BOTTOM", 0, -RSSettingsSections.PREVIEW_MARGIN)
	tooltip:SetHyperlink(item.link)
	RSLootTooltip.AddRareScannerInformation(tooltip, item.link, item.itemID, item.classID, item.subClassID, item.chance, true)
	tooltip:Show()
end

local function ShowPreview(preview)
	preview.LootList = preview.LootList or CreateLootList(preview)
	RSTooltipPreview.LoadItems(preview)

	local list = preview.LootList
	local items = GetSortedLoot()
	list:SetHeight(math.max(#items, 1) * ROW_HEIGHT)
	list:Show()
	list.Tooltip:Hide()
	for i = 1, math.max(#items, #list.rows) do
		local row, item = list.rows[i] or CreateRow(list, i), items[i]
		list.rows[i] = row
		row:SetShown(item ~= nil)
		if (item) then
			local color = ITEM_QUALITY_COLORS[item.quality]
			row.Icon:SetTexture(item.icon)
			row.Name:SetText(C_Item.GetItemNameByID(item.itemID) or "")
			row.Name:SetTextColor(color.r, color.g, color.b)
			row.Upgrade:SetShown(item.isUpgrade)
			row.Chance:SetText(item.chance and item.chance.."%" or "")
			if (item.itemID == RSConstants.PREVIEW_ITEM_ID) then
				ShowTooltip(list, item)
			end
		end
	end
end

local function HidePreview(preview)
	preview.LootList.Tooltip:Hide()
	preview.LootList:Hide()
end

RSSettingsSections.Add("lootDisplay", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
