-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSTooltipPreview = private.ImportLib("RareScannerTooltipPreview")

-- RareScanner service libraries
local RSTooltip = private.ImportLib("RareScannerTooltip")

local function GetMessageOptions()
	return {
		displayChatMessage = {
			order = 1,
			type = "toggle",
			name = AL["SHOW_CHAT_ALERT"],
			desc = AL["SHOW_CHAT_ALERT_DESC"],
			get = function() return RSConfigDB.IsDisplayingChatMessages() end,
			set = function(_, value)
				RSConfigDB.SetDisplayingChatMessages(value)
				if (not value) then
					RSConfigDB.SetChatWindowName()
					RSLogger:CreateChatFrame()
				end
			end,
			width = "full",
		},
		displayChatTimestampMessage = {
			order = 2,
			type = "toggle",
			name = AL["SHOW_CHAT_TIMESTAMP_ALERT"],
			desc = AL["SHOW_CHAT_TIMESTAMP_ALERT_DESC"],
			get = function() return RSConfigDB.IsDisplayingTimestampChatMessages() end,
			set = function(_, value)
				RSConfigDB.SetDisplayingTimestampChatMessages(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
	}
end

local function GetLinkColorOptions()
	return {
		npc = {
			order = 0,
			type = "color",
			name = AL["CHAT_LINK_COLORS_NPC"],
			desc = AL["CHAT_LINK_COLORS_NPC_DESC"],
			get = function() 
				return RSUtils.HexToRGB(RSConfigDB.GetChatLinkColorNpc()) 
			end,
			set = function(_, r, g, b)
				if (r and g and b) then
					RSConfigDB.SetChatLinkColorNpc(RSUtils.RGBToHex(r, g, b))
				end
			end,
			width = "full",
		},
		container = {
			order = 1,
			type = "color",
			name = AL["CHAT_LINK_COLORS_CONTAINER"],
			desc = AL["CHAT_LINK_COLORS_CONTAINER_DESC"],
			get = function() return RSUtils.HexToRGB(RSConfigDB.GetChatLinkColorContainer()) end,
			set = function(_, r, g, b)
				if (r and g and b) then
					RSConfigDB.SetChatLinkColorContainer(RSUtils.RGBToHex(r, g, b))
				end
			end,
			width = "full",
		},
		event = {
			order = 2,
			type = "color",
			name = AL["CHAT_LINK_COLORS_EVENT"],
			desc = AL["CHAT_LINK_COLORS_EVENT_DESC"],
			get = function() return RSUtils.HexToRGB(RSConfigDB.GetChatLinkColorEvent()) end,
			set = function(_, r, g, b)
				if (r and g and b) then
					RSConfigDB.SetChatLinkColorEvent(RSUtils.RGBToHex(r, g, b))
				end
			end,
			width = "full",
		},
	}
end

local function GetTooltipOptions()
	return {
		scale = {
			order = 0,
			type = "range",
			name = AL["CHAT_TOOLTIPS_SCALE"],
			desc = AL["CHAT_TOOLTIPS_SCALE_DESC"],
			min	= 0.1,
			max	= 1.5,
			step = 0.05,
			get = function() return RSConfigDB.GetChatTooltipsScale() end,
			set = function(_, value)
				RSConfigDB.SetChatTooltipsScale(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		achievementsInfo = {
			order = 1,
			type = "toggle",
			name = AL["CHAT_TOOLTIPS_ACHIEVEMENT"],
			desc = AL["CHAT_TOOLTIPS_ACHIEVEMENT_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsAchievements() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsAchievements(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		counters = {
			order = 2,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_COUNTER"],
			desc = AL["MAP_TOOLTIPS_COUNTER_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsCounters() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsCounters(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		notes = {
			order = 3,
			type = "toggle",
			name = AL["CHAT_TOOLTIPS_NOTES"],
			desc = AL["CHAT_TOOLTIPS_NOTES_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsNotes() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsNotes(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		loot = {
			order = 4,
			type = "toggle",
			name = AL["CHAT_TOOLTIPS_LOOT"],
			desc = AL["CHAT_TOOLTIPS_LOOT_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsLoot() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsLoot(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		lastTimeSeen = {
			order = 5,
			type = "toggle",
			name = AL["CHAT_TOOLTIPS_SEEN"],
			desc = AL["CHAT_TOOLTIPS_SEEN_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsSeen() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsSeen(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
		commands = {
			order = 6,
			type = "toggle",
			name = AL["CHAT_TOOLTIPS_COMMANDS"],
			desc = AL["CHAT_TOOLTIPS_COMMANDS_DESC"],
			get = function() return RSConfigDB.IsShowingChatTooltipsCommands() end,
			set = function(_, value)
				RSConfigDB.SetShowingChatTooltipsCommands(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
	}
end

local function GetLootAchievementOptions()
	return {
		lootAchievementsScale = {
			order = 1,
			type = "range",
			name = AL["CHAT_TOOLTIPS_LOOT_ACHIEVEMENT_SCALE"],
			desc = AL["CHAT_TOOLTIPS_LOOT_ACHIEVEMENT_SCALE_DESC"],
			min	= 0.1,
			max	= 1.5,
			step = 0.05,
			get = function() return RSConfigDB.GetChatLootAchievTooltipsScale() end,
			set = function(_, value)
				RSConfigDB.SetChatLootAchievTooltipsScale(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingChatMessages() end,
		},
	}
end

local function GetOptions()
	return {
		messages = RSSettingsSections.Group(1, AL["DESIGNER_CHAT_MESSAGES"], GetMessageOptions()),
		linkColors = RSSettingsSections.Group(2, AL["CHAT_LINK_COLORS"], GetLinkColorOptions()),
		tooltips = RSSettingsSections.Group(3, AL["CHAT_TOOLTIPS"], GetTooltipOptions()),
		lootAchievements = RSSettingsSections.Group(4, AL["CHAT_TOOLTIPS_LOOT_ACHIEVEMENT"], GetLootAchievementOptions()),
	}
end

---============================================================================
-- Preview
---============================================================================

local function CreateChatLines(parent)
	local chat = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	chat:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", RSSettingsSections.PREVIEW_MARGIN, RSSettingsSections.PREVIEW_MARGIN)
	chat:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -RSSettingsSections.PREVIEW_MARGIN, RSSettingsSections.PREVIEW_MARGIN)
	chat:SetHeight(92)
	chat:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	chat:SetBackdropColor(0, 0, 0, 0.5)
	chat:SetBackdropBorderColor(0.3, 0.3, 0.32, 1)
	chat.lines = {}
	for i = 1, 3 do
		chat.lines[i] = chat:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
		chat.lines[i]:SetPoint("TOPLEFT", chat, "TOPLEFT", 10, 14 - i * 24)
		chat.lines[i]:SetPoint("RIGHT", chat, "RIGHT", -10, 0)
		chat.lines[i]:SetJustifyH("LEFT")
	end
	return chat
end

local function ShowPreview(preview)
	preview.Chat = preview.Chat or CreateChatLines(preview)
	local chat = preview.Chat
	chat:SetShown(RSConfigDB.IsDisplayingChatMessages())
	if (not RSConfigDB.IsDisplayingChatMessages()) then
		return
	end

	for i, link in ipairs({
		{ RSConfigDB.GetChatLinkColorNpc(), RSNpcDB.GetNpcName(RSConstants.PREVIEW_NPC_ID) or RSConstants.PREVIEW_NPC_NAME },
		{ RSConfigDB.GetChatLinkColorContainer(), AL["DESIGNER_PREVIEW_CONTAINER"] },
		{ RSConfigDB.GetChatLinkColorEvent(), AL["DESIGNER_PREVIEW_EVENT"] },
	}) do
		chat.lines[i]:SetText(RSLogger:GetMessageText(string.format(AL["ALARM_MESSAGE"], string.format("|cff%s[%s]|r", link[1], link[2]))))
	end
	local sample = { note = AL["DESIGNER_PREVIEW_NOTE"] }
	RSTooltipPreview.Show(preview, "LinkTooltipPin", sample, RSTooltip.ShowLinkTooltip, true, RSConfigDB.IsShowingChatTooltipsLoot(), chat:GetHeight() + RSSettingsSections.PREVIEW_MARGIN * 2)
end

local function HidePreview(preview)
	RSTooltipPreview.Hide(preview)
	preview.Chat:Hide()
end

RSSettingsSections.Add("chat", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
