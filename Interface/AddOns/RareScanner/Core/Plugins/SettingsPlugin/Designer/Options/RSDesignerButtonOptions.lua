-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

local EDITED_BUTTONS = { "close", "stop", "resume" }
local DEFAULT_LABELS = { stop = AL["STOP_BUTTON_TEXT"], resume = AL["RESUME_BUTTON_TEXT"] }

local function GetOptions()
	local key = RSSettingsFrame.editedButton
	local typePath = { key, "iconType" }
	local labels = RSDesignerControls.Labels(RSButtonStyles.BUTTON_ICON_ORDER, "DESIGNER_BUTTON_ICON_")
	local iconArgs = {
		iconType = RSDesignerControls.Select(1, AL["DESIGNER_TYPE"], typePath, RSDesignerControls.Labels(RSButtonStyles.ICON_TYPES, "DESIGNER_ICON_TYPE_"), RSButtonStyles.ICON_TYPES, RSDesignerControls.HALF),
		gallery = RSDesignerControls.HiddenUnless({
			order = 2,
			type = "execute",
			name = AL["DESIGNER_CHOOSE_ICON"],
			desc = function()
				local iconKey = RSDesignerControls.GetValue({ key, "iconKey" })
				return labels[iconKey] or iconKey
			end,
			func = function()
				RSSettingsFrame.Gallery:Open({
					isButtonIcon = true,
					assets = RSButtonStyles.BUTTON_ICONS,
					labels = labels,
					order = RSButtonStyles.BUTTON_ICON_ORDER,
					get = function() return RSDesignerControls.GetValue({ key, "iconKey" }) end,
					set = function(iconKey)
						RSSettingsFrame:ChangeStyle(nil, function(style)
							style[key].iconKey = iconKey
							style[key].iconColor = { 1, 1, 1, 1 }
						end)
					end,
				})
			end,
			width = RSDesignerControls.HALF,
		}, typePath, "game"),
		iconColor = RSDesignerControls.HiddenUnless(RSDesignerControls.Color(3, AL["DESIGNER_COLOR"], { key, "iconColor" }), typePath, "game"),
		iconScale = RSDesignerControls.HiddenUnless(RSDesignerControls.Range(4, AL["DESIGNER_ICON_SCALE"], { key, "iconScale" }, 0.1, 1, 0.01), typePath, "default", "game"),
	}
	iconArgs.iconType.set = function(_, value)
		RSSettingsFrame.Gallery:Hide()
		RSDesignerControls.SetValue(typePath, value)
	end
	iconArgs.iconScale.isPercent = true

	local args = {
		button = RSDesignerControls.Select(0, AL["DESIGNER_EDITED_BUTTON"], nil, RSDesignerControls.Labels(EDITED_BUTTONS, "DESIGNER_ELEMENT_"), EDITED_BUTTONS),
		icon = RSDesignerControls.Group(1, AL["DESIGNER_ICON"], iconArgs),
		background = RSDesignerControls.Group(3, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ key, "background" }, true)),
		border = RSDesignerControls.Group(4, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ key, "border" })),
	}
	args.button.get = function() return RSSettingsFrame.editedButton end
	args.button.set = function(_, value) RSSettingsFrame:EditButton(value) end

	if (DEFAULT_LABELS[key]) then
		local textArgs = RSDesignerControls.TextArgs({ key, "text" }, "BUTTONTEXT")
		textArgs.label = RSDesignerControls.DisabledUnless({
			order = 0.5,
			type = "input",
			name = AL["DESIGNER_BUTTON_LABEL"],
			desc = string.format(AL["DESIGNER_BUTTON_LABEL_DESC"], DEFAULT_LABELS[key]),
			get = function() return RSDesignerControls.GetValue({ key, "text", "label" }) end,
			set = function(_, value) RSDesignerControls.SetValue({ key, "text", "label" }, value) end,
			width = "full",
		}, { key, "text", "show" })
		args.text = RSDesignerControls.Group(2, AL["DESIGNER_TEXT"], textArgs)
	end
	return args
end

RSSettingsSections.Add("buttons", { isAlert = true, GetOptions = GetOptions })
