-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSLogger = private.ImportLib("RareScannerLogger")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonStyleDB = private.ImportLib("RareScannerButtonStyleDB")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

-- nil: the one of the current theme, if it is in the list
local selectedPreset
local selectedSavedStyle
local exportText = ""

local function GetFontList(isMissing)
	local style = RSSettingsFrame.style
	local usableFonts = RSButtonSkin.GetUsableFonts()
	local list = {}
	for _, font in ipairs(RSButtonStyles.GetUsedFonts(style)) do
		local addonName = RSButtonStyles.GetFontAddon(font)
		if (isMissing and not usableFonts[font]) then
			addonName = addonName or style.fontSources[font]
			tinsert(list, addonName and string.format(AL["DESIGNER_FONT_ADDON"], font, addonName) or font)
		elseif (not isMissing and usableFonts[font] and addonName) then
			tinsert(list, string.format(AL["DESIGNER_FONT_ADDON"], font, addonName))
		end
	end
	return #list > 0 and table.concat(list, ", ") or nil
end

local function FontWarning(order, text, isMissing)
	return {
		order = order,
		type = "description",
		name = function() return "|cffff9933"..string.format(text, GetFontList(isMissing) or "").."|r" end,
		hidden = function() return GetFontList(isMissing) == nil end,
	}
end

local function FindPreset(name)
	for _, key in ipairs(RSButtonStyles.PRESET_ORDER) do
		if (RSButtonStyles.PRESETS[key].name == name) then
			return key
		end
	end
end

local function GetSelectedPreset()
	return selectedPreset or FindPreset(RSSettingsFrame:GetThemeName()) or RSButtonStyles.PRESET_ORDER[1]
end

local function GetSelectedSavedStyle()
	local name = RSSettingsFrame:GetThemeName()
	return selectedSavedStyle or (RSButtonStyleDB.ExistsSavedStyle(name) and name or nil)
end

local function GetOptions()
	local presets = RSDesignerControls.Labels(RSButtonStyles.PRESET_ORDER, "DESIGNER_PRESET_")
	local savedStyles = {}
	for _, name in ipairs(RSButtonStyleDB.GetSavedStyleNames()) do
		savedStyles[name] = name
	end
	if (selectedSavedStyle and not savedStyles[selectedSavedStyle]) then
		selectedSavedStyle = nil
	end

	return {
		current = RSDesignerControls.Group(1, AL["DESIGNER_CURRENT_STYLE"], {
			description = { order = 0, type = "description", name = AL["DESIGNER_THEME_CURRENT_DESC"] },
			name = {
				order = 1,
				type = "input",
				name = AL["DESIGNER_STYLE_NAME"],
				get = function() return RSSettingsFrame:GetThemeName() end,
				set = function(_, value) RSSettingsFrame:SetThemeName(value) end,
				width = "full",
			},
			save = {
				order = 2,
				type = "execute",
				name = AL["DESIGNER_SAVE_STYLE"],
				desc = AL["DESIGNER_SAVE_STYLE_DESC"],
				func = function()
					local theme = RSSettingsFrame:GetTheme()
					if (RSButtonStyleDB.SaveStyle(theme)) then
						selectedSavedStyle = theme.name
						RSLogger:PrintMessage(string.format(AL["DESIGNER_STYLE_SAVED"], theme.name))
					else
						RSLogger:PrintMessage(AL["DESIGNER_STYLES_FULL"])
					end
				end,
				confirm = function()
					local name = RSSettingsFrame:GetThemeName()
					return RSButtonStyleDB.ExistsSavedStyle(name) and string.format(AL["DESIGNER_OVERWRITE_STYLE"], name) or false
				end,
				width = "full",
			},
			missingFonts = FontWarning(3, AL["DESIGNER_FONTS_MISSING"], true),
		}),
		presets = RSDesignerControls.Group(2, AL["DESIGNER_PRESETS"], {
			description = { order = 0, type = "description", name = AL["DESIGNER_THEME_PRESETS_DESC"] },
			preset = {
				order = 1,
				type = "select",
				name = "",
				values = presets,
				sorting = RSButtonStyles.PRESET_ORDER,
				get = GetSelectedPreset,
				set = function(_, value) selectedPreset = value end,
				width = "relative",
				relWidth = 0.66,
			},
			loadPreset = {
				order = 2,
				type = "execute",
				name = AL["DESIGNER_LOAD"],
				func = function() RSSettingsFrame:LoadStyle(RSButtonStyles.GetPreset(GetSelectedPreset())) end,
				width = "relative",
				relWidth = 0.33,
			},
		}),
		saved = RSDesignerControls.Group(3, AL["DESIGNER_MY_STYLES"], {
			description = {
				order = 0,
				type = "description",
				name = AL["DESIGNER_MY_STYLES_EMPTY"],
				hidden = function() return next(savedStyles) ~= nil end,
			},
			list = {
				order = 1,
				type = "select",
				name = "",
				values = savedStyles,
				get = GetSelectedSavedStyle,
				set = function(_, value) selectedSavedStyle = value end,
				hidden = function() return next(savedStyles) == nil end,
				width = "full",
			},
			loadSaved = {
				order = 2,
				type = "execute",
				name = AL["DESIGNER_LOAD"],
				func = function()
					local style = RSButtonStyleDB.GetSavedStyle(GetSelectedSavedStyle())
					if (style) then
						RSSettingsFrame:LoadStyle(style)
					end
				end,
				disabled = function() return not GetSelectedSavedStyle() end,
				hidden = function() return next(savedStyles) == nil end,
				width = "relative",
				relWidth = 0.49,
			},
			deleteSaved = {
				order = 3,
				type = "execute",
				name = AL["DESIGNER_DELETE"],
				func = function()
					local name = GetSelectedSavedStyle()
					if (name) then
						RSButtonStyleDB.DeleteSavedStyle(name)
						selectedSavedStyle = nil
					end
				end,
				confirm = function() return string.format(AL["DESIGNER_DELETE_CONFIRM"], GetSelectedSavedStyle() or "") end,
				disabled = function() return not GetSelectedSavedStyle() end,
				hidden = function() return next(savedStyles) == nil end,
				width = "relative",
				relWidth = 0.49,
			},
		}),
		export = RSDesignerControls.Group(4, AL["DESIGNER_EXPORT"], {
			description = { order = 0, type = "description", name = AL["DESIGNER_EXPORT_DESC"] },
			requiredFonts = FontWarning(1, AL["DESIGNER_FONTS_REQUIRED"], false),
			export = {
				order = 2,
				type = "execute",
				name = AL["DESIGNER_EXPORT_GENERATE"],
				desc = AL["DESIGNER_EXPORT_DESC"],
				func = function()
					exportText = RSButtonStyles.Export(RSSettingsFrame:GetTheme()) or ""
					if (exportText == "") then
						RSLogger:PrintMessage(AL["DESIGNER_EXPORT_ERROR"])
					end
				end,
				width = "full",
			},
			exportText = {
				order = 3,
				type = "description",
				name = function() return exportText end,
				dialogControl = "RSSettingsCopyText",
				hidden = function() return exportText == "" end,
				width = "full",
			},
			copyHint = { order = 4, type = "description", name = AL["DESIGNER_EXPORT_COPY"], hidden = function() return exportText == "" end },
		}),
		import = RSDesignerControls.Group(5, AL["DESIGNER_IMPORT"], {
			importText = {
				order = 1,
				type = "input",
				name = AL["DESIGNER_IMPORT_DESC"],
				multiline = 4,
				dialogControl = "RSSettingsMultiLine",
				get = function() return "" end,
				set = function(_, value)
					local style = RSButtonStyles.Import(value)
					if (style) then
						RSSettingsFrame:LoadStyle(style)
						RSLogger:PrintMessage(string.format(AL["DESIGNER_IMPORT_OK"], style.name))
						local missingFonts = GetFontList(true)
						if (missingFonts) then
							RSLogger:PrintMessage(string.format(AL["DESIGNER_FONTS_MISSING"], missingFonts))
						end
					else
						RSLogger:PrintMessage(AL["DESIGNER_IMPORT_ERROR"])
					end
				end,
				width = "full",
			},
		}),
	}
end

-- When the section is opened, the lists show the current theme
local function OnOpen()
	selectedPreset, selectedSavedStyle = nil, nil
end

RSSettingsSections.Add("catalog", { isAlert = true, GetOptions = GetOptions, OnOpen = OnOpen })
