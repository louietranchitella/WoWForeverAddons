-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSSettingsSections = private.NewLib("RareScannerSettingsSections")

RSSettingsSections.APP_NAME = "RareScanner Settings"
RSSettingsSections.SECOND_COLUMN_APP_NAME = "RareScanner Settings 2"
RSSettingsSections.PREVIEW_MARGIN = 12

local sections = {}

-- section: GetOptions(), that returns the args of AceConfig, label (optional, instead of the literal DESIGNER_SECTION_),
--   searchText (optional, another text that finds all its options),
--   isWide (optional, the options use the whole width),
--   secondColumn (optional, keys of the options of the second column, only in sections without preview), and
--   isAlert: sections of the designer of the alert, or
--   ShowPreview(preview), HidePreview(preview), OnOpen(preview) and OnMouseWheel(preview, delta): all of them optional
function RSSettingsSections.Add(key, section)
	sections[key] = section
end

-- Path of the menu in the texts, in yellow. resumeColor: the color of the text after it
function RSSettingsSections.GetMenuPath(names, resumeColor)
	return "|cffffd100"..table.concat(names, " > ").."|r"..(resumeColor or "")
end

function RSSettingsSections.Group(order, name, args)
	return { order = order, type = "group", inline = true, name = name, args = args }
end

function RSSettingsSections.Get(key)
	return sections[key]
end

local function PrepareOptions(args, hasPreview, column)
	for _, option in pairs(args) do
		if (option.type == "toggle") then
			option.dialogControl = "RSSettingsCheckBox"
		elseif (option.type == "description" and option.arg and not option.dialogControl) then
			option.dialogControl = "RSSettingsLinkText"
		end
		if (option.args) then
			PrepareOptions(option.args, hasPreview, column)
		elseif (type(option.set) == "function" and (hasPreview or column)) then
			local set = option.set
			option.set = function(...)
				set(...)
				if (hasPreview) then
					RSSettingsFrame:RefreshPreview()
				else
					RSSettingsFrame:RefreshOtherColumn(column)
				end
			end
		end
	end
end

-- The texts that aren't in a group have their own box
local function AddNoteBoxes(args)
	for _, option in pairs(args) do
		if (option.type == "description" and not option.dialogControl) then
			option.dialogControl = "RSSettingsNote"
		end
	end
end

function RSSettingsSections.GetLabel(key)
	return sections[key].label or AL["DESIGNER_SECTION_"..string.upper(key)]
end

---============================================================================
-- Search
---============================================================================

local ACCENTS = {}
for letter, accents in pairs({ a = "áàâãäÁÀÂÃÄ", e = "éèêëÉÈÊË", i = "íìîïÍÌÎÏ", o = "óòôõöÓÒÔÕÖ", u = "úùûüÚÙÛÜ", n = "ñÑ", c = "çÇ" }) do
	for accent in string.gmatch(accents, "\195[\128-\191]") do
		ACCENTS[accent] = letter
	end
end

-- Without colors, textures, capital letters and accents
function RSSettingsSections.GetSearchText(text)
	text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|r", "")
	text = string.gsub(text, "|T.-|t", "")
	text = string.gsub(text, "|A.-|a", "")
	text = string.gsub(text, "\195[\128-\191]", ACCENTS)
	return strtrim(string.lower(text))
end

local function GetValue(value)
	if (type(value) == "function") then
		return value()
	end
	return value
end

local function IsFound(text, search)
	return text and string.find(RSSettingsSections.GetSearchText(text), search, 1, true) ~= nil
end

local function FilterOptions(args, search)
	local found = {}
	for key, option in pairs(args) do
		if (option.type ~= "header" and option.type ~= "description" and not GetValue(option.hidden)) then
			if (IsFound(GetValue(option.name), search)) then
				found[key] = option
			elseif (option.args) then
				local foundArgs = FilterOptions(option.args, search)
				if (next(foundArgs)) then
					found[key] = {}
					for field, value in pairs(option) do
						found[key][field] = value
					end
					found[key].args = foundArgs
				end
			end
		end
	end
	return found
end

-- search: optional, only the options with that text, or all of them if it's in the name of the section
-- column: optional, only the options of that column (there is only one while searching)
function RSSettingsSections.GetOptions(key, search, column)
	local section = sections[key]
	local args = section.GetOptions()
	AddNoteBoxes(args)
	PrepareOptions(args, section.ShowPreview ~= nil, section.secondColumn and column)
	if (column and section.secondColumn and not search) then
		for optionKey, _ in pairs(args) do
			if ((section.secondColumn[optionKey] and 2 or 1) ~= column) then
				args[optionKey] = nil
			end
		end
	end
	if (search and not IsFound(RSSettingsSections.GetLabel(key), search) and not IsFound(section.searchText, search)) then
		return FilterOptions(args, search)
	end
	return args
end

function RSSettingsSections.HasOptions(key, search)
	return next(RSSettingsSections.GetOptions(key, search)) ~= nil
end
