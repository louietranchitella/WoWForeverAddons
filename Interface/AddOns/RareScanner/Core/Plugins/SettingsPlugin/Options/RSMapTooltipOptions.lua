-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSTooltipPreview = private.ImportLib("RareScannerTooltipPreview")

-- RareScanner service libraries
local RSTooltip = private.ImportLib("RareScannerTooltip")

local function GetOptions()
	return {
		scale = {
			order = 1,
			type = "range",
			name = AL["MAP_TOOLTIPS_SCALE"],
			desc = AL["MAP_TOOLTIPS_SCALE_DESC"],
			min	= 0.1,
			max	= 1.5,
			step = 0.05,
			get = function() return RSConfigDB.GetWorldMapTooltipsScale() end,
			set = function(_, value)
				RSConfigDB.SetWorldMapTooltipsScale(value)
			end,
			width = "full",
		},
		blizzardIconsNote = {
			order = 0.5,
			type = "description",
			name = string.format(AL["DESIGNER_BLIZZARD_ICONS_NOTE"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_GENERAL"], AL["DESIGNER_GROUP_MAP"], AL["DESIGNER_SECTION_BLIZZARDICONS"] })),
			arg = "blizzardIcons/supportIngameIcons",
			hidden = function() return RSConfigDB.IsSupportingMapIcons() end,
		},
		worldmapTooltips = {
			order = 1,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_WORLDMAP_ICONS"],
			desc = AL["MAP_TOOLTIPS_WORLDMAP_ICONS_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsOnIngameIcons() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsOnIngameIcons(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsSupportingMapIcons() end,
		},
		tooltipsExtraInfo = {
			order = 2,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_EXTRA_INFO"],
			desc = AL["MAP_TOOLTIPS_EXTRA_INFO_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsExtraInfo() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsExtraInfo(value)
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsShowingTooltipsOnIngameIcons() end,
		},
		achievementsInfo = {
			order = 3,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_ACHIEVEMENT"],
			desc = AL["MAP_TOOLTIPS_ACHIEVEMENT_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsAchievements() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsAchievements(value)
			end,
			width = "full",
		},
		notes = {
			order = 4,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_NOTES"],
			desc = AL["MAP_TOOLTIPS_NOTES_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsNotes() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsNotes(value)
			end,
			width = "full",
		},
		loot = {
			order = 5,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_LOOT"],
			desc = AL["MAP_TOOLTIPS_LOOT_DESC"],
			get = function() return RSConfigDB.IsShowingLootOnWorldMap() end,
			set = function(_, value)
				RSConfigDB.SetShowingLootOnWorldMap(value)
			end,
			width = "full",
		},
		lastTimeSeen = {
			order = 6,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_SEEN"],
			desc = AL["MAP_TOOLTIPS_SEEN_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsSeen() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsSeen(value)
			end,
			width = "full",
		},
		respawn = {
			order = 7,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_RESPAWN"],
			desc = AL["MAP_TOOLTIPS_RESPAWN_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsRespawn() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsRespawn(value)
			end,
			width = "full",
		},
		state = {
			order = 8,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_STATE"],
			desc = AL["MAP_TOOLTIPS_STATE_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsState() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsState(value)
			end,
			width = "full",
		},
		counters = {
			order = 9,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_COUNTER"],
			desc = AL["MAP_TOOLTIPS_COUNTER_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsCounters() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsCounters(value)
			end,
			width = "full",
		},
		commands = {
			order = 10,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_COMMANDS"],
			desc = AL["MAP_TOOLTIPS_COMMANDS_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsCommands() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsCommands(value)
			end,
			width = "full",
		},
		filterState = {
			order = 11,
			type = "toggle",
			name = AL["MAP_TOOLTIPS_FILTER_STATE"],
			desc = AL["MAP_TOOLTIPS_FILTER_STATE_DESC"],
			get = function() return RSConfigDB.IsShowingTooltipsFilterState() end,
			set = function(_, value)
				RSConfigDB.SetShowingTooltipsFilterState(value)
			end,
			width = "full",
		},
		lootAchievements = RSSettingsSections.Group(12, AL["MAP_TOOLTIPS_LOOT_ACHIEVEMENT"], {
			lootAchievementsScale = {
				order = 1,
				type = "range",
				name = AL["MAP_TOOLTIPS_LOOT_ACHIEVEMENT_SCALE"],
				desc = AL["MAP_TOOLTIPS_LOOT_ACHIEVEMENT_SCALE_DESC"],
				min	= 0.1,
				max	= 1.5,
				step = 0.05,
				get = function() return RSConfigDB.GetWorldMapLootAchievTooltipsScale() end,
				set = function(_, value)
					RSConfigDB.SetWorldMapLootAchievTooltipsScale(value)
				end,
				width = "full"
			},
			lootAchievementsPosition = {
				order = 2,
				type = "select",
				name = AL["MAP_TOOLTIPS_LOOT_ACHIEVEMENT_POSITION"],
				desc = AL["MAP_TOOLTIPS_LOOT_ACHIEVEMENT_POSITION_DESC"],
				values = private.TOOLTIP_POSITIONS,
				get = function() return RSConfigDB.GetWorldMapLootAchievTooltipPosition() end,
				set = function(_, value)
					RSConfigDB.SetWorldMapLootAchievTooltipPosition(value)
				end,
				width = "full"
			},
		}),
	}
end

---============================================================================
-- Preview
---============================================================================

local function ShowPreview(preview)
	local sample = {
		note = AL["DESIGNER_PREVIEW_NOTE"],
		killedRespawnTime = time() + 5400,
		filterType = RSConstants.ENTITY_FILTER_ALERTS,
	}
	RSTooltipPreview.Show(preview, "MapTooltipPin", sample, RSTooltip.ShowSimpleTooltip, false, RSConfigDB.IsShowingLootOnWorldMap(), RSSettingsSections.PREVIEW_MARGIN)
end

local HidePreview = RSTooltipPreview.Hide

RSSettingsSections.Add("mapTooltips", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
