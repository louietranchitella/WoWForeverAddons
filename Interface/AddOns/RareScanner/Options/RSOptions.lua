-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub

local RareScanner = LibStub("AceAddon-3.0"):GetAddon("RareScanner")
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner", false)

-- RareScanner options
local RSEventHandler = private.ImportLib("RareScannerEventHandler")

-----------------------------------------------------------------------
-- Tooltip positions
-----------------------------------------------------------------------

private.TOOLTIP_POSITIONS = {
	["ANCHOR_LEFT"] = AL["TOOLTIP_LEFT"],
	["ANCHOR_TOPLEFT"] = AL["TOOLTIP_TOPLEFT"],
	["ANCHOR_BOTTOMLEFT"] = AL["TOOLTIP_BOTTOMLEFT"],
	["ANCHOR_RIGHT"] = AL["TOOLTIP_RIGHT"],
	["ANCHOR_TOPRIGHT"] = AL["TOOLTIP_TOPRIGHT"],
	["ANCHOR_BOTTOMRIGHT"] = AL["TOOLTIP_BOTTOMRIGHT"],
	["ANCHOR_CURSOR"] = AL["TOOLTIP_CURSOR"],
	["ANCHOR_TOP"] = AL["TOOLTIP_TOP"],
	["ANCHOR_BOTTOM"] = AL["TOOLTIP_BOTTOM"],
}

-- Main page: the rest of the options are in their own window
local mainOptions = {
	type = "group",
	name = "RareScanner",
	args = {
		description = { order = 1, type = "description", name = AL["DESIGNER_OPEN_DESC"].."\n", fontSize = "medium" },
		designer = {
			order = 2,
			type = "execute",
			name = AL["DESIGNER_OPEN"],
			func = function() RSSettingsFrame:Open() end,
			width = "double",
		},
	},
}

function RareScanner:RefreshOptions(event, database, newProfileKey)
	private.db = database.profile

	-- Each profile has its own option of the telemetry
	RSEventHandler.RefreshTelemetry()
	RSEventHandler.RefreshWanted()

	self:ApplyButtonStyle()
	RSSettingsFrame:Reload()
end

function RareScanner:SetupOptions()
	local RSAC = LibStub("AceConfig-3.0")
	RSAC:RegisterOptionsTable("RareScanner", mainOptions)

	local RSACD = LibStub("AceConfigDialog-3.0")
	
	RSACD:AddToBlizOptions("RareScanner", "RareScanner")
end
