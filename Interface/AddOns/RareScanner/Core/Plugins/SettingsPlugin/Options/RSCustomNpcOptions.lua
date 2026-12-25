-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local LibDialog = LibStub("LibDialog-1.0RS")

-- RareScanner database libraries
local RSMapDB = private.ImportLib("RareScannerMapDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSCustomNpcList = private.ImportLib("RareScannerCustomNpcList")
local RSTextEditor = private.ImportLib("RareScannerTextEditor")
local RSOptionsPanel = private.ImportLib("RareScannerOptionsPanel")

-- RareScanner service libraries
local RSCustomNpcs = private.ImportLib("RareScannerCustomNpcs")

local SECTION = "customNpcs"
local EDITOR_APP_NAME = "RareScanner Custom NPC"
local MAX_GROUP_LENGTH = 20
local NPC_EDITOR_HEIGHT, GROUP_EDITOR_HEIGHT = 330, 100

-- NPC or group that is being edited
local selectedNpcID, selectedGroup
-- Shown instead of the list
local exportText

-- List of NPCs, and the panel under it to edit the selected one
local listPanel

-- Values of the forms
local newNpcGroup
local message = ""
local searchedNpcID
local continentID, zoneID

local function Select(npcID, group)
	selectedNpcID, selectedGroup = npcID, group
	continentID, zoneID = nil, nil
	message = ""
	if (listPanel) then
		listPanel.Editor.Scroll:SetVerticalScroll(0)
	end
	exportText = nil
	RSSettingsFrame:RefreshSection(SECTION)
end

local function Export(text)
	exportText = text
	RSSettingsFrame:RefreshSection(SECTION)
end

-- The options of the editor refresh themselves
local function RefreshList()
	listPanel.List:Refresh()
end

local function SaveNpc(npcID, info)
	RSCustomNpcs.SaveCustomNpc(npcID, info)
	RefreshList()
end

local function GetError(text)
	return "|cffff6666"..text.."|r"
end

---============================================================================
-- New NPC
---============================================================================

local function GetNewNpcGroup()
	if (not newNpcGroup or not RSCustomNpcs.GetGroups()[newNpcGroup]) then
		newNpcGroup = next(RSCustomNpcs.GetGroups())
	end
	return newNpcGroup
end

-- The server may need some seconds to return the NPC, and it never answers if it doesn't exist
local function AddNpc(npcID)
	if (RSCustomNpcs.GetEditInfo(npcID)) then
		Select(npcID)
		return
	elseif (RSNpcDB.GetInternalNpcInfo(npcID)) then
		message = GetError(AL["CUSTOM_NPC_ADD_NPC_EXISTS_RS"])
		return
	end

	local previousNpcID, previousGroup = selectedNpcID, selectedGroup
	searchedNpcID = npcID
	message = string.format(AL["DESIGNER_CNPC_SEARCHING"], npcID)
	RSCustomNpcs.FindNpcName(npcID, function(name)
		-- Another one was searched after this one
		if (searchedNpcID ~= npcID) then
			return
		end

		searchedNpcID = nil
		if (name) then
			RSCustomNpcs.AddCustomNpc(npcID, GetNewNpcGroup())
			-- The player may be doing something else since then
			if (not exportText and selectedNpcID == previousNpcID and selectedGroup == previousGroup) then
				Select(npcID)
			else
				message = ""
				RSSettingsFrame:RefreshSection(SECTION)
			end
		else
			message = GetError(string.format(AL["DESIGNER_CNPC_NOT_FOUND"], npcID, RSCustomNpcs.NAME_TIMEOUT))
			RSSettingsFrame:RefreshSection(SECTION)
		end
	end)
end

local function ValidateGroupName(_, value)
	return strlen(strtrim(value or "")) <= MAX_GROUP_LENGTH or AL["CUSTOM_NPC_VALIDATION_GROUP"]
end

local function GetNewNpcOptions()
	return {
		group = {
			order = 1,
			type = "select",
			name = AL["CUSTOM_NPC_GROUP"],
			desc = AL["CUSTOM_NPC_GROUP_DESC"],
			values = RSCustomNpcs.GetGroups,
			get = GetNewNpcGroup,
			set = function(_, value)
				newNpcGroup = value
			end,
			width = "relative",
			relWidth = 0.5,
		},
		npcID = {
			order = 2,
			type = "input",
			name = AL["CUSTOM_NPC_ADD_NPC"],
			desc = AL["CUSTOM_NPC_ADD_NPC_DESC"],
			get = function() return searchedNpcID and tostring(searchedNpcID) or "" end,
			set = function(_, value)
				AddNpc(tonumber(value))
			end,
			validate = function(_, value)
				return string.match(value, "^%s*%d+%s*$") ~= nil or AL["CUSTOM_NPC_VALIDATION_NUMBER"]
			end,
			width = "relative",
			relWidth = 0.5,
		},
		message = {
			order = 3,
			type = "description",
			name = function() return message end,
			hidden = function() return message == "" end,
		},
	}
end

local function GetNewGroupOptions()
	return {
		name = {
			order = 1,
			type = "input",
			name = AL["CUSTOM_NPC_GROUP_NAME"],
			desc = AL["CUSTOM_NPC_GROUP_ADD_DESC"],
			get = function() return "" end,
			set = function(_, value)
				value = strtrim(value)
				if (value ~= "") then
					newNpcGroup = RSCustomNpcs.AddGroup(value)
					Select(nil, newNpcGroup)
				end
			end,
			validate = ValidateGroupName,
			width = "full",
		},
	}
end

---============================================================================
-- Group
---============================================================================

local function GetGroupOptions(group)
	return {
		name = {
			order = 1,
			type = "input",
			name = AL["CUSTOM_NPC_GROUP_NAME"],
			desc = AL["CUSTOM_NPC_GROUP_NAME_DESC"],
			get = function() return RSNpcDB.GetCustomNpcGroupByKey(group) end,
			set = function(_, value)
				value = strtrim(value)
				if (value ~= "") then
					RSNpcDB.SetCustomNpcGroupByKey(group, value)
					RefreshList()
					RSSettingsFrame:RefreshOptions()
				end
			end,
			validate = ValidateGroupName,
			width = "full",
		},
	}
end

---============================================================================
-- NPC
---============================================================================

local function GetNpcOptions(npcID, info)
	return {
		group = {
			order = 1,
			type = "select",
			name = AL["CUSTOM_NPC_GROUP"],
			desc = AL["CUSTOM_NPC_GROUP_DESC"],
			values = RSCustomNpcs.GetGroups,
			get = function() return info.group end,
			set = function(_, value)
				info.group = value
				SaveNpc(npcID, info)
			end,
			width = "full",
		},
	}
end

local function GetExtraOptions(npcID, info)
	return {
		displayID = {
			order = 1,
			type = "input",
			name = AL["CUSTOM_NPC_DISPLAY_ID"],
			desc = AL["CUSTOM_NPC_DISPLAY_ID_DESC"],
			get = function() return info.displayID end,
			set = function(_, value)
				value = strtrim(value)
				info.displayID = value ~= "" and value or nil
				SaveNpc(npcID, info)
			end,
			validate = function(_, value)
				return string.match(value, "^%s*%d*%s*$") ~= nil or AL["CUSTOM_NPC_VALIDATION_NUMBER"]
			end,
			width = "relative",
			relWidth = 0.35,
		},
		loot = {
			order = 2,
			type = "input",
			name = AL["CUSTOM_NPC_LOOT"],
			desc = AL["CUSTOM_NPC_LOOT_DESC"],
			get = function() return info.loot end,
			set = function(_, value)
				info.loot = strtrim(value)
				SaveNpc(npcID, info)
			end,
			validate = function(_, value)
				return string.match(strtrim(value), "[^0-9,]") == nil or string.format(AL["CUSTOM_NPC_VALIDATION_CHAR"], "0123456789,")
			end,
			width = "relative",
			relWidth = 0.64,
		},
	}
end

local function GetContinents()
	local continents = { [RSConstants.ALL_ZONES_CUSTOM_NPC] = AL["ALL_ZONES"] }
	for mapID, continent in pairs(RSMapDB.GetContinents()) do
		if (continent.zonefilter) then
			continents[mapID] = continent.id and RSMapDB.GetMapName(mapID) or AL["ZONES_CONTINENT_LIST"][mapID]
		end
	end
	return continents
end

local function GetZones()
	if (continentID == RSConstants.ALL_ZONES_CUSTOM_NPC) then
		return { [RSConstants.ALL_ZONES_CUSTOM_NPC] = AL["ALL_ZONES"] }
	end

	local zones = {}
	local continent = RSMapDB.GetContinents()[continentID]
	for _, mapID in ipairs(continent and continent.zones or {}) do
		zones[mapID] = RSMapDB.GetMapName(mapID)
	end
	return zones
end

local function GetSorting(getValues)
	return function()
		return RSUtils.GetSortedKeysByValue(getValues(), function(a, b) return a < b end)
	end
end

local function GetNewZoneOptions(npcID, info)
	continentID = continentID or RSConstants.CURRENT_MAP_ID
	return {
		note = {
			order = 0,
			type = "description",
			name = "|cffff9933"..AL["CUSTOM_NPC_INFO"].."|r",
			hidden = function() return next(info.zones) ~= nil end,
		},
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
				zoneID = value == RSConstants.ALL_ZONES_CUSTOM_NPC and value or nil
			end,
			width = "relative",
			relWidth = 0.35,
		},
		zone = {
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
			relWidth = 0.35,
		},
		add = {
			order = 3,
			type = "execute",
			name = AL["CUSTOM_NPC_ADD_ZONE"],
			desc = AL["CUSTOM_NPC_ADD_ZONE_DESC"],
			func = function()
				info.zones[zoneID] = true
				SaveNpc(npcID, info)
				RefreshList()
			end,
			width = "relative",
			relWidth = 0.28,
			disabled = function() return not zoneID or info.zones[zoneID] ~= nil end,
		},
	}
end

local function ValidateCoordinates(_, value)
	value = strtrim(value or "")
	if (string.match(value, "[^0-9,%-]")) then
		return string.format(AL["CUSTOM_NPC_VALIDATION_CHAR"], "0123456789-,")
	end
	for coordinates in string.gmatch(value, "([^,]+)") do
		local x, y = strsplit("-", coordinates, 2)
		if (not tonumber(x) or not tonumber(y)) then
			return string.format(AL["CUSTOM_NPC_VALIDATION_COORD"], coordinates)
		end
	end
	return true
end

local function GetZoneOptions(npcID, info, mapID)
	return {
		coordinates = {
			order = 1,
			type = "input",
			name = AL["CUSTOM_NPC_COORDINATES"],
			desc = AL["CUSTOM_NPC_COORDINATES_DESC"],
			get = function() return info.coordinates[mapID] end,
			set = function(_, value)
				info.coordinates[mapID] = strtrim(value)
				SaveNpc(npcID, info)
			end,
			validate = ValidateCoordinates,
			width = "relative",
			relWidth = 0.7,
			hidden = mapID == RSConstants.ALL_ZONES_CUSTOM_NPC,
		},
		delete = {
			order = 2,
			type = "execute",
			name = AL["CUSTOM_NPC_DELETE_ZONE"],
			desc = AL["CUSTOM_NPC_DELETE_ZONE_DESC"],
			confirm = true,
			confirmText = AL["CUSTOM_NPC_DELETE_ZONE_CONFIRM"],
			func = function()
				RSCustomNpcs.DeleteZone(npcID, mapID)
				RefreshList()
			end,
			width = "relative",
			relWidth = 0.28,
		},
	}
end

---============================================================================
-- Options
---============================================================================

local function GetOptions()
	if (exportText) then
		return { help = { order = 1, type = "description", name = string.format(AL["DESIGNER_CNPC_EXPORT_HELP"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_CUSTOMNPCS"], AL["DESIGNER_SECTION_CUSTOMNPCSIMPORT"] })), arg = "customNpcsImport" } }
	end

	local options = {
		info = { order = 0, type = "description", name = AL["CUSTOM_NPC_TEXT"] },
		newGroup = RSSettingsSections.Group(1, AL["CUSTOM_NPC_GROUP_ADD"], GetNewGroupOptions()),
		newNpc = RSSettingsSections.Group(2, AL["DESIGNER_CNPC_ADD"], GetNewNpcOptions()),
	}
	return options
end

local function GetEditorOptions()
	local npcInfo = selectedNpcID and RSCustomNpcs.GetEditInfo(selectedNpcID)
	if (npcInfo) then
		local options = GetNpcOptions(selectedNpcID, npcInfo)
		options.newZone = RSSettingsSections.Group(4, AL["CUSTOM_NPC_FIND_ZONES"], GetNewZoneOptions(selectedNpcID, npcInfo))
		options.extra = RSSettingsSections.Group(6, AL["CUSTOM_NPC_EXTRA_INFO"], GetExtraOptions(selectedNpcID, npcInfo))
		for mapID, _ in pairs(npcInfo.zones) do
			options["zone"..mapID] = RSSettingsSections.Group(5, RSCustomNpcList.GetZoneName(mapID), GetZoneOptions(selectedNpcID, npcInfo, mapID))
		end
		return { npc = RSSettingsSections.Group(1, RSCustomNpcList.GetNpcName(selectedNpcID), options) }
	elseif (selectedGroup) then
		return { group = RSSettingsSections.Group(1, RSNpcDB.GetCustomNpcGroupByKey(selectedGroup), GetGroupOptions(selectedGroup)) }
	end
	return {}
end

---============================================================================
-- List of NPCs
---============================================================================

local function ExportItem(item)
	Export(item.group and RSCustomNpcs.ExportCustomGroup(item.group) or RSCustomNpcs.ExportCustomNpc(item.npcID))
end

local function DeleteItem(item)
	LibDialog:Spawn(RSConstants.CONFIRMATION_DIALOG, {
		text = string.format(item.group and AL["CUSTOM_NPC_GROUP_DELETE_CONFIRM"] or AL["CUSTOM_NPC_DELETE_NPC_CONFIRM"], item.name),
		callback = function()
			if (item.group) then
				RSCustomNpcs.DeleteGroup(item.group)
			else
				RSCustomNpcs.DeleteCustomNpc(item.npcID)
			end
			RSSettingsFrame:RefreshSection(SECTION)
		end,
	})
end

local function CreateListPanel(parent)
	local margin = RSSettingsSections.PREVIEW_MARGIN
	local panel = CreateFrame("Frame", nil, parent)
	panel:SetAllPoints(parent)

	panel.Search = CreateFrame("EditBox", nil, panel, "SearchBoxTemplate")
	panel.Search:SetSize(200, 20)
	panel.Search:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -margin, -margin)
	panel.Help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	panel.Help:SetPoint("TOPLEFT", panel, "TOPLEFT", margin, -margin)
	panel.Help:SetPoint("RIGHT", panel.Search, "LEFT", -16, 0)
	panel.Help:SetHeight(20)
	panel.Help:SetJustifyH("LEFT")
	panel.Help:SetText(AL["DESIGNER_CNPC_LIST_HELP"])

	panel.Editor = RSOptionsPanel.Create(panel, EDITOR_APP_NAME, GetEditorOptions)
	panel.Editor:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, 0)
	panel.Editor:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)

	-- A second click removes the selection
	panel.List = RSCustomNpcList.Create(panel, panel.Search, function(item)
		if (item.npcID == selectedNpcID and item.group == selectedGroup) then
			Select()
		else
			Select(item.npcID, item.group)
		end
	end, ExportItem, DeleteItem)
	panel.List:SetPoint("TOPLEFT", panel, "TOPLEFT", margin, -margin - 32)
	panel.List:SetScript("OnSizeChanged", function(list) list:Refresh() end)
	panel.Search:HookScript("OnTextChanged", function() panel.List:Refresh() end)
	return panel
end

-- The editor is only shown when there is something selected, and the list uses the rest of the height
local function RefreshEditor()
	local margin = RSSettingsSections.PREVIEW_MARGIN
	local editor = listPanel.Editor
	local height = selectedNpcID and NPC_EDITOR_HEIGHT or selectedGroup and GROUP_EDITOR_HEIGHT or 0
	editor:SetShown(height > 0)
	listPanel.List:SetPoint("BOTTOMRIGHT", listPanel, "BOTTOMRIGHT", -margin, height + margin)
	if (height > 0) then
		editor:SetHeight(height)
		editor:Refresh()
	end
end

local function CreateExportPanel(parent)
	local panel = RSTextEditor.CreatePanel(parent)
	panel.Back = panel:AddButton(AL["DESIGNER_CNPC_BACK"], function()
		exportText = nil
		RSSettingsFrame:RefreshSection(SECTION)
	end)
	return panel
end

local function ShowPreview(preview)
	if (not preview.CustomNpcs) then
		listPanel = CreateListPanel(preview)
		preview.CustomNpcs = { List = listPanel, Export = CreateExportPanel(preview) }
	end

	local exportPanel = preview.CustomNpcs.Export
	listPanel:SetShown(not exportText)
	exportPanel:SetShown(exportText ~= nil)
	if (exportText) then
		exportPanel.Editor:ShowFullText(exportText, true)
		return
	end

	if (selectedNpcID and not RSCustomNpcs.GetEditInfo(selectedNpcID)) then
		selectedNpcID = nil
	end
	if (selectedGroup and not RSNpcDB.GetCustomNpcGroupByKey(selectedGroup)) then
		selectedGroup = nil
	end
	RefreshEditor()
	listPanel.List:Select(selectedNpcID, selectedGroup)
end

local function HidePreview(preview)
	preview.CustomNpcs.List:Hide()
	preview.CustomNpcs.Export:Hide()
end

local function OnOpen()
	exportText = nil
end

local function OnMouseWheel(preview, delta)
	if (not exportText) then
		listPanel.List.ScrollBar:ScrollStepInDirection(-delta)
	end
end

RSSettingsSections.Add(SECTION, { searchText = AL["CUSTOM_NPCS"], GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview, OnOpen = OnOpen, OnMouseWheel = OnMouseWheel })
