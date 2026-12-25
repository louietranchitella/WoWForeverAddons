-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSMapDB = private.ImportLib("RareScannerMapDB")

-- RareScanner internal libraries
local RSEntityFilterOptions = private.ImportLib("RareScannerEntityFilterOptions")

-- The categories (dungeons, raids...) aren't maps: their zones are listed as the explorer does, even if they are instances
local function GetZones(mapID)
	local continent = RSMapDB.GetContinents()[mapID]
	if (not continent or continent.id) then
		return RSMapDB.GetActiveMapIDsWithNamesByMapID(mapID)
	end

	local zones = {}
	for _, zoneID in ipairs(continent.zones or {}) do
		zones[zoneID] = string.format("%s (%s)", RSMapDB.GetMapName(zoneID) or zoneID, zoneID)
	end
	return zones
end

RSEntityFilterOptions.Add("zoneFilters", {
	label = AL["ZONES_FILTER"],
	GetEntities = GetZones,
	isByZone = false,
	kind = "Zone",
})
