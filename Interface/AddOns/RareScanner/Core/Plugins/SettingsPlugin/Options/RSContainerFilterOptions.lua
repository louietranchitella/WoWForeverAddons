-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSContainerDB = private.ImportLib("RareScannerContainerDB")

-- RareScanner internal libraries
local RSEntityFilterOptions = private.ImportLib("RareScannerEntityFilterOptions")

RSEntityFilterOptions.Add("containerFilters", {
	label = AL["CONTAINER_FILTER"],
	GetEntities = function(mapID) return RSContainerDB.GetActiveContainerIDsWithNamesByMapID(mapID, true) end,
	isByZone = true,
	kind = "Container",
})
