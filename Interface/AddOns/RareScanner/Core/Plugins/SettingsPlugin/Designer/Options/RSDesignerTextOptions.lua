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
	local titleArgs = RSDesignerControls.TextArgs({ "title" }, "TITLE")
	local subtitleArgs = RSDesignerControls.TextArgs({ "subtitle" }, "SUBTITLE")
	for key, args in pairs({ title = titleArgs, subtitle = subtitleArgs }) do
		args.fit = RSDesignerControls.DisabledUnless(RSDesignerControls.Toggle(7, AL["DESIGNER_TEXT_FIT"], { key, "fit" }), { key, "show" })
		args.fit.desc = AL["DESIGNER_TEXT_FIT_DESC"]
	end
	subtitleArgs.inline = RSDesignerControls.DisabledUnless(RSDesignerControls.Toggle(0.5, AL["DESIGNER_INLINE"], { "subtitle", "inline" }), { "subtitle", "show" }, { "title", "show" })
	subtitleArgs.inline.desc = AL["DESIGNER_INLINE_DESC"]
	subtitleArgs.justify.hidden = function() return RSDesignerControls.GetValue({ "subtitle", "inline" }) end
	return {
		title = RSDesignerControls.Group(1, AL["DESIGNER_ELEMENT_TITLE"], titleArgs),
		bar = RSDesignerControls.DisabledUnless(RSDesignerControls.Group(2, AL["DESIGNER_TITLE_BAR"], RSDesignerControls.ArtArgs({ "title", "bar" }, RSButtonStyles.BAR_TYPES, RSButtonStyles.BAR_ASSETS, { game = "DESIGNER_BAR_" }, { height = true, gradient = true })), { "title", "show" }),
		subtitle = RSDesignerControls.Group(3, AL["DESIGNER_ELEMENT_SUBTITLE"], subtitleArgs),
	}
end

RSSettingsSections.Add("texts", { isAlert = true, GetOptions = GetOptions })
