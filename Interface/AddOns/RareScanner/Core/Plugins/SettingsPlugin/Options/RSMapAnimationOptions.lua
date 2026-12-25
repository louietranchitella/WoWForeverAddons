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
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

local ANIMATIONS_TYPE = {}
ANIMATIONS_TYPE[RSConstants.MAP_ANIMATIONS_ON_FOUND] = AL["MAP_ANIMATIONS_ON_FOUND"];
ANIMATIONS_TYPE[RSConstants.MAP_ANIMATIONS_ON_CLICK] = AL["MAP_ANIMATIONS_ON_CLICK"];
ANIMATIONS_TYPE[RSConstants.MAP_ANIMATIONS_ON_BOTH] = AL["MAP_ANIMATIONS_ON_BOTH"];

local function GetOptions()
	return {
		npcIcons = RSSettingsSections.Group(1, AL["MAP_ANIMATIONS_NPCS_SEPARATOR"], {
			npcs = {
				order = 1,
				type = "toggle",
				name = AL["MAP_ANIMATIONS_NPCS"],
				desc = AL["MAP_ANIMATIONS_NPCS_DESC"],
				get = function() return RSConfigDB.IsShowingAnimationForNpcs() end,
				set = function(_, value)
					RSConfigDB.SetShowingAnimationForNpcs(value)
					if (not value and not RSConfigDB.IsShowingAnimationForContainers() and not RSConfigDB.IsShowingAnimationForEvents()) then
						RSConfigDB.SetShowingAnimationForVignettes(false)
					end
				end,
				width = "full",
			},
			npcsBehaviour = {
				order = 2,
				type = "select",
				name = AL["MAP_ANIMATIONS_WHEN"],
				values = ANIMATIONS_TYPE,
				get = function() return RSConfigDB.GetAnimationForNpcs() end,
				set = function(_, value)
					RSConfigDB.SetAnimationForNpcs(value)
				end,
				width = "full",
				disabled = function() return not RSConfigDB.IsShowingAnimationForNpcs() end,
			},
		}),
		containerIcons = RSSettingsSections.Group(2, AL["MAP_ANIMATIONS_CONTAINERS_SEPARATOR"], {
			containers = {
				order = 1,
				type = "toggle",
				name = AL["MAP_ANIMATIONS_CONTAINERS"],
				desc = AL["MAP_ANIMATIONS_CONTAINERS_DESC"],
				get = function() return RSConfigDB.IsShowingAnimationForContainers() end,
				set = function(_, value)
					RSConfigDB.SetShowingAnimationForContainers(value)
					if (not value and not RSConfigDB.IsShowingAnimationForNpcs() and not RSConfigDB.IsShowingAnimationForEvents()) then
						RSConfigDB.SetShowingAnimationForVignettes(false)
					end
				end,
				width = "full",
			},
			containersBehaviour = {
				order = 2,
				type = "select",
				name = AL["MAP_ANIMATIONS_WHEN"],
				values = ANIMATIONS_TYPE,
				get = function() return RSConfigDB.GetAnimationForContainers() end,
				set = function(_, value)
					RSConfigDB.SetAnimationForContainers(value)
				end,
				width = "full",
				disabled = function() return not RSConfigDB.IsShowingAnimationForContainers() end,
			},
		}),
		eventIcons = RSSettingsSections.Group(3, AL["MAP_ANIMATIONS_EVENTS_SEPARATOR"], {
			events = {
				order = 1,
				type = "toggle",
				name = AL["MAP_ANIMATIONS_EVENTS"],
				desc = AL["MAP_ANIMATIONS_EVENTS_DESC"],
				get = function() return RSConfigDB.IsShowingAnimationForEvents() end,
				set = function(_, value)
					RSConfigDB.SetShowingAnimationForEvents(value)
					if (not value and not RSConfigDB.IsShowingAnimationForNpcs() and not RSConfigDB.IsShowingAnimationForContainers()) then
						RSConfigDB.SetShowingAnimationForVignettes(false)
					end
				end,
				width = "full",
			},
			eventsBehaviour = {
				order = 2,
				type = "select",
				name = AL["MAP_ANIMATIONS_WHEN"],
				values = ANIMATIONS_TYPE,
				get = function() return RSConfigDB.GetAnimationForEvents() end,
				set = function(_, value)
					RSConfigDB.SetAnimationForEvents(value)
				end,
				width = "full",
				disabled = function() return not RSConfigDB.IsShowingAnimationForEvents() end,
			},
		}),
		vignetteIcons = RSSettingsSections.Group(4, AL["MAP_ANIMATIONS_VIGNETTES_SEPARATOR"], {
			blizzardIconsNote = {
				order = 0,
				type = "description",
				name = string.format(AL["DESIGNER_BLIZZARD_ICONS_NOTE"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_GENERAL"], AL["DESIGNER_GROUP_MAP"], AL["DESIGNER_SECTION_BLIZZARDICONS"] })),
				arg = "blizzardIcons/supportIngameIcons",
				hidden = function() return RSConfigDB.IsSupportingMapIcons() end,
			},
			vignettes = {
				order = 1,
				type = "toggle",
				name = AL["MAP_ANIMATIONS_VIGNETTES"],
				desc = AL["MAP_ANIMATIONS_VIGNETTES_DESC"],
				get = function() return RSConfigDB.IsShowingAnimationForVignettes() end,
				set = function(_, value)
					RSConfigDB.SetShowingAnimationForVignettes(value)
				end,
				width = "full",
				disabled = function() return not RSConfigDB.IsSupportingMapIcons() or (not RSConfigDB.IsShowingAnimationForNpcs() and not RSConfigDB.IsShowingAnimationForContainers() and not RSConfigDB.IsShowingAnimationForEvents()) end,
			},
		}),
	}
end

---============================================================================
-- Preview
---============================================================================

local function ShowPreview(preview)
	local map = RSMapPreview.Show(preview)
	for i, icon in ipairs({
		{ RSConfigDB.IsShowingAnimationForNpcs(), RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON },
		{ RSConfigDB.IsShowingAnimationForContainers(), RSIcons.GetContainerIcon, RSConstants.NORMAL_CONTAINER_ICON },
		{ RSConfigDB.IsShowingAnimationForEvents(), RSIcons.GetEventIcon, RSConstants.NORMAL_EVENT_ICON },
	}) do
		local pin = RSMapPreview.AddEntityPin(map, icon[2], icon[3], i * 0.2, 0.5)
		pin.PulseAnim:SetPlaying(icon[1] == true)
	end

	local vignette = C_Texture.GetAtlasInfo(RSConstants.NPC_VIGNETTE)
	if (vignette) then
		local texCoords = { vignette.leftTexCoord, vignette.rightTexCoord, vignette.topTexCoord, vignette.bottomTexCoord }
		local pin = RSMapPreview.AddPin(map, map.Pins, vignette.file or vignette.filename, texCoords, RSMapPreview.WORLDMAP_ICON_SIZE, 0.8, 0.5)
		pin.PulseAnim:SetPlaying(RSConfigDB.IsShowingAnimationForVignettes() == true)
	end
end

local HidePreview = RSMapPreview.Hide

RSSettingsSections.Add("mapAnimations", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
