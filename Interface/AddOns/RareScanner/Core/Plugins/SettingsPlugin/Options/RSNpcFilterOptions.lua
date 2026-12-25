-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSEntityFilterOptions = private.ImportLib("RareScannerEntityFilterOptions")

RSEntityFilterOptions.Add("npcFilters", {
	label = AL["FILTER"],
	GetEntities = function(mapID) return RSNpcDB.GetActiveNpcIDsWithNamesByMapID(mapID, true) end,
	isByZone = true,
	kind = "Npc",
})
