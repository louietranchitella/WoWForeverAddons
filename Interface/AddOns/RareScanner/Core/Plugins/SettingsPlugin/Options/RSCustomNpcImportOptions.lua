-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSMapDB = private.ImportLib("RareScannerMapDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSTextEditor = private.ImportLib("RareScannerTextEditor")

-- RareScanner service libraries
local RSCustomNpcs = private.ImportLib("RareScannerCustomNpcs")

local SECTION = "customNpcsImport"

-- Values of a line, in order. Each one has the same color in the explanations and in the examples
local FIELDS = { "ID", "ZONES", "LOOT", "MODEL", "GROUP" }
local FIELD_COLORS = { ID = "ffffd100", ZONES = "ff66ccff", LOOT = "ff66e666", MODEL = "ffff9966", GROUP = "ffcc99ff" }
local INFO_ICON = [[|TInterface\FriendsFrame\InformationIcon:14|t]]

local ERROR_SEPARATOR = "# |cff707070"..string.rep("-", 60).."|r"

local isImporting = false

local function Colour(field, text)
	return "|c"..FIELD_COLORS[field]..text.."|r"
end

---============================================================================
-- Help
---============================================================================

local function Description(order, text)
	return { order = order, type = "description", name = text }
end

local function GetFormatOptions()
	local names = {}
	for _, field in ipairs(FIELDS) do
		tinsert(names, Colour(field, AL["DESIGNER_CNPC_FIELD_"..field]))
	end
	return {
		text = Description(1, AL["DESIGNER_CNPC_FORMAT_HELP"].."\n"),
		format = { order = 2, type = "description", name = table.concat(names, "  ").."\n", fontSize = "medium" },
		skip = Description(3, AL["DESIGNER_CNPC_FORMAT_SKIP"]),
	}
end

-- Each value has a tooltip with all its details
local function GetFieldOptions()
	local options = { help = Description(0, AL["DESIGNER_CNPC_FIELDS_HELP"].."\n") }
	for i, field in ipairs(FIELDS) do
		options[field] = Description(i, INFO_ICON.." "..Colour(field, AL["DESIGNER_CNPC_FIELD_"..field])..": "..AL["DESIGNER_CNPC_FIELD_"..field.."_HELP"])
		options[field].desc = AL["DESIGNER_CNPC_FIELD_"..field.."_TOOLTIP"]
		options[field].dialogControl = "InteractiveLabel"
	end
	local mapID = C_Map.GetBestMapForUnit("player")
	if (mapID) then
		options.currentMap = Description(#FIELDS + 1, "\n"..string.format(AL["DESIGNER_CNPC_CURRENT_MAP"], RSMapDB.GetMapName(mapID) or "", Colour("ZONES", mapID)))
	end
	return options
end

local function GetExampleOptions()
	local mapID = RSConstants.PREVIEW_MAP_ID
	local id, loot, model = Colour("ID", "12345"), Colour("LOOT", "2041,2042"), Colour("MODEL", "678")
	local group = Colour("GROUP", AL["DESIGNER_CNPC_EXAMPLE_GROUP"])
	local examples = {
		{ "SIMPLE", id },
		{ "POINT", id.." "..Colour("ZONES", mapID..":0720-4780") },
		{ "LOOT", string.format("%s %s %s", id, Colour("ZONES", mapID..":0720-4780,8540-4180"), loot) },
		{ "SKIP", string.format("%s %s * * %s", id, Colour("ZONES", mapID), group) },
		{ "FULL", string.format("%s %s %s %s %s", id, Colour("ZONES", mapID..":0720-4780||1411:5010-3325"), loot, model, group) },
	}

	local options = {}
	for i, example in ipairs(examples) do
		options["help"..i] = Description(i * 2 - 1, (i > 1 and "\n" or "")..AL["DESIGNER_CNPC_EXAMPLE_"..example[1]])
		options["example"..i] = Description(i * 2, example[2])
		options["example"..i].dialogControl = "RSSettingsExample"
	end
	return options
end

local function GetOptions()
	return {
		format = RSSettingsSections.Group(1, AL["DESIGNER_CNPC_FORMAT"], GetFormatOptions()),
		fields = RSSettingsSections.Group(2, AL["DESIGNER_CNPC_FIELDS"], GetFieldOptions()),
		examples = RSSettingsSections.Group(3, AL["DESIGNER_CNPC_EXAMPLES"], GetExampleOptions()),
	}
end

---============================================================================
-- Text to import
---============================================================================

local function GetError(text)
	return "|cffff6666"..text.."|r"
end

-- Every line that failed with its errors under it. The errors and the separators are comments for the next import
local function GetErrorsText(errors)
	local blocks = {}
	for _, lineErrors in ipairs(errors) do
		local rows = { lineErrors.line }
		for _, message in ipairs(lineErrors.messages) do
			tinsert(rows, "# "..GetError(message))
		end
		tinsert(blocks, table.concat(rows, "\n"))
	end
	return table.concat(blocks, "\n"..ERROR_SEPARATOR.."\n")
end

local function ShowResult(panel, imported, errors)
	isImporting = false
	local result = string.format(AL["DESIGNER_CNPC_IMPORTED"], #imported)
	if (#errors == 0) then
		panel.Editor:Clear()
		panel.Status:SetText("|cff66e666"..result.."|r")
	else
		panel.Editor:ShowFullText(GetErrorsText(errors))
		panel.Status:SetText(result.." "..GetError(string.format(AL["DESIGNER_CNPC_IMPORT_ERRORS"], #errors)))
	end
	RSSettingsFrame:RefreshSection(SECTION)
end

local function Import(panel)
	local text = panel.Editor:GetFullText()
	if (isImporting or strtrim(text) == "") then
		return
	end

	isImporting = true
	panel.Import:Disable()
	RSCustomNpcs.ImportNpcs(text, function(imported, errors)
		ShowResult(panel, imported, errors)
	end, function(done, total)
		panel.Status:SetText(string.format(AL["DESIGNER_CNPC_IMPORTING"], done, total))
	end)
end

local function CreateImportPanel(parent)
	local panel
	panel = RSTextEditor.CreatePanel(parent, function(numLines)
		panel.Status:SetText(numLines and string.format(AL["DESIGNER_CNPC_PASTED"], numLines) or GetError(AL["DESIGNER_CNPC_PASTE_AGAIN"]))
	end)
	panel.Status:SetText(AL["DESIGNER_CNPC_PASTE_HELP"])
	panel.Import = panel:AddButton(AL["CUSTOM_NPC_IMPORT_NPC"], function() Import(panel) end)
	panel.Clear = panel:AddButton(AL["DESIGNER_CNPC_CLEAR"], function()
		panel.Editor:Clear()
		panel.Status:SetText(AL["DESIGNER_CNPC_PASTE_HELP"])
	end)
	return panel
end

local function ShowPreview(preview)
	preview.CustomNpcsImport = preview.CustomNpcsImport or CreateImportPanel(preview)
	preview.CustomNpcsImport:Show()
	preview.CustomNpcsImport.Import:SetEnabled(not isImporting)
end

local function HidePreview(preview)
	preview.CustomNpcsImport:Hide()
end

RSSettingsSections.Add(SECTION, { searchText = AL["CUSTOM_NPCS"], GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
