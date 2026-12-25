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
local RSMacro = private.ImportLib("RareScannerMacro")
local RSWanted = private.ImportLib("RareScannerWanted")
local RSEventHandler = private.ImportLib("RareScannerEventHandler")

local function GetSystemOptions()
	return {
		scanWorldMapVignettes = {
			order = 1,
			name = AL["ENABLE_SCAN_WORLDMAP_VIGNETTES"],
			desc = AL["ENABLE_SCAN_WORLDMAP_VIGNETTES_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningWorldMapVignettes() end,
			set = function(_, value)
				RSConfigDB.SetScanningWorldMapVignettes(value)
			end,
			width = "full",
		},
		scanChatAlerts = {
			order = 2,
			name = AL["ENABLE_SCAN_CHAT"],
			desc = AL["ENABLE_SCAN_CHAT_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningChatAlerts() end,
			set = function(_, value)
				RSConfigDB.SetScanningChatAlerts(value)
			end,
			width = "full",
		},
		scanSoftInteract = {
			order = 3,
			name = AL["ENABLE_SCAN_SOFT_INTERACT"],
			desc = AL["ENABLE_SCAN_SOFT_INTERACT_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningSoftInteract() end,
			set = function(_, value)
				RSConfigDB.SetScanningSoftInteract(value)
				RSEventHandler.UpdateSoftInteractCVars(value)
			end,
			width = "full",
		},
	}
end

local function GetMacroOptions()
	return {
		scanWithMacro = {
			order = 1,
			name = AL["ENABLE_SCAN_MACRO"],
			desc = AL["ENABLE_SCAN_MACRO_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningWithMacro() end,
			set = function(_, value)
				RSConfigDB.SetScanningWithMacro(value)
				if (value) then
					RSMacro.CreateMacro()
				else
					RSConfigDB.SetScanningWithMacroPerChar(false)
					RSMacro.DeleteMacro()
					RSMacro.UpdateGlow()
				end
			end,
			validate = function(_, value)
				-- Check numer of macros
				if (value and not RSMacro.IsAvailableMacroSlot()) then
					return AL["ENABLE_SCAN_MACRO_ERROR"]
				end

				return true
			end,
			width = "full",
		},
		scanWithMacroGlow = {
			order = 2,
			name = AL["ENABLE_SCAN_MACRO_GLOW"],
			desc = AL["ENABLE_SCAN_MACRO_GLOW_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsMacroGlowEnabled() end,
			set = function(_, value)
				RSConfigDB.SetMacroGlowEnabled(value)
				RSMacro.UpdateMacro(true)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsScanningWithMacro() end,
		},
		scanWithMacroPerChar = {
			order = 3,
			name = AL["ENABLE_SCAN_MACRO_PER_CHAR"],
			desc = AL["ENABLE_SCAN_MACRO_PER_CHAR_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsScanningWithMacroPerChar() end,
			set = function(_, value)
				RSConfigDB.SetScanningWithMacroPerChar(value)
				if (RSConfigDB.IsScanningWithMacro()) then
					RSMacro.DeleteMacro()
					RSMacro.CreateMacro()
					RSMacro.UpdateMacro(true)
				end
			end,
			validate = function(_, value)
				if (value and RSConfigDB.IsScanningWithMacro()) then
					local _, numPerChar = GetNumMacros()
					if (numPerChar >= (_G.MAX_CHARACTER_MACROS or 30)) then
						return AL["ENABLE_SCAN_MACRO_ERROR"]
					end
				elseif (not value and RSConfigDB.IsScanningWithMacro()) then
					local numAccount = GetNumMacros()
					if (numAccount >= (_G.MAX_ACCOUNT_MACROS or 120)) then
						return AL["ENABLE_SCAN_MACRO_ERROR"]
					end
				end
				return true
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsScanningWithMacro() end,
		},
	}
end

local function GetWantedOptions()
	return {
		wantedEnabled = {
			order = 1,
			name = AL["EXPLORER_WANTED_ENABLE"],
			desc = AL["EXPLORER_WANTED_ENABLE_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsWantedEnabled() end,
			set = function(_, value)
				RSConfigDB.SetWantedEnabled(value)
				RSEventHandler.RefreshWanted()
			end,
			width = "full",
		},
		wantedHostUnwanted = {
			order = 2,
			name = AL["EXPLORER_WANTED_HOST_UNWANTED"],
			desc = AL["EXPLORER_WANTED_HOST_UNWANTED_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.GetWantedHostUnwantedSetting() end,
			set = function(_, value)
				RSConfigDB.SetWantedHostUnwanted(value)
				RSWanted.OnOwnListChanged()
				RSWanted.ShareOwnChanges()
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsWantedEnabled() end,
		},
		wantedNotifyOtherMap = {
			order = 3,
			name = AL["EXPLORER_WANTED_NOTIFY_OTHER_MAP"],
			desc = AL["EXPLORER_WANTED_NOTIFY_OTHER_MAP_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsWantedNotifyOtherMap() end,
			set = function(_, value)
				RSConfigDB.SetWantedNotifyOtherMap(value)
				RSWanted.OnOwnListChanged()
				RSWanted.ShareOwnChanges()
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsWantedEnabled() end,
		},
		wantedNotifyUnwanted = {
			order = 4,
			name = AL["EXPLORER_WANTED_NOTIFY_UNWANTED"],
			desc = AL["EXPLORER_WANTED_NOTIFY_UNWANTED_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.GetWantedNotifyUnwantedSetting() end,
			set = function(_, value)
				RSConfigDB.SetWantedNotifyUnwanted(value)
				RSWanted.OnOwnListChanged()
				RSWanted.ShareOwnChanges()
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsWantedHostUnwanted() end,
		},
	}
end

local function GetOptions()
	return {
		systems = RSSettingsSections.Group(1, AL["TRACKING_SYSTEMS"], GetSystemOptions()),
		macro = RSSettingsSections.Group(2, AL["DESIGNER_TRACKING_MACRO"], GetMacroOptions()),
		wanted = RSSettingsSections.Group(3, AL["EXPLORER_WANTED_TITLE"], GetWantedOptions()),
	}
end

RSSettingsSections.Add("tracking", { GetOptions = GetOptions })
