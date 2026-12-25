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
	local args = RSDesignerControls.ArrowArgs("arrows")
	for _, option in pairs(args) do
		RSDesignerControls.DisabledUnless(option, { "arrows", "show" })
	end
	args.show = RSDesignerControls.Toggle(0, AL["NAVIGATION_ENABLE"], { "arrows", "show" })
	args.show.set = function(_, value)
		RSSettingsFrame.Gallery:Hide()
		RSDesignerControls.SetValue({ "arrows", "show" }, value)
	end

	local counterArgs = RSDesignerControls.TextArgs({ "navCounter" }, "NAVCOUNTER", { "arrows", "show" })
	counterArgs.justify = nil
	counterArgs.background, counterArgs.border = RSDesignerControls.TextBoxArgs({ "navCounter" }, { "arrows", "show" })
	args.navCounter = RSDesignerControls.Group(8, AL["DESIGNER_ELEMENT_NAVCOUNTER"], counterArgs)
	return args
end

RSSettingsSections.Add("arrows", { isAlert = true, GetOptions = GetOptions })
