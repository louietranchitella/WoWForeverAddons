-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local function GetOptions()
	return {
		description = { order = 0, type = "description", name = AL["DESIGNER_TOOLTIPS_DESC"] },
		position = {
			order = 1,
			type = "select",
			name = AL["DESIGNER_TOOLTIPS_POSITION"],
			values = private.TOOLTIP_POSITIONS,
			get = function() return RSConfigDB:GetLootTooltipPosition() end,
			set = function(_, value)
				RSConfigDB:SetLootTooltipPosition(value)
				RSSettingsFrame:UpdateSampleTooltip()
			end,
			width = "full",
		},
		scale = {
			order = 2,
			type = "range",
			name = AL["DESIGNER_SCALE"],
			min = 0.5,
			max = 2,
			step = 0.05,
			isPercent = true,
			get = function() return RSConfigDB.GetButtonTooltipsScale() end,
			set = function(_, value)
				RSConfigDB.SetButtonTooltipsScale(value)
				RSSettingsFrame:UpdateSampleTooltip()
			end,
			width = "full",
		},
	}
end

RSSettingsSections.Add("tooltips", { isAlert = true, GetOptions = GetOptions })
