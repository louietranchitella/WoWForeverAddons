-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

local function GetOptions()
	if (RSSettingsFrame.editedKind == "event") then
		return { note = { order = 0, type = "description", name = AL["DESIGNER_EVENT_NO_LOOT"] } }
	end

	local showPath = { "loot", "show" }
	local layoutPath = { "loot", "layout" }
	local rarityPath = { "loot", "rarityBorder" }
	local iconArgs = {
		shape = RSDesignerControls.Select(1, AL["DESIGNER_MASK"], { "loot", "iconShape" }, RSDesignerControls.Labels(RSButtonStyles.ICON_SHAPES, "DESIGNER_ICON_SHAPE_"), RSButtonStyles.ICON_SHAPES),
		rarityBorder = RSDesignerControls.Toggle(2, AL["DESIGNER_LOOT_RARITY_BORDER"], rarityPath),
		thickness = RSDesignerControls.DisabledUnless(RSDesignerControls.Range(3, AL["DESIGNER_BORDER_SIZE"], { "loot", "borderThickness" }, 1, 4, 1, RSDesignerControls.HALF), rarityPath, showPath),
		glow = RSDesignerControls.DisabledUnless(RSDesignerControls.Range(4, AL["DESIGNER_GLOW"], { "loot", "glow" }, 0, 1, 0.05, RSDesignerControls.HALF), rarityPath, showPath),
	}
	iconArgs.glow.isPercent = true
	local args = {
		layout = RSDesignerControls.Select(1, AL["DESIGNER_LOOT_LAYOUT"], layoutPath, RSDesignerControls.Labels(RSButtonStyles.LOOT_LAYOUTS, "DESIGNER_LOOT_LAYOUT_"), RSButtonStyles.LOOT_LAYOUTS),
		perRow = RSDesignerControls.Range(2, AL["DESIGNER_ITEMS_PER_ROW"], { "loot", "perRow" }, 1, 30, 1, RSDesignerControls.HALF),
		max = RSDesignerControls.HiddenUnless(RSDesignerControls.Range(3, AL["DESIGNER_MAX_ITEMS"], { "loot", "max" }, 1, 30, 1, RSDesignerControls.HALF), layoutPath, "rows"),
		spacing = RSDesignerControls.Range(4, AL["DESIGNER_SPACING"], { "loot", "spacing" }, 0, 20, 1),
		padding = RSDesignerControls.Range(4.5, AL["DESIGNER_LOOT_PADDING"], { "loot", "padding" }, 0, 40, 1),
		icons = RSDesignerControls.Group(5, AL["DESIGNER_LOOT_ICONS"], iconArgs),
		background = RSDesignerControls.Group(6, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ "loot", "background" }, true)),
		border = RSDesignerControls.Group(6.5, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ "loot", "border" })),
		lootArrows = RSDesignerControls.HiddenUnless(RSDesignerControls.Group(7, AL["DESIGNER_ELEMENT_LOOTARROWS"], RSDesignerControls.ArrowArgs("lootArrows")), layoutPath, "pages"),
	}
	args.layout.set = function(_, value)
		RSSettingsFrame.Gallery:Hide()
		RSDesignerControls.SetValue(layoutPath, value)
	end
	args.padding.hidden = function()
		local loot = RSSettingsFrame.style.loot
		return loot.background.type == "none" and loot.border.type == "none"
	end
	for _, option in pairs(args) do
		RSDesignerControls.DisabledUnless(option, showPath)
	end

	local pageArgs = RSDesignerControls.TextArgs({ "lootPage" }, "LOOTPAGE", showPath)
	local pageLabels = {}
	for _, pageFormat in ipairs(RSButtonStyles.PAGE_FORMATS) do
		pageLabels[pageFormat] = RSButtonSkin.GetPageText(pageFormat, 1, 4)
	end
	pageArgs.pageFormat = RSDesignerControls.DisabledUnless(RSDesignerControls.Select(0.5, AL["DESIGNER_FORMAT"], { "lootPage", "pageFormat" }, pageLabels, RSButtonStyles.PAGE_FORMATS), { "lootPage", "show" }, showPath)
	args.lootPage = RSDesignerControls.HiddenUnless(RSDesignerControls.Group(8, AL["DESIGNER_ELEMENT_LOOTPAGE"], pageArgs), layoutPath, "pages")

	local counterArgs = RSDesignerControls.TextArgs({ "lootCounter" }, "LOOTCOUNTER", showPath)
	local counterLabels = {}
	for _, counterFormat in ipairs(RSButtonStyles.COUNTER_FORMATS) do
		counterLabels[counterFormat] = RSButtonSkin.GetCounterText(counterFormat, 8, 30, 22)
	end
	counterArgs.counterFormat = RSDesignerControls.DisabledUnless(RSDesignerControls.Select(0.5, AL["DESIGNER_FORMAT"], { "lootCounter", "counterFormat" }, counterLabels, RSButtonStyles.COUNTER_FORMATS), { "lootCounter", "show" }, showPath)
	counterArgs.background, counterArgs.border = RSDesignerControls.TextBoxArgs({ "lootCounter" }, showPath)
	args.lootCounter = RSDesignerControls.Group(9, AL["DESIGNER_ELEMENT_LOOTCOUNTER"], counterArgs)

	args.show = RSDesignerControls.Toggle(0, AL["DESIGNER_SHOW_LOOT"], showPath)
	args.show.set = function(_, value)
		RSSettingsFrame.Gallery:Hide()
		RSDesignerControls.SetValue(showPath, value)
	end
	return args
end

RSSettingsSections.Add("loot", { isAlert = true, GetOptions = GetOptions })
