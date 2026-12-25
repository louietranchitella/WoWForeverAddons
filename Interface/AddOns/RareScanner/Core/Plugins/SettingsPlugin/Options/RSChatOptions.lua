-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSLogger = private.ImportLib("RareScannerLogger")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local function GetOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = string.format("|cffff9933"..AL["DESIGNER_DISABLED_NOTE"].."|r", AL["SHOW_CHAT_ALERT"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_CUSTOMIZATION"], AL["DESIGNER_SECTION_CHAT"] }, "|cffff9933")),
			arg = "chat/displayChatMessage",
			hidden = function() return RSConfigDB.IsDisplayingChatMessages() end,
		},
		chatWindowName = {
			order = 1,
			type = "input",
			name = AL["SHOW_CHAT_WINDOW_NAME"],
			desc = AL["SHOW_CHAT_WINDOW_NAME_DESC"],
			get = function() return RSConfigDB.GetChatWindowName() end,
			set = function(_, value)
				if (value and strtrim(value) == '') then
					value = nil
				end
				
				-- Creates a new one
				RSConfigDB.SetChatWindowName(value)
				RSLogger:CreateChatFrame(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		waypoints = RSSettingsSections.Group(2, AL["CHAT_WAYPOINTS"], {
			description = { order = 0, type = "description", name = AL["CHAT_WAYPOINTS_DESC"] },
			ingame = {
				order = 1,
				type = "toggle",
				name = AL["CHAT_WAYPOINT_INGAME"],
				desc = AL["CHAT_WAYPOINT_INGAME_DESC"],
				get = function() return RSConfigDB.IsAddingchatIngameWaypoints() end,
				set = function(_, value)
					RSConfigDB.SetAddingchatIngameWaypoints(value)
				end,
				width = "full",
				disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
			},
			tomtom = {
				order = 2,
				type = "toggle",
				name = AL["CHAT_WAYPOINT_TOMTOM"],
				desc = AL["CHAT_WAYPOINT_TOMTOM_DESC"],
				get = function() return RSConfigDB.IsAddingchatTomtomWaypoints() end,
				set = function(_, value)
					RSConfigDB.SetAddingchatTomtomWaypoints(value)
				end,
				width = "full",
				disabled = function() return not TomTom or not RSConfigDB.IsDisplayingChatMessages() end,
			},
			waypointUI = {
				order = 3,
				type = "toggle",
				name = AL["CHAT_WAYPOINT_WAYPOINTUI"],
				desc = AL["CHAT_WAYPOINT_WAYPOINTUI_DESC"],
				get = function() return RSConfigDB.IsAddingchatWaypointUIWaypoints() end,
				set = function(_, value)
					RSConfigDB.SetAddingchatWaypointUIWaypoints(value)
				end,
				width = "full",
				disabled = function() return not WaypointUIAPI or not RSConfigDB.IsDisplayingChatMessages() end,
			},
		}),
	}
end

RSSettingsSections.Add("chatWindow", { GetOptions = GetOptions })
