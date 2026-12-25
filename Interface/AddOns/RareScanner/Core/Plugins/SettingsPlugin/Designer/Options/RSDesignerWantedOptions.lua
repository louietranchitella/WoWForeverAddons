-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

local function GetOptions()
	return {
		description = { order = 0, type = "description", name = AL["DESIGNER_WANTED_DESC"] },
		icon = RSDesignerControls.Toggle(1, AL["DESIGNER_WANTED_ICON"], { "wanted", "icon" }),
		textHint = { order = 1.1, type = "description", name = AL["DESIGNER_WANTED_TEXT_DESC"] },
		resetText = {
			order = 1.2,
			type = "execute",
			name = AL["DESIGNER_WANTED_TEXT_RESET"],
			func = function() RSDesignerControls.SetValue({ "wantedText", "custom" }, false) end,
			hidden = function() return not RSDesignerControls.GetValue({ "wantedText", "custom" }) end,
			width = "full",
		},
		background = RSDesignerControls.Group(2, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ "wanted", "background" }, true)),
		border = RSDesignerControls.Group(3, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ "wanted", "border" }, true)),
		shadow = RSDesignerControls.Group(4, AL["DESIGNER_SHADOW"], RSDesignerControls.ShadowArgs({ "wanted", "shadow" })),
	}
end

RSSettingsSections.Add("wanted", { isAlert = true, GetOptions = GetOptions })
