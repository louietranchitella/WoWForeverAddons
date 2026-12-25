-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local RareScanner = LibStub("AceAddon-3.0"):GetAddon("RareScanner")
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local function IsButtonHidden()
	return not RSConfigDB.IsButtonDisplaying()
end

local function GetButtonOptions()
	return {
		displayButton = {
			order = 1,
			type = "toggle",
			name = AL["DISPLAY_BUTTON"],
			desc = AL["DISPLAY_BUTTON_DESC"],
			get = function() return RSConfigDB.IsButtonDisplaying() end,
			set = function(_, value)
				RSConfigDB.SetButtonDisplaying(value)
			end,
			width = "full",
		},
		displayButtonContainers = {
			order = 2,
			type = "toggle",
			name = AL["DISPLAY_BUTTON_CONTAINERS"],
			desc = AL["DISPLAY_BUTTON_CONTAINERS_DESC"],
			get = function() return RSConfigDB.IsButtonDisplayingForContainers() end,
			set = function(_, value)
				RSConfigDB.SetButtonDisplayingForContainers(value)
			end,
			width = "full",
			disabled = IsButtonHidden,
		},
		autoHideButton = {
			order = 3,
			type = "range",
			name = AL["AUTO_HIDE_BUTTON"],
			desc = AL["AUTO_HIDE_BUTTON_DESC"],
			min = 0,
			max = 60,
			step = 5,
			bigStep = 5,
			get = function() return RSConfigDB.GetAutoHideButtonTime() end,
			set = function(_, value)
				RSConfigDB.SetAutoHideButtonTime(value)
			end,
			width = "full",
			disabled = IsButtonHidden,
		},
		autoHideButtonInstances = {
			order = 4,
			name = AL["AUTOHIDE_BUTTON_INSTANCES"],
			desc = AL["AUTOHIDE_BUTTON_INSTANCES_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsAutohidingInIntances() end,
			set = function(_, value)
				RSConfigDB.SetAutohidingInIntances(value)
			end,
			width = "full",
			disabled = IsButtonHidden,
		},
	}
end

local function GetRepeatedOptions()
	return {
		rescanTimer = {
			order = 1,
			type = "range",
			name = AL["RESCAN_TIMER"],
			desc = AL["RESCAN_TIMER_DESC"],
			min	= 1,
			max	= 60,
			step = 1,
			bigStep = 1,
			get = function() return RSConfigDB.GetRescanTimer() end,
			set = function(_, value)
				RSConfigDB.SetRescanTimer(value)
			end,
			width = "full",
		},
		ignoreCompletedEntities = {
			order = 2,
			name = AL["IGNORE_SCAN_COMPLETED_ENTITIES"],
			desc = AL["IGNORE_SCAN_COMPLETED_ENTITIES_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsIgnoringCompletedEntities() end,
			set = function(_, value)
				RSConfigDB.SetIgnoringCompletedEntities(value)
			end,
			width = "full",
		},
	}
end

local function GetPositionOptions()
	return {
		description = { order = 0, type = "description", name = AL["TEST_DESC"] },
		test = {
			order = 1,
			type = "execute",
			name = AL["TEST"],
			func = function() RareScanner:Test() end,
			width = "relative",
			relWidth = 0.49,
			disabled = IsButtonHidden,
		},
		resetPosition = {
			order = 2,
			type = "execute",
			name = AL["RESET_POSITION"],
			desc = AL["RESET_POSITION_DESC"],
			func = function() RareScanner:ResetPosition() end,
			width = "relative",
			relWidth = 0.49,
			disabled = IsButtonHidden,
		},
		lockPosition = {
			order = 3,
			type = "toggle",
			name = AL["LOCK_BUTTON_POSITION"],
			desc = AL["LOCK_BUTTON_POSITION_DESC"],
			get = function() return RSConfigDB.IsLockingPosition() end,
			set = function(_, value)
				RSConfigDB.SetLockingPosition(value)
			end,
			width = "full",
			disabled = IsButtonHidden,
		},
	}
end

local function GetNavigationOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = string.format("|cffff9933"..AL["DESIGNER_DISABLED_NOTE"].."|r", AL["NAVIGATION_ENABLE"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_CUSTOMIZATION"], AL["DESIGNER_GROUP_ALERT"], AL["DESIGNER_SECTION_ARROWS"] }, "|cffff9933")),
			arg = "arrows/show",
			hidden = function() return RSConfigDB.IsDisplayingNavigationArrows() end,
		},
		navigationLockEntity = {
			order = 1,
			type = "toggle",
			name = AL["NAVIGATION_LOCK_ENTITY"],
			desc = AL["NAVIGATION_LOCK_ENTITY_DESC"],
			get = function() return RSConfigDB.IsNavigationLockEnabled() end,
			set = function(_, value)
				RSConfigDB.SetNavigationLockEnabled(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingNavigationArrows() end,
		},
	}
end

local function GetMessageOptions()
	return {
		displayRaidWarning = {
			order = 1,
			type = "toggle",
			name = AL["SHOW_RAID_WARNING"],
			desc = AL["SHOW_RAID_WARNING_DESC"],
			get = function() return RSConfigDB.IsDisplayingRaidWarning() end,
			set = function(_, value)
				RSConfigDB.SetDisplayingRaidWarning(value)
			end,
			width = "full",
		},
		flashWindowsTaskBar = {
			order = 2,
			type = "toggle",
			name = AL["FLASH_WINDOWS_TASKBAR"],
			desc = AL["FLASH_WINDOWS_TASKBAR_DESC"],
			get = function() return RSConfigDB.IsFlashingWindowsTaskbar() end,
			set = function(_, value)
				RSConfigDB.SetFlashingWindowsTaskbar(value)
			end,
			width = "full",
		},
	}
end

local function GetOptions()
	return {
		button = RSSettingsSections.Group(1, AL["MAIN_BUTTON_OPTIONS"], GetButtonOptions()),
		repeated = RSSettingsSections.Group(2, AL["DESIGNER_SCANNER_REPEATED"], GetRepeatedOptions()),
		position = RSSettingsSections.Group(3, AL["DISPLAY_BUTTON_POSITION"], GetPositionOptions()),
		navigation = RSSettingsSections.Group(4, AL["NAVIGATION_OPTIONS"], GetNavigationOptions()),
		messages = RSSettingsSections.Group(5, AL["MESSAGE_OPTIONS"], GetMessageOptions()),
	}
end

RSSettingsSections.Add("alertBehavior", { GetOptions = GetOptions })
