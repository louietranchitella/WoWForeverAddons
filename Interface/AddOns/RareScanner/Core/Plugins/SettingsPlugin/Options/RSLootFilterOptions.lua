-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local LibDialog = LibStub("LibDialog-1.0RS")

-- RareScanner database libraries
local RSCollectionsDB = private.ImportLib("RareScannerCollectionsDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSScrollList = private.ImportLib("RareScannerScrollList")
local RSUtils = private.ImportLib("RareScannerUtils")

---============================================================================
-- Explorer
---============================================================================

local CUSTOM_ITEMS_ORDER = 10

local function GetExplorerOptions()
	local args = {
		filter_explorer_desc = {
			order = 0,
			type = "description",
			name = AL["LOOT_EXPLORER_FILTER_LONG_DESC"],
		},
		filter_explorer = {
			order = 1,
			type = "toggle",
			name = AL["LOOT_EXPLORER_FILTER"],
			desc = AL["LOOT_EXPLORER_FILTER_DESC"],
			get = function() return RSConfigDB.IsFilteringByExplorerResults() end,
			set = function(_, value)
				if (value and RSUtils.GetTableLength(RSCollectionsDB.GetAllEntitiesCollectionsLoot()) == 0) then
					LibDialog:Spawn(RSConstants.EXPLORER_SCAN_NOT_DONE)
				else
					RSConfigDB.SetFilteringByExplorerResults(value)
				end
			end,
			width = "full",
		},
		show_mounts = {
			order = 2,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_MOUNTS"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_MOUNTS_DESC"],
			get = function() return RSConfigDB.IsShowingMissingMounts() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingMounts(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
		},
		show_pets = {
			order = 3,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_PETS"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_PETS_DESC"],
			get = function() return RSConfigDB.IsShowingMissingPets() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingPets(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
		},
		show_toys = {
			order = 4,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_TOYS"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_TOYS_DESC"],
			get = function() return RSConfigDB.IsShowingMissingToys() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingToys(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
		},
		show_appearances = {
			order = 5,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_APPEARANCES"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_APPEARANCES_DESC"],
			get = function() return RSConfigDB.IsShowingMissingAppearances() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingAppearances(value)
				if (not value) then
					RSConfigDB.SetShowingMissingClassAppearances(value)
				end
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
		},
		show_class_appearances = {
			order = 6,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_CLASS_APPEARANCES"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_CLASS_APPEARANCES_DESC"],
			get = function() return RSConfigDB.IsShowingMissingClassAppearances() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingClassAppearances(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults() or not RSConfigDB.IsShowingMissingAppearances()) end,
		},
		show_decor = {
			order = 7,
			type = "toggle",
			name = AL["LOOT_EXPLORER_SHOW_MISSING_DECOR"],
			desc = AL["LOOT_EXPLORER_SHOW_MISSING_DECOR_DESC"],
			get = function() return RSConfigDB.IsShowingMissingDecors() end,
			set = function(_, value)
				RSConfigDB.SetShowingMissingDecors(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
		},
		open_explorer = {
			order = 100,
			name = AL["LOOT_EXPLORER_OPEN"],
			desc = AL["LOOT_EXPLORER_OPEN"],
			type = "execute",
			func = function()
				RSSettingsFrame:Hide()
				RSExplorerFrame:Show()
			end,
			width = "normal",
		},
	}

	local order = CUSTOM_ITEMS_ORDER
	for groupKey, groupName in pairs(RSCollectionsDB.GetItemGroups()) do
		if (RSCollectionsDB.HasGroupItems(groupKey)) then
			args["custom_"..groupKey] = {
				order = order,
				type = "toggle",
				name = string.format(AL["LOOT_EXPLORER_SHOW_MISSING_CUSTOM"], groupName),
				desc = string.format(AL["LOOT_EXPLORER_SHOW_MISSING_CUSTOM_DESC"], groupName),
				get = function() return RSConfigDB.IsShowingCustomItems(groupKey) end,
				set = function(_, value)
					RSConfigDB.SetShowingCustomItems(groupKey, value)
				end,
				width = "full",
				disabled = function() return (not RSConfigDB.IsFilteringByExplorerResults()) end,
			}
			order = order + 1
		end
	end
	return args
end

---============================================================================
-- Categories (the filter of the explorer replaces them)
---============================================================================

local mainClassID = 0
local isToggled = true

local function GetMainCategories()
	local categories = {}
	for classID, _ in pairs(private.ITEM_CLASSES) do
		categories[classID] = C_Item.GetItemClassInfo(classID)
	end
	return categories
end

local function GetSubcategories()
	local subcategories = {}
	for _, subClassID in ipairs(private.ITEM_CLASSES[mainClassID]) do
		subcategories[subClassID] = C_Item.GetItemSubClassInfo(mainClassID, subClassID)
	end
	return subcategories
end

local function AreCategoriesDisabled()
	return RSConfigDB.IsLootHidden() or RSConfigDB.IsFilteringByExplorerResults()
end

local function GetCategoryOptions()
	return {
		description = { order = 0, type = "description", name = AL["LOOT_CATEGORY_FILTERS_DESC"] },
		explorerNote = {
			order = 0.5,
			type = "description",
			name = string.format("|cffff9933"..AL["DESIGNER_LOOT_EXPLORER_NOTE"].."|r", AL["LOOT_EXPLORER_FILTER"]),
			hidden = function() return not RSConfigDB.IsFilteringByExplorerResults() end,
		},
		categories = {
			order = 1,
			type = "select",
			name = AL["LOOT_MAIN_CATEGORY"],
			values = GetMainCategories,
			get = function() return mainClassID end,
			set = function(_, value)
				mainClassID = value
			end,
			width = "full",
			disabled = AreCategoriesDisabled,
		},
		lootFiltersToogleAll = {
			order = 2,
			type = "execute",
			name = AL["TOGGLE_FILTERS"],
			desc = AL["TOGGLE_FILTERS_DESC"],
			func = function()
				isToggled = not isToggled
				for _, subClassID in ipairs(private.ITEM_CLASSES[mainClassID]) do
					RSConfigDB.SetLootFilterByCategory(mainClassID, subClassID, isToggled)
				end
			end,
			width = "full",
			disabled = AreCategoriesDisabled,
		},
		lootFilters = {
			order = 3,
			type = "multiselect",
			name = AL["LOOT_FILTER_SUBCATEGORY_LIST"],
			desc = AL["LOOT_FILTER_SUBCATEGORY_DESC"],
			values = GetSubcategories,
			get = function(_, key) return RSConfigDB.GetLootFilterByCategory(mainClassID, key) end,
			set = function(_, key, value)
				RSConfigDB.SetLootFilterByCategory(mainClassID, key, value)
			end,
			width = "full",
			disabled = AreCategoriesDisabled,
		},
	}
end

---============================================================================
-- Items filtered individually
---============================================================================

local ITEM_ROW_HEIGHT = 22

local requestedItems = {}

local function RefreshItems()
	local items = RSSettingsFrame.SectionPreview.Items
	if (items and items:IsVisible()) then
		items:Refresh()
	end
end

-- Items that aren't cached yet are added to the list when they are loaded
local function GetFilteredItems(search)
	local items = {}
	for itemID, _ in pairs(RSConfigDB.GetAllFilteredItems()) do
		local name, link, quality, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
		if (not name) then
			if (not requestedItems[itemID]) then
				requestedItems[itemID] = true
				Item:CreateFromItemID(itemID):ContinueOnItemLoad(RefreshItems)
			end
		elseif (search == "" or RSUtils.Contains(name, search)) then
			tinsert(items, { itemID = itemID, name = name, link = link, quality = quality, icon = icon })
		end
	end
	table.sort(items, function(a, b)
		if (a.name ~= b.name) then
			return a.name < b.name
		end
		return a.itemID < b.itemID
	end)
	return items
end

local function CreateItemRow(row)
	row.Icon = row:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(18, 18)
	row.Icon:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.Name:SetPoint("LEFT", row.Icon, "RIGHT", 8, 0)
	row.Name:SetPoint("RIGHT", row, "RIGHT", -32, 0)
	row.Name:SetJustifyH("LEFT")
	row.Name:SetWordWrap(false)

	row.Delete = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
	row.Delete:SetSize(18, 18)
	row.Delete:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.Delete:SetScript("OnClick", function()
		RSConfigDB.SetItemFiltered(row.itemID, false)
		RefreshItems()
	end)

	row:EnableMouse(true)
	row:SetScript("OnEnter", function()
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink(row.link)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function UpdateItemRow(row, item)
	local color = ITEM_QUALITY_COLORS[item.quality]
	row.itemID = item.itemID
	row.link = item.link
	row.Icon:SetTexture(item.icon)
	row.Name:SetText(item.name)
	row.Name:SetTextColor(color.r, color.g, color.b)
end

local function CreateItems(parent)
	local margin = RSSettingsSections.PREVIEW_MARGIN
	local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", parent, "TOPLEFT", margin, -margin - 4)
	title:SetText(AL["LOOT_INDIVIDUAL_FILTERS"])

	local search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
	search:SetSize(200, 20)
	search:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -margin, -margin)
	local note = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	note:SetPoint("TOPLEFT", parent, "TOPLEFT", margin, -margin - 30)
	note:SetPoint("RIGHT", parent, "RIGHT", -margin, 0)
	note:SetJustifyH("LEFT")
	note:SetText(AL["LOOT_INDIVIDUAL_FILTERS_DESC"])

	local items = RSScrollList.Create(parent, ITEM_ROW_HEIGHT, function() return GetFilteredItems(search:GetText()) end, CreateItemRow, UpdateItemRow)
	items:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -10)
	items:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -margin, margin)
	items:SetScript("OnSizeChanged", RefreshItems)
	search:HookScript("OnTextChanged", RefreshItems)

	items.Title = title
	items.Note = note
	items.Search = search
	items.Empty = items:CreateFontString(nil, "ARTWORK", "GameFontDisable")
	items.Empty:SetPoint("TOP", items, "TOP", 0, -40)
	items.Empty:SetText(AL["DESIGNER_LOOT_ITEMS_EMPTY"])
	local Refresh = items.Refresh
	function items:Refresh()
		Refresh(self)
		self.Empty:SetShown(not self.rows[1]:IsShown())
	end
	return items
end

---============================================================================
-- Other filters
---============================================================================

-- Same qualities with the color of each one (used by the dropdowns)
local function GetColoredItemQualities()
	local qualities = {}
	for quality, name in pairs(private.ITEM_QUALITY) do
		qualities[quality] = ITEM_QUALITY_COLORS[quality].color:WrapTextInColorCode(name)
	end

	return qualities
end

-- Drop chance inputs: empty means no limit, otherwise a number between 0 and 100 (dot or comma as decimal separator)
local CHANCE_PATTERN = "^%d*[%.,]?%d*$"

local function ParseChance(value)
	if (not value or value == "") then
		return nil
	end

	return tonumber((value:gsub(",", ".")))
end

local function GetChanceText(chance)
	return chance and tostring(chance) or ""
end

-- Returns true if valid, or the error message to show
local function ValidateChance(value, otherChance, isMin)
	if (value == "") then
		return true
	end

	local chance = ParseChance(value)
	if (not chance or chance < 0 or chance > 100) then
		return AL["LOOT_FILTER_CHANCE_RANGE_ERROR"]
	end

	if (otherChance) then
		if (isMin and chance > otherChance) then
			return AL["LOOT_FILTER_CHANCE_MIN_ERROR"]
		elseif (not isMin and chance < otherChance) then
			return AL["LOOT_FILTER_CHANCE_MAX_ERROR"]
		end
	end

	return true
end

local function GetOtherOptions()
	return {
		description = { order = 0, type = "description", name = AL["DESIGNER_LOOT_OTHER_NOTE"] },
		lootMinQuality = {
			order = 1,
			type = "select",
			name = AL["LOOT_MIN_QUALITY"],
			desc = AL["LOOT_MIN_QUALITY_DESC"],
			values = GetColoredItemQualities,
			get = function() return RSConfigDB.GetLootFilterMinQuality() end,
			set = function(_, value)
				RSConfigDB.SetLootFilterMinQuality(value)
			end,
			width = "full",
			disabled = RSConfigDB.IsLootHidden,
		},
		filterNotEquipableItems = {
			order = 2,
			type = "toggle",
			name = AL["LOOT_FILTER_NOT_EQUIPABLE"],
			desc = AL["LOOT_FILTER_NOT_EQUIPABLE_ITEMS_DESC"],
			get = function() return RSConfigDB.IsFilteringLootByNotEquipableItems() end,
			set = function(_, value)
				RSConfigDB.SetFilteringLootByNotEquipableItems(value)
			end,
			width = "full",
			disabled = RSConfigDB.IsLootHidden,
		},
		filterNotUsable = {
			order = 3,
			type = "toggle",
			name = AL["LOOT_FILTER_NOT_USABLE"],
			desc = AL["LOOT_FILTER_NOT_USABLE_DESC"],
			get = function() return RSConfigDB.IsFilteringLootByNotUsable() end,
			set = function(_, value)
				RSConfigDB.SetFilteringLootByNotUsable(value)
			end,
			width = "full",
			disabled = RSConfigDB.IsLootHidden,
		},
		filterMinChance = {
			order = 4,
			type = "input",
			name = AL["LOOT_FILTER_CHANCE_MIN"],
			desc = AL["LOOT_FILTER_CHANCE_DESC"],
			pattern = CHANCE_PATTERN,
			usage = AL["LOOT_FILTER_CHANCE_RANGE_ERROR"],
			validate = function(_, value) return ValidateChance(value, RSConfigDB.GetLootFilterMaxChance(), true) end,
			get = function() return GetChanceText(RSConfigDB.GetLootFilterMinChance()) end,
			set = function(_, value)
				RSConfigDB.SetLootFilterMinChance(ParseChance(value))
			end,
			disabled = RSConfigDB.IsLootHidden,
		},
		filterMaxChance = {
			order = 5,
			type = "input",
			name = AL["LOOT_FILTER_CHANCE_MAX"],
			desc = AL["LOOT_FILTER_CHANCE_DESC"],
			pattern = CHANCE_PATTERN,
			usage = AL["LOOT_FILTER_CHANCE_RANGE_ERROR"],
			validate = function(_, value) return ValidateChance(value, RSConfigDB.GetLootFilterMinChance(), false) end,
			get = function() return GetChanceText(RSConfigDB.GetLootFilterMaxChance()) end,
			set = function(_, value)
				RSConfigDB.SetLootFilterMaxChance(ParseChance(value))
			end,
			disabled = RSConfigDB.IsLootHidden,
		},
	}
end

local function GetResetOptions()
	return {
		description = { order = 1, type = "description", name = AL["LOOT_RESET_DESC"] },
		reset = {
			order = 2,
			name = AL["LOOT_RESET"],
			type = "execute",
			func = function()
				RSConfigDB.ResetLootFilters()
				RSLogger:PrintMessage(AL["LOOT_RESET_DONE"])
			end,
			width = "normal",
		},
	}
end

local function GetOptions()
	return {
		explorer = RSSettingsSections.Group(1, AL["LOOT_EXPLORER"], GetExplorerOptions()),
		categories = RSSettingsSections.Group(2, AL["LOOT_CATEGORY_FILTERS"], GetCategoryOptions()),
		others = RSSettingsSections.Group(3, AL["LOOT_OTHER_FILTERS"], GetOtherOptions()),
		reset = RSSettingsSections.Group(4, AL["LOOT_RESET"], GetResetOptions()),
	}
end

---============================================================================
-- List of the items filtered individually
---============================================================================

local function ShowPreview(preview)
	preview.Items = preview.Items or CreateItems(preview)
	preview.Items:Show()
	preview.Items.Title:Show()
	preview.Items.Note:Show()
	preview.Items.Search:Show()
	preview.Items:Refresh()
end

local function HidePreview(preview)
	preview.Items:Hide()
	preview.Items.Title:Hide()
	preview.Items.Note:Hide()
	preview.Items.Search:Hide()
end

local function OnOpen(preview)
	if (preview.Items) then
		preview.Items.Search:SetText("")
	end
end

local function OnMouseWheel(preview, delta)
	preview.Items.ScrollBar:ScrollStepInDirection(-delta)
end

RSSettingsSections.Add("lootFilters", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview, OnOpen = OnOpen, OnMouseWheel = OnMouseWheel })
