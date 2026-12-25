-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSEventDB = private.ImportLib("RareScannerEventDB")

-- RareScanner internal libraries
local RSEntityFilterOptions = private.ImportLib("RareScannerEntityFilterOptions")

RSEntityFilterOptions.Add("eventFilters", {
	label = AL["EVENT_FILTER"],
	GetEntities = function(mapID) return RSEventDB.GetActiveEventIDsWithNamesByMapID(mapID, true) end,
	isByZone = true,
	kind = "Event",
})
