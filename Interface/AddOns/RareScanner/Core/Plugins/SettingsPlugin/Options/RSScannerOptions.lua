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

local function GetEntityOptions()
	return {
		scanRares = {
			order = 1,
			name = AL["ENABLE_SCAN_RARES"],
			desc = AL["ENABLE_SCAN_RARES_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningForNpcs() end,
			set = function(_, value)
				RSConfigDB.SetScanningForNpcs(value)
			end,
			width = "full",
		},
		scanContainers = {
			order = 2,
			name = AL["ENABLE_SCAN_CONTAINERS"],
			desc = AL["ENABLE_SCAN_CONTAINERS_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningForContainers() end,
			set = function(_, value)
				RSConfigDB.SetScanningForContainers(value)
			end,
			width = "full",
		},
		scanEvents = {
			order = 3,
			name = AL["ENABLE_SCAN_EVENTS"],
			desc = AL["ENABLE_SCAN_EVENTS_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningForEvents() end,
			set = function(_, value)
				RSConfigDB.SetScanningForEvents(value)
			end,
			width = "full",
		},
	}
end

local function GetPlaceOptions()
	return {
		scanInstances = {
			order = 1,
			name = AL["ENABLE_SCAN_IN_INSTANCE"],
			desc = AL["ENABLE_SCAN_IN_INSTANCE_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningInInstances() end,
			set = function(_, value)
				RSConfigDB.SetScanningInInstance(value)
			end,
			width = "full",
		},
		scanOnTaxi = {
			order = 2,
			name = AL["ENABLE_SCAN_ON_TAXI"],
			desc = AL["ENABLE_SCAN_ON_TAXI_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningWhileOnTaxi() end,
			set = function(_, value)
				RSConfigDB.SetScanningWhileOnTaxi(value)
			end,
			width = "full",
		},
		scanOnPetBattle = {
			order = 3,
			name = AL["ENABLE_SCAN_ON_PET_BATTLE"],
			desc = AL["ENABLE_SCAN_ON_PET_BATTLE_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningWhileOnPetBattle() end,
			set = function(_, value)
				RSConfigDB.SetScanningWhileOnPetBattle(value)
			end,
			width = "full",
		},
	}
end

local function GetOptions()
	return {
		entities = RSSettingsSections.Group(1, AL["DESIGNER_SCANNER_ENTITIES"], GetEntityOptions()),
		places = RSSettingsSections.Group(2, AL["DESIGNER_SCANNER_PLACES"], GetPlaceOptions()),
	}
end

RSSettingsSections.Add("scanner", { GetOptions = GetOptions })
