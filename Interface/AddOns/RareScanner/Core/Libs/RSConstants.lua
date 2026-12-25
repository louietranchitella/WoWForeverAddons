-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSConstants = private.NewLib("RareScannerConstants")

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- RareScanner general libraries
local RSTextTags = private.ImportLib("RareScannerTextTags")

---============================================================================
-- DEBUG MODE
---============================================================================

RSConstants.DEBUG_MODE = false
RSConstants.DEBUG_ATLAS_VIGNETTE = false


-- Use this constant to logger information about an specific entity while
-- displaying on the map. This is handy to find bugs in the POI filters
RSConstants.MAP_ENTITY_ID = nil

-- Use this constant to logger information about an specific item whie
-- displaying on the loot bar under the main button or the map. This is handy to find bugs
-- with the loot filters
RSConstants.LOOT_ITEM_ID = nil

---============================================================================
-- Current versions
---============================================================================

RSConstants.CURRENT_DB_VERSION = 13
RSConstants.CURRENT_LOOT_DB_VERSION = 30

---============================================================================
-- Current maps (newer)
---============================================================================

RSConstants.CURRENT_MAP_ID = 1414 -- Kalimndor
RSConstants.CURRENT_SUBMAP_ID = 1411 -- Durotar

---============================================================================
-- Default filtered entities by version
---============================================================================

RSConstants.DEFAULT_FILTERED_ENTITIES = {
	version = 1,
	containers = {}
}

---============================================================================
-- Special events
---============================================================================

RSConstants.EVENTS = {
	-- [RareScanner_EVENTID] = true|false|holidayTextureID;

}

---============================================================================
-- Mini events
---============================================================================

RSConstants.FACTION_LIBRARIAN_MINIEVENT = 1

-- Minievents that will have an option to filter/unfilter the icons from the worldmap
RSConstants.MINIEVENTS_WORLDMAP_FILTERS = {
	[RSConstants.FACTION_LIBRARIAN_MINIEVENT] = { active = true, containers = true, mapIDs = {1413,1416,1417,1418,1419,1420,1421,1422,1423,1425,1427,1428,1429,1431,1432,1434,1435,1436,1437,1439,1441,1442,1443,1444,1445,1446,1447,1448,1452,1454,1455,2521,100039}, atlas = "Class", text = AL["MAP_MENU_MINIEVENT_FACTION_LIBRARIAN"] };
}

if (RSTextTags) then
	for _, minieventData in pairs (RSConstants.MINIEVENTS_WORLDMAP_FILTERS) do
		if (minieventData.text) then
			minieventData.text = RSTextTags.ParseText(minieventData.text)
		end
	end
end

---============================================================================
-- Timers
---============================================================================

RSConstants.CHECK_RESET_RECENTLY_SEEN_TIMER = 5 --5 seconds
RSConstants.RECENTLY_SEEN_RESET_TIMER = 120 --2 minutes
RSConstants.RECENTLY_SEEN_INSTANCE_RESET_TIMER = 120 * 15 --30 minutes
RSConstants.RECENTLY_SEEN_PING_ANIMATION_TIMER = 5 --5 seconds
RSConstants.CACHE_ALL_COMPLETED_QUEST_IDS_TIMER = 60 --1 minute
RSConstants.FIND_HIDDEN_QUESTS_TIMER = 5 --5 seconds after killing a NPC or opening a container
RSConstants.CHECK_RESPAWN_THRESHOLD = 150 --2.5 minutes
RSConstants.CHECK_RESPAWN_TIMER = 60 --1 minute
RSConstants.CHECK_RESET_NOTIFICATIONS_TIMER = 10 --10 seconds
RSConstants.CHECK_TARGETS_TIMER = 1 --1 seconds
RSConstants.BUTTON_TIMER = 1 --1 seconds
RSConstants.PREFOUND_TIMER = 5 --5 seconds

---============================================================================
-- Collections enumerators
---============================================================================

RSConstants.ITEM_SOURCE = {
	NPC = 1,
	CONTAINER = 2
}

RSConstants.ITEM_TYPE = {
	UNKNOWN = 0,
	APPEARANCE = 1,
	TOY = 2,
	PET = 3,
	MOUNT = 4,
	CUSTOM = "c%s"
}

---============================================================================
-- Types of entity by map (used in MapEntitiesTables)
---============================================================================

RSConstants.MAP_ENTITY_NPC = 1
RSConstants.MAP_ENTITY_CONTAINER = 2
RSConstants.MAP_ENTITY_EVENT = 3

---============================================================================
-- Types of entity filters
---============================================================================

RSConstants.ENTITY_FILTER_ALL = 1
RSConstants.ENTITY_FILTER_WORLDMAP = 2
RSConstants.ENTITY_FILTER_ALERTS = 3

---============================================================================
-- Explorer order by
---============================================================================

RSConstants.EXPLORER_ORDER_BY_NPC_LEVEL = 1
RSConstants.EXPLORER_ORDER_BY_ALPHABETICALLY = 2
RSConstants.EXPLORER_ORDER_BY_MISSING_COLLECTIBLE = 3
RSConstants.EXPLORER_ORDER_BY_FAVOURITE = 4

---============================================================================
-- Events when adding animations to the world map
---============================================================================

RSConstants.MAP_ANIMATIONS_ON_FOUND = 1
RSConstants.MAP_ANIMATIONS_ON_CLICK = 2
RSConstants.MAP_ANIMATIONS_ON_BOTH = 3

---============================================================================
-- Order of the loot in the tooltips and the loot bar
---============================================================================

RSConstants.LOOT_ORDER_UPGRADE = 1
RSConstants.LOOT_ORDER_QUALITY = 2
RSConstants.LOOT_ORDER_DROP_CHANCE = 3

---============================================================================
-- Tracking systems
---============================================================================

RSConstants.TRACKING_SYSTEM = {
	VIGNETTE = 1,
	NAMEPLATE_MOUSEOVER = 2,
	UNIT_TARGET = 3,
	CHAT_EMOTE = 4,
	AURA = 5,
	TOAST_EVENT = 6,
	SOFT_INTERACT = 7,
	CLASS_SKILL_TRACKING = 8
}

-- Fake NPC ID for the rares found in dungeons with a secret GUID (only their classification and level are known)
RSConstants.DUNGEON_SECRET_RARE_ID = -1

---============================================================================
-- Addons default settings
---============================================================================

RSConstants.PROFILE_DEFAULTS = {
	profile = {
		general = {
			telemetry = true,
			rescanTimer = 5,
			scanRares = true,
			scanContainers = true,
			scanEvents = true,
			scanChatAlerts = true,
			scanInstances = true,
			scanOnTaxi = true,
			scanOnPetBattle = true,
			scanWorldmapVignette = true,
			scanWithMacro = true,
			scanWithMacroPerChar = false,
			macroGlow = true,
			scanSoftInteract = false,
			pingTarget = false,
			originalSoftInteractCVars = false,
			autoHideButtonInstances = false,
			ignoreCompletedEntities = true,
			showMaker = true,
			marker = 8,
			enableWaypointsSupport = false,
			autoWaypoints = false,
			enableTomtomSupport = false,
			autoTomtomWaypoints = false,
			showTomtomMinimapIcon = false,
			showTomtomWorldmapIcon = false,
			enableWaypointUISupport = false,
			autoWaypointUIWaypoints = false,
			wantedEnabled = false,
			wantedNotifyOtherMap = false,
			wantedNotifyUnwanted = false,
			wantedHostUnwanted = false
		},
		sound = {
			soundDisabled = false,
			soundObjectDisabled = false,
			soundChannel = "Master",
			soundVolumeLevel = 5,
			soundPlayed = "Horn",
			soundObjectPlayed = "PVP Horde",
			soundCustomFolder = "RareScannerSounds"
		},
		display = {
			displayButton = true,
			displayMiniature = true,
			displayButtonContainers = true,
			autoHideButton = 0,
			buttonTooltipsScale = 1,
			scale = 0.8,
			lockPosition = false,
			displayRaidWarning = true,
			flashWindowsTaskBar = true,
			displayChatMessage = true,
			chatWindowName = nil,
			displayTimestampChatMessage = true,
			enableNavigation = true,
			navigationLockEntity = false,
			minimapButton = {
				hide = false
			},
			worldmapButton = true
		},
		rareFilters = {
			defaultNpcFilterType = RSConstants.ENTITY_FILTER_ALL,
			filterWeeklyRep = false,
			filteredMinievents = {}
		},
		containerFilters = {
			defaultContainerFilterType = RSConstants.ENTITY_FILTER_ALL,
			filterAchievements = false,
			filterRepeatable = false,
			filteredMinievents = {}
		},
		eventFilters = {
			defaultEventFilterType = RSConstants.ENTITY_FILTER_ALL
		},
		zoneFilters = {
			defaultZoneFilterType = RSConstants.ENTITY_FILTER_ALL
		},
		collections = {
			filteredOnlyOnWorldMap = false,
			autoFilteringOnCollect = false,
			createProfileBackup = true,
			searchingPets = false,
			searchingMounts = false,
			searchingToys = false,
			searchingAppearances = false,
			searchingClassAppearances = false,
			searchingDecors = false,
			searchingMissingAchievementCriteria = true,
			showFiltered = true,
			showDead = true,
			showFavourites = true,
			showNotFavourites = true,
			showWanted = true,
			showNotWanted = true,
			explorerOrderBy = RSConstants.EXPLORER_ORDER_BY_NPC_LEVEL,
			showWithoutCollectibles = true,
			ignoreMissingCollectibles = true,
			showNpcs = true,
			lootHideNonUpgrades = false,
			lootOnlyEquipable = false,
			lootCollapsed = false,
			lootOnlyUsable = false,
			lootOnlyMyLevel = false,
			lootShowFiltered = true,
			showContainers = true,
			lockingMap = false
		},
		map = {
			displayNpcIcons = true,
			displayNotDiscoveredNpcIcons = true,
			displayAlreadyKilledNpcIcons = false,
			displayWeeklyRepNpcIcons = true,
			displayProfessionRaresNpcIcons = true,
			displayAchievementRaresNpcIcons = true,
			displayMinieventsNpcIcons = { false },
			displayCustomGroupNpcIcons = {},
			displayOtherRaresNpcIcons = true,
			displayRenownRaresNpcIcons = false,
			displayContainerIcons = true,
			displayAlreadyOpenedContainersIcons = false,
			displayNotDiscoveredContainerIcons = true,
			displayNotTrackeableContainerIcons = true,
			displayAchievementContainerIcons = true,
			displayProfessionContainerIcons = true,
			displayOtherContainerIcons = true,
			displayRenownContainerIcons = false,
			displayEventIcons = true,
			displayNotDiscoveredEventIcons = true,
			disableLastSeenFilter = false,
			displayFriendlyNpcIcons = false,
			displayOldNotDiscoveredMapIcons = true,
			displayAlreadyCompletedEventIcons = false,
			supportMapIcons = true,
			displayFilteredIngameMapIcons = true,
			playerPinOntop = false,
			maxSeenTime = 0,
			maxSeenTimeContainer = 0,
			maxSeenTimeEvent = 5,
			scale = 0.8,
			minimapscale = 0.7,
			npcIconStyle = 0,
			containerIconStyle = 0,
			eventIconStyle = 0,
			showingWorldMapSearcher = true,
			cleanWorldMapSearcherOnChange = true,
			displayMinimapIcons = true,
			ignoreWmOnMinimap = false,
			waypointIngame = true,
			waypointTomtom = false,
			waypointWaypointUI = false,
			tooltipsScale = 1.0,
			tooltipsOnIngameIcons = true,
			tooltipsAchievements = true,
			tooltipsNotes = true,
			tooltipsState = true,
			tooltipsCounters = true,
			tooltipsSeen = true,
			tooltipsRespawn = false,
			tooltipsCommands = true,
			tooltipsExtraInfo = true,
			tooltipsFilterState = true,
			lootAchievTooltipsScale = 0.7,
			lootAchievementsPosition = "ANCHOR_LEFT",
			overlayMaxColours = 10,
			overlayBorderThickness = 1.5,
			overlayColour1 = { 1, 0.2, 1 },
			overlayColour2 = { 0.23, 0.943, 1 },
			overlayColour3 = { 0.98, 0.99, 0.19 },
			overlayColour4 = { 0, 0.12, 1 },
			overlayColour5 = { 0.317, 1, 0.1 },
			overlayColour6 = { 1, 0.35, 0.11 },
			overlayColour7 = { 0.08, 0.55, 1 },
			overlayColour8 = { 0.18, 1, 0.42 },
			overlayColour9 = { 1, 0.04, 0.4 },
			overlayColour10 = { 0.4, 0.007, 1 },
			animationNpcs = true,
			animationNpcsType = RSConstants.MAP_ANIMATIONS_ON_BOTH,
			animationContainers = true,
			animationContainersType = RSConstants.MAP_ANIMATIONS_ON_CLICK,
			animationEvents = true,
			animationEventsType = RSConstants.MAP_ANIMATIONS_ON_CLICK,
			animationVignettes = true,
			highlightReputation = true,
			autoGuidanceIcons = true,
			displayMinimapRoute = true,
			displayRouteArrows = true,
			routeColour = { 0.2, 0.8, 1.0 },
			routeLineThickness = 2
		},
		loot = {
			filteredLootCategories = {},
			filteredItems = {},
			displayLoot = true,
			displayLootOnMap = true,
			lootTooltipPosition = "ANCHOR_LEFT",
			lootMinQuality = 0,
			filterNotEquipableItems = false,
			filterNotUsable = false,
			filterByExplorerResults = false,
			showingMissingMounts = true,
			showingMissingPets = true,
			showingMissingToys = true,
			showingMissingAppearances = true,
			showingMissingClassAppearances = true,
			showingMissingDecors = true,
			numItems = 10,
			numItemsPerRow = 10,
			lootOrder = RSConstants.LOOT_ORDER_UPGRADE,
			tooltipsCommands = true,
			tooltipsCanImogit = false,
			tooltipsTSM = true,
			tooltipsDropChance = true
		},
		chat = {
			waypointIngame = true,
			waypointTomtom = false,
			waypointWaypointUI = false,
			tooltipsScale = 1,
			tooltipsCounters = true,
			tooltipsAchievements = true,
			tooltipsNotes = true,
			tooltipsLoot = true,
			tooltipsSeen = true,
			tooltipsCommands = true,
			tooltipsFilterScale = 0.75,
			colorNpc = "85c1e9",
			colorContainer = "d7dbdd",
			colorEvent = "f7dc6f",
		}
	}
}

---============================================================================
-- Macro settings
---============================================================================

RSConstants.RARESCANNER_MACRO_NAME = "RS_MACRO"
RSConstants.RARESCANNER_MACRO_ICON = "Interface/Icons/Icon_upgradestone_rare"
RSConstants.RARESCANNER_MACRO_TARGET_DISTANCE_YARDS = 140
RSConstants.RARESCANNER_MACRO_UPDATE_NPCS_DISTANCE_YARDS = 40
RSConstants.RARESCANNER_MACRO_REFRESH_TIMER = 2 --seconds

---============================================================================
-- Name of the RareScanner's button
---============================================================================

RSConstants.RS_BUTTON_NAME = "RARESCANNER_BUTTON"

---============================================================================
-- Sounds
---============================================================================

RSConstants.DEFAULT_SOUNDS = {
	["Achievement Sound"] = "Interface\\AddOns\\RareScanner\\Media\\achievmentsound1-5.ogg",
	["Alarm Clock"] = "Interface\\AddOns\\RareScanner\\Media\\alarmclockwarning2-5.ogg",
	["Boat Docking"] = "Interface\\AddOns\\RareScanner\\Media\\boatdockedwarning-5.ogg",
	["Siege Engineer Weapon"] = "Interface\\AddOns\\RareScanner\\Media\\fx_ograid_siege_weaponmachine_warning-5.ogg",
	["PVP Alliance"] = "Interface\\AddOns\\RareScanner\\Media\\pvpwarningalliance-5.ogg",
	["PVP Horde"] = "Interface\\AddOns\\RareScanner\\Media\\pvpwarninghorde-5.ogg",
	["Ready Check"] = "Interface\\AddOns\\RareScanner\\Media\\readycheck-5.ogg",
	["Horn"] = "Interface\\AddOns\\RareScanner\\Media\\gruntling_horn_bb-5.ogg",
	["Event Wardrum Ogre"] = "Interface\\AddOns\\RareScanner\\Media\\Event_wardrum_ogre-5.ogg",
	["Level Up"] = "Interface\\AddOns\\RareScanner\\Media\\levelup2-5.ogg",
}

RSConstants.EXTERNAL_SOUND_FOLDER = "Interface\\AddOns\\%s\\%s"
RSConstants.ERROR_SOUND_CLOSE_ID = 567464 --(close), 567490 (open)
RSConstants.ERROR_SOUND_OPEN_ID = 567490 --(close), 567490 (open)

---============================================================================
-- CMD commands
---============================================================================

RSConstants.CMD_HELP = "help"
RSConstants.CMD_TOGGLE_MAP_ICONS = "tmi"
RSConstants.CMD_TOGGLE_ALERTS = "ta"
RSConstants.CMD_TOGGLE_RARES = "tr"
RSConstants.CMD_TOGGLE_RARES_ALERTS = "tra"
RSConstants.CMD_TOGGLE_EVENTS = "te"
RSConstants.CMD_TOGGLE_EVENTS_ALERTS = "tea"
RSConstants.CMD_TOGGLE_TREASURES = "tt"
RSConstants.CMD_TOGGLE_TREASURES_ALERTS = "tta"
RSConstants.CMD_TOGGLE_FILTER_REPEATABLE_TREASURES = "frt"
RSConstants.CMD_TOGGLE_SCANNING_WORLD_MAP_VIGNETTES = "swmv"
RSConstants.CMD_TOMTOM_WAYPOINT = "waypoint"
RSConstants.CMD_OPEN_EXPLORER = "explorer"
RSConstants.CMD_OPEN_SETTINGS = "settings"
RSConstants.CMD_RECENTLY_SEEN = "rseen"
RSConstants.CMD_IMPORT = "import"
RSConstants.CMD_MIDNIGHT_PRE_PATCH = "midnight"
RSConstants.CMD_ROUTE = "route"
RSConstants.CMD_ROUTE_CANCEL = "croute"
RSConstants.CMD_TELEMETRY = "telemetry"
RSConstants.CMD_TELEMETRY_STATS = "stats"
RSConstants.CMD_TELEMETRY_STATS_RESET = "stats reset"
RSConstants.CMD_TELEMETRY_PROPOSALS = "proposals"
RSConstants.CMD_TELEMETRY_SIMSYNC = "simsync"
RSConstants.CMD_TELEMETRY_SIMSYNC_CLEAR = "simsync clear"
RSConstants.CMD_TELEMETRY_SYNC = "sync"
RSConstants.CMD_TELEMETRY_EXPORT = "export"

---============================================================================
-- AtlasNames
---============================================================================

RSConstants.NPC_VIGNETTE = "VignetteKill"
RSConstants.NPC_VIGNETTE_ELITE = "VignetteKillElite"
RSConstants.NPC_LEGION_VIGNETTE = "DemonInvasion5"
RSConstants.NPC_NAZJATAR_VIGNETTE = "nazjatar-nagaevent"
RSConstants.NPC_WARFRONT_NEUTRAL_HERO_VIGNETTE = "Warfront-NeutralHero"
RSConstants.NPC_TORMENTORS_VIGNETTE = "Tormentors-Boss"
RSConstants.NPC_DIABLO_GOBLIN = "BuildanAbomination-32x32"
RSConstants.NPC_WARLOCK_PORTAL_GOBLIN = "WarlockPortal-Yellow-32x32"
RSConstants.NPC_VIGNETTE_BOSS = "vignettekillboss"

RSConstants.CONTAINER_VIGNETTE = "VignetteLoot"
RSConstants.CONTAINER_ELITE_VIGNETTE = "VignetteLootElite"
RSConstants.CONTAINER_LOCKED_VIGNETTE = "vignetteloot-locked"
RSConstants.CONTAINER_ELITE_LOCKED_VIGNETTE = "vignettelootelite-locked"
RSConstants.CONTAINER_LORE_OBJECT = "loreobject-32x32"
RSConstants.CONTAINER_PVP_AIRPLANE_OBJECT = "Vehicle-Air-Occupied"
RSConstants.CONTAINER_PVP_FLAGS_OBJECT = "CrossedFlags"

RSConstants.EVENT_VIGNETTE = "VignetteEvent"
RSConstants.EVENT_ELITE_VIGNETTE = "VignetteEventElite"
RSConstants.EVENT_TORMENTORS_VIGNETTE = "Tormentors-Event"
RSConstants.EVENT_HORN = "minimap-genericevent-hornicon-small"

---============================================================================
-- SpellIDs
---============================================================================


---============================================================================
-- MapIDS
---============================================================================

RSConstants.ALL_ZONES_CUSTOM_NPC = 0
RSConstants.ALL_ZONES = "all"
RSConstants.UNKNOWN_ZONE_ID = 0
RSConstants.IGNORE_MAPS = { }
RSConstants.COSMIC = 946
RSConstants.AZEROTH = 947
RSConstants.MAPS_WITHOUT_WARBAND_REPUTATION = { }
RSConstants.CONTINENTS_WARBAND_REPUTATION = { }
RSConstants.MAPS_TRACK_EVENT_HORNS = { }
RSConstants.INSTANCE_CONTINENTS = { 9997 } -- Dungeons and raids
RSConstants.EXPLORER_OWN_SECTION_CONTINENTS = { 9997 } -- Dungeons

---============================================================================
-- Entity IDs
---============================================================================

RSConstants.CONTAINERS_WITHOUT_VIGNETTE = { }
RSConstants.CONTAINER_WITH_NPC_VIGNETTE = { }
RSConstants.IGNORE_NPCS_REPUTATION = { }
RSConstants.WORLDBOSSES = { }

-- NPCs that spawn after completing an event
RSConstants.NPCS_WITH_PRE_EVENT = {
	-- EVENTID = NPCID
}

-- Contains that spawn after completing an event
RSConstants.CONTAINERS_WITH_PRE_EVENT = {
	-- EVENTID = CONTAINERID
}

-- NPCs that spawn after killing another NPC
RSConstants.NPCS_WITH_PRE_NPCS = {

}

RSConstants.IGNORED_VIGNETTES_NPCS = { 471 }
RSConstants.IGNORED_VIGNETTES_CONTAINERS = {  }
RSConstants.IGNORED_FRIENDLY_NPCS = { }
RSConstants.NPCS_WITH_EVENT_VIGNETTE = { }
RSConstants.NPCS_WITH_CONTAINER_VIGNETTE = { }
RSConstants.CONTAINERS_WITH_NPC_VIGNETTE = { }
RSConstants.CONTAINERS_WITH_EVENT_VIGNETTE = { }
RSConstants.EVENTS_WITH_NPC_VIGNETTE = { }
RSConstants.NPCS_WITH_MULTIPLE_SPAWNS = { }
RSConstants.IGNORED_TRACKING_SYSTEMS_NOT_VIGNETTE = { }
RSConstants.CONTAINERS_BATTERED_CHESTS = {106318,106319,2843,2849}
RSConstants.CONTAINERS_LIBRARIAN_FACTIONS = {207972,386691,386759,405879,407566,408014,409496,409501,409562,409692,409700,409711,409717,409731,409735,410299,421526,423895,423896,423897,423898,423899,423900,441247,441248,441249,441250,441251,441252,441253,441254,463207,463208,463209,463211,463212,463213,463214}
RSConstants.CONTAINERS_SOLID_CHESTS = {2852,2855,153454,2850,153453,4149,2857,153451}
RSConstants.CONTAINERS_ALLIANCE_CHESTS = {4096,3715,111095,105581,105579}

---============================================================================
-- Custom NPCs
---============================================================================

RSConstants.DEFAULT_GROUP = 0

---============================================================================
-- TSM
---============================================================================

RSConstants.TSM_SOURCES = { "DBMinBuyout", "DBMarket", "DBRegionMarketAvg" }

---============================================================================
-- Eternal states
---============================================================================

RSConstants.ETERNAL_DEATH = -1
RSConstants.ETERNAL_OPENED = -1
RSConstants.ETERNAL_COMPLETED = -1
RSConstants.ETERNAL_COLLECTED = -1

---============================================================================
-- Textures
---============================================================================

RSConstants.TEXTURE_PATH = "Interface\\AddOns\\RareScanner\\Media\\Icons\\%s.blp"
RSConstants.DUNGEON_MAP_TEXTURE_PATH = "Interface\\AddOns\\RareScanner\\Media\\DungeonMaps\\%s.blp"
RSConstants.DUNGEON_MAP_MAX_SIZE = 0.8 -- part of the explorer map that the dungeon maps can fill
RSConstants.DUNGEON_MAP_MAX_SCALE = 2 -- the small dungeon maps aren't enlarged more than this
RSConstants.ADDON_ICON_TEXTURE_FILE = "OriginalSkull"
RSConstants.ICONS_ATLAS_FILE = "MapIcons"
RSConstants.GUIDE_TRANSPORT_FILE = "Transport"
RSConstants.GUIDE_ENTRANCE_FILE = "Entrance"
RSConstants.GUIDE_FLAG_FILE = "Flag"
RSConstants.GUIDE_DOT_FILE = "Dot"
RSConstants.GUIDE_STEP1_FILE = "Number1"
RSConstants.GUIDE_STEP2_FILE = "Number2"
RSConstants.GUIDE_STEP3_FILE = "Number3"
RSConstants.GUIDE_STEP4_FILE = "Number4"
RSConstants.GUIDE_STEP5_FILE = "Number5"
RSConstants.GUIDE_STEP6_FILE = "Number6"
RSConstants.GUIDE_STEP7_FILE = "Number7"
RSConstants.GUIDE_STEP8_FILE = "Number8"
RSConstants.GUIDE_STEP9_FILE = "Number9"
RSConstants.PROFFESION_ICON_ATLAS = "Professions-Crafting-Orders-Icon"
RSConstants.ACHIEVEMENT_ICON_ATLAS = "UI-Achievement-Shield-2"
RSConstants.PRIMAL_STORM_ICON_ATLAS = "ElementalStorm-Lesser-Water"
RSConstants.NOT_TRACKABLE_ICON_ATLAS = "Islands-MarkedArea"

RSConstants.ADDON_ICON_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.ADDON_ICON_TEXTURE_FILE);
RSConstants.ICONS_ATLAS = string.format(RSConstants.TEXTURE_PATH, RSConstants.ICONS_ATLAS_FILE);
RSConstants.ICONS_ATLAS_SIZE = 1024
RSConstants.ICONS_ATLAS_CELL_SIZE = 64
RSConstants.ICON_STYLE_ORIGINAL = 0
RSConstants.NUM_ICON_STYLES = 11

-- Columns of the atlas (each row is a style)
RSConstants.NORMAL_NPC_ICON = 0
RSConstants.RED_NPC_ICON = 1
RSConstants.PINK_NPC_ICON = 2
RSConstants.BLUE_NPC_ICON = 3
RSConstants.LIGHT_BLUE_NPC_ICON = 4
RSConstants.PURPLE_NPC_ICON = 5
RSConstants.NORMAL_CONTAINER_ICON = 6
RSConstants.RED_CONTAINER_ICON = 7
RSConstants.PINK_CONTAINER_ICON = 8
RSConstants.BLUE_CONTAINER_ICON = 9
RSConstants.LIGHT_GREEN_CONTAINER_ICON = 10
RSConstants.NORMAL_EVENT_ICON = 11
RSConstants.RED_EVENT_ICON = 12
RSConstants.PINK_EVENT_ICON = 13
RSConstants.BLUE_EVENT_ICON = 14

RSConstants.OVERLAY_ZONE_JOIN_DISTANCE = 0.025 -- spots closer than this (part of the map width) are joined in a zone
RSConstants.OVERLAY_ZONE_PADDING = 0.0055 -- distance from the outer spots to the border
RSConstants.OVERLAY_ZONE_SPOT_RADIUS = 0.004 -- containers: a circle per spot
RSConstants.OVERLAY_ZONE_CELL = 0.0015 -- precision of the zone
RSConstants.OVERLAY_ZONE_FILL_ALPHA = 0.25
RSConstants.OVERLAY_ZONE_BORDER_ALPHA = 0.6
RSConstants.OVERLAY_ZONE_BORDER_MAP_WIDTH = 1000 -- width of the map in the screen with the whole border, thinner in smaller maps
RSConstants.OVERLAY_ZONE_BORDER_MAX_ZOOM_SCALE = 2 -- the border grows with the zoom like the icons, up to this scale
RSConstants.OVERLAY_ZONE_MINIMAP_BORDER_SCALE = 1.5 -- the border of the minimap looks like the one of the big world map
RSConstants.OVERLAY_ZONE_EXPLORER_COLOUR = { 0.2, 1, 1 } -- cyan, visible over the colours of the maps
RSConstants.OVERLAY_ZONE_GLOW_WIDTH = 0.003 -- glow outside of the border (part of the map width)
RSConstants.OVERLAY_ZONE_GLOW_ALPHA = 0.2
RSConstants.GUIDE_TRANSPORT_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_TRANSPORT_FILE);
RSConstants.GUIDE_ENTRANCE_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_ENTRANCE_FILE);
RSConstants.GUIDE_FLAG_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_FLAG_FILE);
RSConstants.GUIDE_DOT_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_DOT_FILE);
RSConstants.GUIDE_STEP1_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP1_FILE);
RSConstants.GUIDE_STEP2_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP2_FILE);
RSConstants.GUIDE_STEP3_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP3_FILE);
RSConstants.GUIDE_STEP4_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP4_FILE);
RSConstants.GUIDE_STEP5_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP5_FILE);
RSConstants.GUIDE_STEP6_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP6_FILE);
RSConstants.GUIDE_STEP7_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP7_FILE);
RSConstants.GUIDE_STEP8_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP8_FILE);
RSConstants.GUIDE_STEP9_TEXTURE = string.format(RSConstants.TEXTURE_PATH, RSConstants.GUIDE_STEP9_FILE);

---============================================================================
-- Guide constants
---============================================================================

RSConstants.TRANSPORT = "T"
RSConstants.ENTRANCE = "E"
RSConstants.PATH_START = "P"
RSConstants.FLAG = "F"
RSConstants.DOT = "D"
RSConstants.STEP1 = "1"
RSConstants.STEP2 = "2"
RSConstants.STEP3 = "3"
RSConstants.STEP4 = "4"
RSConstants.STEP5 = "5"
RSConstants.STEP6 = "6"
RSConstants.STEP7 = "7"

---============================================================================
-- Dialogs
---============================================================================

RSConstants.APPLY_COLLECTIONS_LOOT_FILTERS = "RARESCANNER_APPLY_COLLECTIONS_LOOT_FILTERS"
RSConstants.EXPLORER_FILTERING_DIALOG = "RARESCANNER_EXPLORER_FILTERING_DIALOG"
RSConstants.EXPLORER_SCAN_NOT_DONE = "RARESCANNER_EXPLORER_SCAN_NOT_DONE"
RSConstants.ITEM_LIST_VALIDATION_ERROR = "RARESCANNER_INFO_DIALOG"
RSConstants.ITEM_LIST_WRONG_IDS_ERROR = "RARESCANNER_ITEM_LIST_WRONG_IDS_ERROR"
RSConstants.DELETE_GROUP_CONFIRMATION = "RARESCANNER_DELETE_GROUP_CONFIRMATION"
RSConstants.CONFIRMATION_DIALOG = "RARESCANNER_CONFIRMATION_DIALOG"
RSConstants.RESET_ROUTE_CONFIRMATION = "RARESCANNER_RESET_ROUTE_CONFIRMATION"
RSConstants.WANTED_INTRO_DIALOG = "RARESCANNER_WANTED_INTRO_DIALOG"

---============================================================================
-- Explorer filters
---============================================================================

RSConstants.EXPLORER_FILTER_DROP_MOUNTS = 1
RSConstants.EXPLORER_FILTER_DROP_PETS = 2
RSConstants.EXPLORER_FILTER_DROP_TOYS = 3
RSConstants.EXPLORER_FILTER_DROP_APPEARANCES = 4
RSConstants.EXPLORER_FILTER_DROP_CLASS_APPEARANCES = 10
RSConstants.EXPLORER_FILTER_DROP_DECOR = 11
RSConstants.EXPLORER_FILTER_DROP_CUSTOM = "c%s"
RSConstants.EXPLORER_FILTER_ACHIEVEMENT_CRITERIA = 5
RSConstants.EXPLORER_FILTER_DEAD = 6
RSConstants.EXPLORER_FILTER_FILTERED = 7
RSConstants.EXPLORER_FILTER_WITHOUT_COLLECTIBLES = 8
RSConstants.EXPLORER_FILTER_IGNORE_COLLECTIBLES = 14
RSConstants.EXPLORER_FILTER_TYPE_NPC = 12
RSConstants.EXPLORER_FILTER_TYPE_CONTAINER = 13
RSConstants.EXPLORER_FILTER_FAVOURITES = 15
RSConstants.EXPLORER_FILTER_NOT_FAVOURITES = 16
RSConstants.EXPLORER_FILTER_WANTED = 17
RSConstants.EXPLORER_FILTER_NOT_WANTED = 18

---============================================================================
-- Others
---============================================================================

RSConstants.RAID_WARNING_SHOWING_TIME = 3
RSConstants.MINIMUM_DISTANCE_PINS_WORLD_MAP = 0.005
RSConstants.TOOLTIP_MAX_WIDTH = 300
RSConstants.NPC_BOSS_LEVEL = -1 -- NPCs without level (bosses)
-- Creature type (same IDs as the game) -> icon. Battle pet icons, and our own for the types without one
local PET_ICON = "|TInterface\\PetBattles\\PetIcon-%s:16:16:0:0:128:256:102:63:129:168|t"
local CREATURE_ICON = "|TInterface\\AddOns\\RareScanner\\Media\\Icons\\Creature%s.tga:16:16|t"
RSConstants.NPC_CREATURE_TYPE_ICONS = {
	[1] = string.format(PET_ICON, "Beast"),
	[2] = string.format(PET_ICON, "Dragon"),
	[3] = string.format(CREATURE_ICON, "Demon"),
	[4] = string.format(PET_ICON, "Elemental"),
	[5] = string.format(CREATURE_ICON, "Giant"),
	[6] = string.format(PET_ICON, "Undead"),
	[7] = string.format(PET_ICON, "Humanoid"),
	[8] = string.format(PET_ICON, "Critter"),
	[9] = string.format(PET_ICON, "Mechanical"),
	[15] = string.format(CREATURE_ICON, "Aberration"),
}
RSConstants.LOOT_DEFAULT_DROP_CHANCE = 0.1 -- Drop chance (%) of the items without a known one
RSConstants.TOOLTIP_MIN_WIDTH = 100

---============================================================================
-- Auxiliar functions
---============================================================================

function RSConstants.IsScanneableAtlas(atlasName)
	return RSConstants.IsEventAtlas(atlasName) or RSConstants.IsNpcAtlas(atlasName) or RSConstants.IsContainerAtlas(atlasName)
end

function RSConstants.IsEventAtlas(atlasName)
	return atlasName == RSConstants.EVENT_VIGNETTE or atlasName == RSConstants.EVENT_ELITE_VIGNETTE or atlasName == RSConstants.EVENT_TORMENTORS_VIGNETTE or atlasName == RSConstants.EVENT_HORN
end

function RSConstants.IsNpcAtlas(atlasName)
	return atlasName == RSConstants.NPC_VIGNETTE or atlasName == RSConstants.NPC_LEGION_VIGNETTE or atlasName == RSConstants.NPC_VIGNETTE_ELITE or atlasName == RSConstants.NPC_NAZJATAR_VIGNETTE or atlasName == RSConstants.NPC_WARFRONT_NEUTRAL_HERO_VIGNETTE or atlasName == RSConstants.NPC_TORMENTORS_VIGNETTE or atlasName == RSConstants.NPC_WARLOCK_PORTAL_GOBLIN
end

function RSConstants.IsContainerAtlas(atlasName)
	return atlasName == RSConstants.CONTAINER_VIGNETTE or atlasName == RSConstants.CONTAINER_ELITE_VIGNETTE or atlasName == RSConstants.CONTAINER_LOCKED_VIGNETTE or atlasName == RSConstants.CONTAINER_ELITE_LOCKED_VIGNETTE or atlasName == RSConstants.CONTAINER_LORE_OBJECT or atlasName == RSConstants.CONTAINER_PVP_AIRPLANE_OBJECT or atlasName == RSConstants.CONTAINER_PVP_FLAGS_OBJECT
end

function RSConstants.IsContainerPvpAtlas(atlasName)
	return atlasName == RSConstants.CONTAINER_PVP_AIRPLANE_OBJECT or atlasName == RSConstants.CONTAINER_PVP_FLAGS_OBJECT
end

---============================================================================
-- Telemetry. These values are not meant to be changed
---============================================================================

RSConstants.DEBUG_TELEMETRY_LOOPBACK = false -- Processes the own messages, to test the communications without other players

-- Telemetry limits (in seconds, except the sample limits)
RSConstants.TELEMETRY_VERSION = 4 -- 4: the samples with the offline gap are marked, so the data of the version 3 (without the mark) is discarded
RSConstants.TELEMETRY_MIN_RESPAWN_SECONDS = 30
RSConstants.TELEMETRY_MAX_RESPAWN_SECONDS = 604800 -- 7 days
RSConstants.TELEMETRY_MAX_SAMPLES_PER_NPC = 50
RSConstants.TELEMETRY_MIN_SAMPLES_MAX_FILTER = 6 -- respawns needed to ignore the maximums that are too far from the median
RSConstants.TELEMETRY_MAX_FILTER_FACTOR = 1.5 -- the maximums above the median multiplied by this are ignored
RSConstants.TELEMETRY_MIN_FILTER_DIVISOR = 3 -- the minimums below the median divided by this are ignored
RSConstants.TELEMETRY_IGNORED_CONTINENTS = { 9997, 9996, 9994, 9993 } -- Dungeons, raids, expedition islands and delves: their rares don't have a respawn time
RSConstants.TELEMETRY_SESSION_BREAK_SECONDS = 15 -- the time offline that ends a session of the game (a reload is shorter, a restart is longer)
RSConstants.TELEMETRY_MAX_SEEN_GUIDS = 300 -- creatures remembered in a session to know which ones are new
RSConstants.TELEMETRY_OFFLINE_MIN_SECONDS = 60 -- the offline time shorter than this is not saved (quick reconnections)
RSConstants.TELEMETRY_OFFLINE_GAP_SECONDS = 1800 -- offline time between a death and a spawn that always makes the respawn unreliable (the samples are marked and not used for the estimation)
RSConstants.TELEMETRY_OFFLINE_GAP_RATIO = 0.5 -- it is also unreliable if the player was offline at least this part of the respawn measured
RSConstants.TELEMETRY_HEARTBEAT_SECONDS = 300 -- the last time online is saved every 5 minutes, in case the game closes badly
RSConstants.TELEMETRY_MAX_SAMPLES_PER_SENDER = 5 -- samples of a NPC in an answer of the sync, so it carries several NPCs
RSConstants.TELEMETRY_MAX_SAMPLES_PER_SENDER_SAVED = 15 -- samples of a NPC that are saved from the same sender (live samples never create exact respawns or schedules)
RSConstants.TELEMETRY_OVERDUE_GRACE_SECONDS = 300
RSConstants.TELEMETRY_STALE_RESPAWN_FACTOR = 2
RSConstants.TELEMETRY_STATIC_TOLERANCE_FACTOR = 2 -- samples must be between min / 2 and max * 2 of the database
RSConstants.TELEMETRY_MIN_SAMPLES_PROPOSAL = 5
RSConstants.TELEMETRY_CLOCK_TOLERANCE_SECONDS = 60 -- a creature that just spawned can be a bit ahead of the clock of the player

-- Telemetry communications
RSConstants.TELEMETRY_COMM_PREFIX = "RSTelemetry2"
RSConstants.TELEMETRY_COMM_SEND_DELAY = 3 -- seconds before sending, to group several items in one message
RSConstants.TELEMETRY_COMM_SEND_JITTER = 6 -- random seconds added, so players that see the same event don't all send it at once
RSConstants.TELEMETRY_COMM_MAX_LENGTH = 230 -- the limit of a message is 255 characters
RSConstants.TELEMETRY_COMM_MAX_RECEIVED_LENGTH = 255 -- longer messages are not ours: they are not even split
RSConstants.TELEMETRY_COMM_MAX_QUEUE = 40
RSConstants.TELEMETRY_COMM_MAX_ITEMS_PER_MINUTE = 40 -- per sender
RSConstants.TELEMETRY_COMM_MAX_ITEMS_PER_SECOND = 60 -- in total, no matter how many players send them
RSConstants.TELEMETRY_COMM_MAX_ERRORS = 5
RSConstants.TELEMETRY_HOOK_MAX_ERRORS = 5
RSConstants.TELEMETRY_MAX_RECENT_KILLS = 300

-- Synchronization with the guild when the player connects
RSConstants.TELEMETRY_SYNC_START_DELAY = 30 -- seconds after connecting before asking, to not ask while loading
RSConstants.TELEMETRY_SYNC_COOLDOWN = 1800 -- the player asks at most once every 30 minutes
RSConstants.TELEMETRY_SYNC_GROUP_DELAY = 5 -- seconds after joining a group before asking its members
RSConstants.TELEMETRY_SYNC_GROUP_COOLDOWN = 60 -- seconds between the requests to groups
RSConstants.TELEMETRY_SYNC_GROUP_DEBUG_COOLDOWN = 5 -- the same in debug mode
RSConstants.TELEMETRY_SYNC_GROUP_RETRY_INTERVAL = 10 -- seconds to try again if the chat is restricted when joining a group
RSConstants.TELEMETRY_SYNC_GROUP_MAX_ATTEMPTS = 6
RSConstants.TELEMETRY_SYNC_RESPONSE_DELAY = 1 -- the guild members wait a random time before answering, so only a few of them answer
RSConstants.TELEMETRY_SYNC_RESPONSE_JITTER = 5 -- the members with more samples answer in the first half of this time, the rest in the second half
RSConstants.TELEMETRY_SYNC_SECOND_CHANCE_DELAY = 12 -- seconds that a member that was not chosen waits to answer if nobody has claimed the request
RSConstants.TELEMETRY_SYNC_SECOND_CHANCE_MAX_JITTER = 60 -- maximum seconds that the second chance is spread when many members are online
RSConstants.TELEMETRY_SYNC_MAX_ITEMS = 30 -- samples sent in an answer
RSConstants.TELEMETRY_SYNC_EXPECTED_RESPONDERS = 3 -- members that should answer, no matter how many are online
RSConstants.TELEMETRY_SYNC_MESSAGE_INTERVAL = 2 -- seconds between the messages of an answer
RSConstants.TELEMETRY_SYNC_MAX_RESPONSES_PER_MINUTE = 2
RSConstants.TELEMETRY_SYNC_REQUEST_MEMORY = 600 -- a player can't ask again to the same member in 10 minutes
RSConstants.TELEMETRY_SYNC_RECEIVE_WINDOW = 180 -- seconds after asking where the answers are accepted
RSConstants.TELEMETRY_MIN_SAMPLES_SCHEDULE = 6 -- more than the samples that a sender can add to a NPC
RSConstants.TELEMETRY_SCHEDULE_MATCH_RATIO = 0.8
RSConstants.TELEMETRY_MAX_SCHEDULE_MINUTES = 8
RSConstants.TELEMETRY_MIN_SAMPLES_PERIOD = 8
RSConstants.TELEMETRY_MIN_SAMPLES_EXACT = 6 -- more than the samples that a sender can add to a NPC
RSConstants.TELEMETRY_MIN_SAMPLES_RELIABLE = 6 -- respawns needed to trust the maximum and discard the lost cycles (more than the samples that one sender can add)
RSConstants.TELEMETRY_EXACT_TOLERANCE_SECONDS = 60
RSConstants.TELEMETRY_PORTAL_URL = "https://rarescanner-telemetry.pages.dev/"
RSConstants.TELEMETRY_GAME = "forever" -- game of the data in the export, so the portal can filter the data of each game
RSConstants.TELEMETRY_EXPORT_VERSION = 2 -- version of the format that the portal reads
RSConstants.TELEMETRY_EXPORT_MAX_LINES = 200000 -- 50 samples x all the rares fit (the portal accepts 200000); the newest ones go first if there are more

---============================================================================
-- Wanted rares (list of rares that a player wants to be notified about)
---============================================================================

RSConstants.WANTED_MAX_NPCS = 3 -- rares that a player can mark as wanted
RSConstants.WANTED_IGNORED_CONTINENTS = { 9997, 9996, 9994, 9993 } -- dungeons, raids, expedition islands and delves: no map to be alerted
RSConstants.WANTED_LIST_TTL_SECONDS = 24 * 3600 -- a list that is not renewed by its owner expires after this time
RSConstants.WANTED_CLOCK_TOLERANCE_SECONDS = 300 -- a list can be this far in the future (clocks of other players)
RSConstants.WANTED_MAX_STORED_LISTS = 200 -- lists of other players kept (the oldest are removed first)
RSConstants.WANTED_CLEAN_DELAY = 60 -- seconds before cleaning once the limit is reached
RSConstants.WANTED_MAX_HOPS = 2 -- times that a list can be relayed
RSConstants.WANTED_MESSAGE_VERSION = 1
RSConstants.WANTED_FLAG_NOTIFY_OTHER_MAP = 1 -- flags of a list: alerts of other maps
RSConstants.WANTED_FLAG_NOTIFY_UNWANTED = 2 -- alerts of rares that nobody wants
RSConstants.WANTED_FLAGS_MAX = 3 -- sum of all the flags

-- Wanted communications
RSConstants.WANTED_COMM_PREFIX = "RSWanted1" -- separate from the telemetry
RSConstants.WANTED_COMM_MAX_RECEIVED_LENGTH = 255 -- longer messages are not ours: they are not even split
RSConstants.WANTED_COMM_MAX_LENGTH = 230 -- the limit of a message is 255 characters
RSConstants.WANTED_COMM_MAX_ITEMS_PER_MINUTE = 12 -- per sender
RSConstants.WANTED_COMM_MAX_ITEMS_PER_SECOND = 20 -- in total, no matter how many players send them
RSConstants.WANTED_COMM_MAX_ERRORS = 5
RSConstants.WANTED_COMM_CHANGE_DELAY = 30 -- seconds after closing the explorer
RSConstants.WANTED_COMM_SEND_JITTER = 6 -- random seconds added, so many players don't send at the same time
RSConstants.WANTED_COMM_START_DELAY = 45 -- after the telemetry synchronization (30 s)
RSConstants.WANTED_COMM_GROUP_DELAY = 20 -- after the telemetry (5 s)
RSConstants.WANTED_COMM_GROUP_COOLDOWN = 60 -- seconds between the shares with a group
RSConstants.WANTED_COMM_RENEW_SECONDS = 1800 -- the own list is renewed every 30 minutes
RSConstants.WANTED_COMM_RELAY_SECONDS = 600 -- the lists of other players are relayed every 10 minutes
RSConstants.WANTED_COMM_RELAY_MAX_LISTS = 6 -- lists relayed each time (the newest ones)
RSConstants.WANTED_COMM_RETRY_SECONDS = 10 -- seconds to try again if the chat is restricted
RSConstants.WANTED_COMM_MAX_RETRIES = 6


-- Wanted rares, block 2: the host notifies the players one by one and invites the first one that asks
RSConstants.WANTED_HOST_MAX_NOTIFIED = 6 -- players notified about a rare that was found
RSConstants.WANTED_HOST_NPC_COOLDOWN_SECONDS = 900 -- a rare is not notified again until this time has passed
RSConstants.WANTED_HOST_PLAYER_OFFLINE_SECONDS = 600 -- offline players are not whispered again for this time
RSConstants.WANTED_HOST_MAX_WHISPERS_PER_MINUTE = 20 -- F, R, N and D
RSConstants.WANTED_HOST_CHECK_COOLDOWN_SECONDS = 60 -- a rare found is evaluated once in this time
RSConstants.WANTED_HOST_TURN_SECONDS = 31 -- turn of each player to ask for the invitation
RSConstants.WANTED_ACTION_BLOCKED_SECONDS = 5 -- a blocked action this long after accepting the invitation is caused by it
RSConstants.WANTED_HOST_JOIN_SECONDS = 20 -- time to join after the invitation
RSConstants.WANTED_INVITE_PENDING_SECONDS = 60 -- an unanswered invitation stops taking a place
RSConstants.WANTED_GROUP_MAX_MEMBERS = 5
RSConstants.WANTED_POPUP_TTL_SECONDS = 30 -- turn of the player
RSConstants.WANTED_POPUP_REQUEST_TTL_SECONDS = 30 -- waiting for the invitation (the host invites at once)
RSConstants.WANTED_POPUP_REJECTED_SECONDS = 8 -- seconds that the reason of a rejection is shown
RSConstants.WANTED_POPUP_MAX_QUEUE = 3 -- alerts waiting to be shown while another one is open
RSConstants.WANTED_POPUP_SAME_OFFER_SECONDS = 120 -- the same rare notified by the same player is shown once in this time
RSConstants.WANTED_REJECTION_GROUP_FULL = 1 -- the group of the host has no places
RSConstants.WANTED_REJECTION_NOT_LEADER = 2 -- the host can't invite (he is in the group of somebody else)
RSConstants.WANTED_REJECTION_UNKNOWN = 3 -- anything else (the rare was not notified to the player, ...)
RSConstants.WANTED_REJECTION_NO_MOVES = 4 -- the player used almost all his layer changes
RSConstants.WANTED_REJECTION_HOST_MOVED = 6 -- the game moved the host to the layer of his guest
RSConstants.WANTED_HOST_MAX_INVITES = 6 -- per WANTED_HOST_INVITES_WINDOW_SECONDS
RSConstants.WANTED_HOST_INVITES_WINDOW_SECONDS = 600
RSConstants.WANTED_HOST_MOVED_WATCH_SECONDS = 12 -- a layer change of the host this long after his guest joined is caused by him
RSConstants.WANTED_HOST_MOVED_ZONE_DELAY = 2 -- crossing a zone border also fires SHARD_TRANSFER
RSConstants.WANTED_HOST_MOVED_BLOCK_SECONDS = 3600 -- the guest that moved the host is not invited again
RSConstants.WANTED_HOST_MOVED_REPLY_SECONDS = 300 -- the notice of the host moved comes later than the rest

-- Wanted rares: the game moves a character to another layer about 16 times per hour, then it can move the leader instead
RSConstants.WANTED_MOVES_SAFE = 14 -- from this many changes the player doesn't ask and the host doesn't invite
RSConstants.WANTED_MOVES_WINDOW_SECONDS = 3600
RSConstants.WANTED_MOVE_INVITE_SECONDS = 70 -- the group of the host joined this long after his invitation
RSConstants.WANTED_MOVE_JOIN_SECONDS = 10 -- a SHARD_TRANSFER this long after joining is the layer change


-- Wanted rares: who is online and in which map (so the host knows beforehand who to notify)
RSConstants.WANTED_PRESENCE_TTL_SECONDS = 300 -- what a player answered about his map is trusted this long
RSConstants.WANTED_PRESENCE_GROUP_TTL_SECONDS = 900 -- group members are trusted this long, also after leaving
RSConstants.WANTED_GROUP_PRESENCE_INTERVAL_SECONDS = 15 -- the group is read at most this often
RSConstants.WANTED_PRESENCE_REFRESH_SECONDS = 240 -- presence check while staying in the zone
RSConstants.WANTED_ZONE_REFRESH_DELAY_SECONDS = 6 -- seconds after changing zone (changes in a row count as one)
RSConstants.WANTED_PRESENCE_MAX_WHISPERS_PER_MINUTE = 10 -- P and A
RSConstants.WANTED_PROBE_MAX_PER_REFRESH = 8 -- players asked in each check
RSConstants.WANTED_PROBE_COOLDOWN_SECONDS = 600 -- a player is not asked again before this time
RSConstants.WANTED_PROBE_ANSWER_COOLDOWN_SECONDS = 30 -- the same player is answered once in this time
RSConstants.WANTED_PROBE_ANSWER_WINDOW_SECONDS = 60 -- an answer is only accepted this long after asking

---============================================================================
-- UI designer (main button styles)
---============================================================================

RSConstants.BUTTON_STYLE_VERSION = 2
RSConstants.BUTTON_STYLE_EXPORT_PREFIX = "!RSSTYLE1!"
RSConstants.BUTTON_STYLE_MAX_SAVED = 50
RSConstants.BUTTON_STYLE_MAX_IMPORT_LENGTH = 60000
RSConstants.BUTTON_STYLE_DEFAULT = "classic"
RSConstants.BUTTON_STYLE_SHADOW_STEPS = 16
RSConstants.BUTTON_STYLE_DEFAULT_SCALE = 0.8
RSConstants.BUTTON_STYLE_MIN_SCALE = 0.4
RSConstants.BUTTON_STYLE_MAX_SCALE = 1.1
RSConstants.DESIGNER_HISTORY_SIZE = 50
RSConstants.DESIGNER_GRID_SIZE = 10
RSConstants.DESIGNER_NUDGE_BIG_STEP = 5
RSConstants.DESIGNER_GUIDE_DISTANCE = 6
RSConstants.TEST_NPC_ID = 7015
RSConstants.TEST_NPC_NAME = "Flagglemurk the Cruel"
RSConstants.TEST_NPC_DISPLAY_ID = 1305
RSConstants.TEST_CONTAINER_ID = 2843 -- Battered Chest, with loot
RSConstants.TEST_NUM_ALERTS = 3
RSConstants.TEST_NPC_MAP_ID = 1439
RSConstants.PREVIEW_MAP_ID = 1440
RSConstants.PREVIEW_NPC_ID = 210107
RSConstants.PREVIEW_NPC_NAME = "Kackle"
RSConstants.PREVIEW_NPC_MAP_ID = 1432
RSConstants.PREVIEW_ITEM_ID = 6545
RSConstants.PREVIEW_UPGRADE_ITEM_ID = 4570
RSConstants.PREVIEW_TSM_PRICE = 12550
RSConstants.PREVIEW_GUIDE_NPC_ID = 2609
RSConstants.PREVIEW_GUIDE_NPC_NAME = "Geomancer Flintdagger"
RSConstants.PREVIEW_GUIDE_MAP_ID = 1417
