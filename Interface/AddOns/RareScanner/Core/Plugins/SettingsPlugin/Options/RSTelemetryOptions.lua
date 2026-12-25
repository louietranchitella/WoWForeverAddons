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

-- RareScanner service libraries
local RSTelemetryExport = private.ImportLib("RareScannerTelemetryExport")
local RSEventHandler = private.ImportLib("RareScannerEventHandler")

local function GetOptions()
	return {
		note = { order = 0, type = "description", name = AL["ENABLE_TELEMETRY_DESC"] },
		telemetry = {
			order = 1,
			name = AL["ENABLE_TELEMETRY"],
			type = "toggle",
			get = function() return RSConfigDB.IsTelemetryEnabled() end,
			set = function(_, value)
				RSConfigDB.SetTelemetryEnabled(value)
				RSEventHandler.RefreshTelemetry()
			end,
			width = "full",
		},
		export = RSSettingsSections.Group(2, AL["DESIGNER_TELEMETRY_EXPORT"], {
			description = { order = 0, type = "description", name = AL["DESIGNER_TELEMETRY_EXPORT_DESC"] },
			export = {
				order = 1,
				type = "execute",
				name = AL["DESIGNER_TELEMETRY_EXPORT_BUTTON"],
				func = function() RSTelemetryExport.ShowWindow() end,
				disabled = function() return not RSConfigDB.IsTelemetryEnabled() end,
				width = "full",
			},
		}),
	}
end

RSSettingsSections.Add("telemetry", { GetOptions = GetOptions })
