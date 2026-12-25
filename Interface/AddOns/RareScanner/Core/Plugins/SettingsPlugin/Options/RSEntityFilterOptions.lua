-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSEntityFilterOptions = private.NewLib("RareScannerEntityFilterOptions")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSMapDB = private.ImportLib("RareScannerMapDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSScrollList = private.ImportLib("RareScannerScrollList")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

local ROW_HEIGHT = 26
local MIN_CONTINENT_SEARCH = 3
local NOTE_MARGIN = 10
local NOTE_BACKDROP = {
	bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	tile = true, tileSize = 16, edgeSize = 16, insets = { left = 3, right = 3, top = 5, bottom = 3 },
}
local FILTER_TYPES = { RSConstants.ENTITY_FILTER_ALL, RSConstants.ENTITY_FILTER_WORLDMAP, RSConstants.ENTITY_FILTER_ALERTS }
local FILTER_TYPE_NAMES = {
	[RSConstants.ENTITY_FILTER_ALL] = AL["FILTER_TYPE_ALL"],
	[RSConstants.ENTITY_FILTER_WORLDMAP] = AL["FILTER_TYPE_WORLDMAP"],
	[RSConstants.ENTITY_FILTER_ALERTS] = AL["FILTER_TYPE_ALERTS"],
}

local function GetContinents()
	local continents = {}
	for mapID, continent in pairs(RSMapDB.GetContinents()) do
		if (continent.zonefilter) then
			continents[mapID] = continent.id and RSMapDB.GetMapName(mapID) or AL["ZONES_CONTINENT_LIST"][mapID]
		end
	end
	return continents
end

local function GetSorting(getValues)
	return function()
		return RSUtils.GetSortedKeysByValue(getValues(), function(a, b) return a < b end)
	end
end

-- config: label, kind (the methods of RSConfigDB are Get<kind>Filtered, Set..., Delete... and Get/SetDefault<kind>Filter),
--   GetEntities(mapID) ({ [id] = name }) and isByZone (the entities of each zone, otherwise the ones of the continent)
function RSEntityFilterOptions.Add(key, config)
	local function Get(id) return RSConfigDB["Get"..config.kind.."Filtered"](id) end
	local function Set(id, filterType) RSConfigDB["Set"..config.kind.."Filtered"](id, filterType) end
	local function Delete(id) RSConfigDB["Delete"..config.kind.."Filtered"](id) end
	local function GetDefault() return RSConfigDB["GetDefault"..config.kind.."Filter"]() end

	local continentID, zoneID = RSConstants.CURRENT_MAP_ID, RSConstants.CURRENT_SUBMAP_ID
	-- The entities of each map, while the section is open
	local entitiesByMap = {}
	local panel

	local function GetEntities(mapID)
		entitiesByMap[mapID] = entitiesByMap[mapID] or config.GetEntities(mapID) or {}
		return entitiesByMap[mapID]
	end

	local function GetZones()
		local zones = {}
		local continent = RSMapDB.GetContinents()[continentID]
		for _, mapID in ipairs(continent and continent.zones or {}) do
			zones[mapID] = RSMapDB.GetMapName(mapID)
		end
		return zones
	end

	-- A short text searches in the zone, a longer one in the whole continent
	local function GetItems()
		local search = panel and string.lower(strtrim(panel.Search:GetText())) or ""
		local mapIDs = { continentID }
		if (config.isByZone) then
			mapIDs = #search < MIN_CONTINENT_SEARCH and { zoneID } or (RSMapDB.GetContinents()[continentID] or {}).zones or {}
		end

		local items, found = {}, {}
		for _, mapID in ipairs(mapIDs) do
			for id, name in pairs(GetEntities(mapID)) do
				if (not found[id] and (search == "" or string.find(string.lower(name), search, 1, true))) then
					found[id] = true
					tinsert(items, { id = id, name = name })
				end
			end
		end
		table.sort(items, function(a, b) return a.name < b.name end)
		return items
	end

	local function OnFilterChanged()
		RSMinimap.RefreshAllData(true)
		panel.List:Refresh()
	end

	---============================================================================
	-- Options
	---============================================================================

	local function GetMapOptions()
		local options = {
			continent = {
				order = 1,
				type = "select",
				name = AL["FILTER_CONTINENT"],
				desc = AL["FILTER_CONTINENT_DESC"],
				values = GetContinents,
				sorting = GetSorting(GetContinents),
				get = function() return continentID end,
				set = function(_, value)
					continentID = value
					zoneID = GetSorting(GetZones)()[1]
				end,
				width = config.isByZone and "relative" or "full",
				relWidth = 0.49,
			},
			reset = {
				order = 3,
				type = "execute",
				name = AL["CLEAR_FILTERS_SEARCH"],
				desc = AL["CLEAR_FILTERS_SEARCH_DESC"],
				func = function()
					continentID, zoneID = RSConstants.CURRENT_MAP_ID, RSConstants.CURRENT_SUBMAP_ID
					panel.Search:SetText("")
					RSSettingsFrame:RefreshPreview()
				end,
			},
		}
		if (config.isByZone) then
			options.zone = {
				order = 2,
				type = "select",
				name = AL["FILTER_ZONE"],
				desc = AL["FILTER_ZONE_DESC"],
				values = GetZones,
				sorting = GetSorting(GetZones),
				get = function() return zoneID end,
				set = function(_, value)
					zoneID = value
				end,
				width = "relative",
				relWidth = 0.49,
			}
		end
		return options
	end

	local function GetListOptions()
		local function FilterList(isFiltered)
			for _, item in ipairs(panel.List.items) do
				if (not isFiltered) then
					Delete(item.id)
				elseif (Get(item.id) == nil) then
					Set(item.id)
				end
			end
			OnFilterChanged()
		end

		return {
			defaultFilter = {
				order = 1,
				type = "select",
				name = AL["FILTER_DEFAULT"],
				desc = string.format(AL["FILTER_DEFAULT_DESC"], AL["FILTERS_FILTER_ALL"]),
				values = FILTER_TYPE_NAMES,
				sorting = FILTER_TYPES,
				get = function() return GetDefault() end,
				set = function(_, value)
					RSConfigDB["SetDefault"..config.kind.."Filter"](value)
				end,
				width = "full",
			},
			filterAll = {
				order = 2,
				type = "execute",
				name = AL["FILTERS_FILTER_ALL"],
				desc = AL["FILTERS_FILTER_ALL_DESC"],
				func = function() FilterList(true) end,
				width = "relative",
				relWidth = 0.49,
			},
			unfilterAll = {
				order = 3,
				type = "execute",
				name = AL["FILTERS_UNFILTER_ALL"],
				desc = AL["FILTERS_UNFILTER_ALL_DESC"],
				func = function() FilterList(false) end,
				width = "relative",
				relWidth = 0.49,
			},
		}
	end

	local function GetOptions()
		return {
			map = RSSettingsSections.Group(1, AL["DESIGNER_FILTER_MAP"], GetMapOptions()),
			list = RSSettingsSections.Group(2, AL["DESIGNER_FILTER_LIST"], GetListOptions()),
		}
	end

	---============================================================================
	-- List
	---============================================================================

	local function CreateRow(row)
		row.Check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
		row.Check:SetSize(24, 24)
		row.Check:SetPoint("LEFT", row, "LEFT", 4, 0)
		row.Check:SetScript("OnClick", function(check)
			if (check:GetChecked()) then
				Delete(row.item.id)
			else
				Set(row.item.id)
			end
			OnFilterChanged()
		end)

		row.Type = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
		row.Type:SetWidth(200)
		row.Type:SetPoint("RIGHT", row, "RIGHT", -4, 0)
		-- The game creates the menu at once, before the row has an entity
		row.Type:SetupMenu(function(_, rootDescription)
			if (not row.item) then
				return
			end
			for _, filterType in ipairs(FILTER_TYPES) do
				rootDescription:CreateRadio(FILTER_TYPE_NAMES[filterType],
					function() return Get(row.item.id) == filterType end,
					function()
						Set(row.item.id, filterType)
						OnFilterChanged()
					end)
			end
		end)

		row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.Name:SetPoint("LEFT", row.Check, "RIGHT", 4, 0)
		row.Name:SetPoint("RIGHT", row.Type, "LEFT", -8, 0)
		row.Name:SetJustifyH("LEFT")
		row.Name:SetWordWrap(false)
	end

	-- The filtered ones are grey, with the type of filter
	local function UpdateRow(row, item)
		row.item = item
		local filterType = Get(item.id)
		row.Check:SetChecked(filterType == nil)
		row.Name:SetText(item.name)
		row.Name:SetTextColor(filterType and 0.55 or 1, filterType and 0.55 or 1, filterType and 0.55 or 1)
		row.Type:SetEnabled(filterType ~= nil)
		row.Type:SetDefaultText(FILTER_TYPE_NAMES[GetDefault()])
		row.Type:GenerateMenu()
	end

	local function CreatePanel(parent)
		local margin = RSSettingsSections.PREVIEW_MARGIN
		local newPanel = CreateFrame("Frame", nil, parent)
		newPanel:SetAllPoints(parent)

		-- The explanation of the list, in the same box as the notes of the options
		newPanel.Note = CreateFrame("Frame", nil, newPanel, "BackdropTemplate")
		newPanel.Note:SetPoint("TOPLEFT", newPanel, "TOPLEFT", margin, -margin)
		newPanel.Note:SetPoint("TOPRIGHT", newPanel, "TOPRIGHT", -margin, -margin)
		newPanel.Note:SetBackdrop(NOTE_BACKDROP)
		newPanel.Note:SetBackdropColor(0.1, 0.1, 0.1, 0.5)
		newPanel.Note:SetBackdropBorderColor(0.4, 0.4, 0.4)
		newPanel.Note.Text = newPanel.Note:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		newPanel.Note.Text:SetPoint("TOPLEFT", newPanel.Note, "TOPLEFT", NOTE_MARGIN, -NOTE_MARGIN)
		newPanel.Note.Text:SetPoint("TOPRIGHT", newPanel.Note, "TOPRIGHT", -NOTE_MARGIN, -NOTE_MARGIN)
		newPanel.Note.Text:SetJustifyH("LEFT")
		newPanel.Note.Text:SetText(string.format(AL["FILTER_DESC"], AL["FILTER_TYPE_ALL"], AL["FILTER_TYPE_WORLDMAP"], AL["FILTER_TYPE_ALERTS"]))
		newPanel.Note:SetScript("OnSizeChanged", function(note)
			note:SetHeight(note.Text:GetStringHeight() + NOTE_MARGIN * 2)
		end)

		newPanel.Search = CreateFrame("EditBox", nil, newPanel, "SearchBoxTemplate")
		newPanel.Search:SetSize(200, 20)
		newPanel.Search:SetPoint("TOPRIGHT", newPanel.Note, "BOTTOMRIGHT", 0, -10)
		newPanel.Help = newPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		newPanel.Help:SetPoint("TOPLEFT", newPanel.Note, "BOTTOMLEFT", 0, -10)
		newPanel.Help:SetPoint("RIGHT", newPanel.Search, "LEFT", -16, 0)
		newPanel.Help:SetHeight(20)
		newPanel.Help:SetJustifyH("LEFT")
		newPanel.Help:SetText(config.isByZone and string.format(AL["DESIGNER_FILTER_SEARCH_HELP"], MIN_CONTINENT_SEARCH) or "")

		newPanel.List = RSScrollList.Create(newPanel, ROW_HEIGHT, GetItems, CreateRow, UpdateRow)
		newPanel.List:SetPoint("TOPLEFT", newPanel.Help, "BOTTOMLEFT", 0, -12)
		newPanel.List:SetPoint("BOTTOMRIGHT", newPanel, "BOTTOMRIGHT", -margin, margin)
		newPanel.List:SetScript("OnSizeChanged", function(list) list:Refresh() end)
		newPanel.Search:HookScript("OnTextChanged", function() newPanel.List:Refresh() end)
		newPanel.Empty = newPanel.List:CreateFontString(nil, "ARTWORK", "GameFontDisable")
		newPanel.Empty:SetPoint("CENTER")
		newPanel.Empty:SetText(AL["DESIGNER_FILTER_EMPTY"])
		return newPanel
	end

	local function ShowPreview(preview)
		preview[key] = preview[key] or CreatePanel(preview)
		panel = preview[key]
		panel:Show()
		panel.Note:SetHeight(panel.Note.Text:GetStringHeight() + NOTE_MARGIN * 2)
		panel.List:Refresh()
		panel.Empty:SetShown(#panel.List.items == 0)
	end

	local function HidePreview(preview)
		preview[key]:Hide()
	end

	-- The names of the entities may be available now
	local function OnOpen(preview)
		wipe(entitiesByMap)
		if (preview[key]) then
			preview[key].Search:SetText("")
		end
	end

	local function OnMouseWheel(_, delta)
		panel.List.ScrollBar:ScrollStepInDirection(-delta)
	end

	RSSettingsSections.Add(key, { label = config.label, GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview, OnOpen = OnOpen, OnMouseWheel = OnMouseWheel })
end
