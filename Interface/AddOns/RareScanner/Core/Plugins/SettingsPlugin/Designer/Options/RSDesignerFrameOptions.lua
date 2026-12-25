-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

local function GetOptions()
	local scale = RSDesignerControls.Range(0, AL["DESIGNER_SCALE"], { "scale" }, RSConstants.BUTTON_STYLE_MIN_SCALE, RSConstants.BUTTON_STYLE_MAX_SCALE, 0.01)
	scale.desc = AL["DESIGNER_SCALE_DESC"]
	scale.set = function(_, value)
		RSDesignerControls.SetValue({ "scale" }, value)
		RSSettingsFrame:CenterPreview()
	end
	return {
		scale = scale,
		background = RSDesignerControls.Group(3, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ "frame", "background" })),
		border = RSDesignerControls.Group(4, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ "frame", "border" }, true)),
		shadow = RSDesignerControls.Group(5, AL["DESIGNER_SHADOW"], RSDesignerControls.ShadowArgs({ "frame", "shadow" })),
		timer = RSDesignerControls.Group(6, AL["DESIGNER_ELEMENT_TIMER"], {
			help = {
				order = 0,
				type = "description",
				name = string.format(AL["DESIGNER_TIMER_DESC"], AL["AUTO_HIDE_BUTTON"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_GENERAL"], AL["DESIGNER_GROUP_ALERTBEHAVIOR"], AL["DESIGNER_SECTION_ALERTBEHAVIOR"] })),
				arg = "alertBehavior/autoHideButton",
			},
			show = RSDesignerControls.Toggle(1, AL["DESIGNER_SHOW_TIMER"], { "timer", "show" }),
			description = {
				order = 2,
				type = "description",
				name = AL["DESIGNER_TIMER_DISABLED"],
				hidden = function() return not RSDesignerControls.GetValue({ "timer", "show" }) or RSConfigDB.GetAutoHideButtonTime() > 0 end,
			},
			color = RSDesignerControls.DisabledUnless(RSDesignerControls.Color(3, AL["DESIGNER_COLOR"], { "timer", "color" }, RSDesignerControls.HALF), { "timer", "show" }),
			backgroundColor = RSDesignerControls.DisabledUnless(RSDesignerControls.Color(4, AL["DESIGNER_BACKGROUND"], { "timer", "backgroundColor" }, RSDesignerControls.HALF), { "timer", "show" }),
		}),
	}
end

RSSettingsSections.Add("frame", { isAlert = true, GetOptions = GetOptions })
