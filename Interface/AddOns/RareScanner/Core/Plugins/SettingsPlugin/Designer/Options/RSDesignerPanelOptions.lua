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

local function GetOptions()
	local key = RSSettingsFrame.editedPanel
	local showPath = { key, "show" }
	local args = {
		show = RSDesignerControls.Toggle(2, AL["DESIGNER_SHOW_PANEL"], showPath),
		visibility = RSDesignerControls.Select(3, AL["DESIGNER_PANEL_VISIBILITY"], { key, "visibility" }, RSDesignerControls.Labels(RSButtonStyles.PANEL_VISIBILITIES, "DESIGNER_PANEL_VISIBILITY_"), RSButtonStyles.PANEL_VISIBILITIES),
		behind = RSDesignerControls.Toggle(4, AL["DESIGNER_PANEL_BEHIND"], { key, "behind" }),
		background = RSDesignerControls.Group(5, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ key, "background" })),
		border = RSDesignerControls.Group(6, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ key, "border" })),
	}
	for name, option in pairs(args) do
		if (name ~= "show") then
			RSDesignerControls.DisabledUnless(option, showPath)
		end
	end
	args.description = { order = 0, type = "description", name = AL["DESIGNER_PANELS_DESC"] }
	args.panel = RSDesignerControls.Select(1, AL["DESIGNER_EDITED_PANEL"], nil, RSDesignerControls.Labels(RSButtonStyles.PANEL_KEYS, "DESIGNER_ELEMENT_"), RSButtonStyles.PANEL_KEYS)
	args.panel.get = function() return RSSettingsFrame.editedPanel end
	args.panel.set = function(_, value) RSSettingsFrame:EditPanel(value) end
	return args
end

RSSettingsSections.Add("panels", { isAlert = true, GetOptions = GetOptions })
