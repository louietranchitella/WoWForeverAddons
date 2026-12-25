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

-- In the order of the game (/tm 1-8)
local MARKERS = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }
local MARKER_TEXTURE = [[Interface\TARGETINGFRAME\UI-RaidTargetingIcon_]]
local MODEL_WIDTH, MODEL_HEIGHT = 300, 320

local function GetMarkerTextures()
	local textures = {}
	for index, name in ipairs(MARKERS) do
		textures[name] = MARKER_TEXTURE..index
	end
	return textures
end

local function GetOptions()
	return {
		note = { order = 0, type = "description", name = AL["DESIGNER_TARGET_NOTE"] },
		showMarker = {
			order = 1,
			name = AL["ENABLE_MARKER"],
			desc = AL["ENABLE_MARKER_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsDisplayingMarkerOnTarget() end,
			set = function(_, value)
				RSConfigDB.SetDisplayingMarkerOnTarget(value)
			end,
			width = "full",
		},
		marker = {
			order = 2,
			type = "select",
			dialogControl = "RS_Markers",
			name = AL["MARKER"],
			desc = AL["MARKER_DESC"],
			values = GetMarkerTextures(),
			get = function() return MARKERS[RSConfigDB.GetMarkerOnTarget()] end,
			set = function(_, value)
				RSConfigDB.SetMarkerOnTarget(tIndexOf(MARKERS, value))
			end,
			width = "full",
			disabled = function() return not RSConfigDB.IsDisplayingMarkerOnTarget() end,
		},
		pingTarget = {
			order = 3,
			name = AL["ENABLE_PING"],
			desc = AL["ENABLE_PING_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsPingingTarget() end,
			set = function(_, value)
				RSConfigDB.SetPingingTarget(value)
			end,
			width = "full",
		},
	}
end

---============================================================================
-- Preview
---============================================================================

local function CreateTarget(preview)
	local target = CreateFrame("Frame", nil, preview)
	target:SetSize(MODEL_WIDTH, MODEL_HEIGHT)
	target:SetPoint("CENTER", preview, "CENTER", 0, -40)

	target.Model = CreateFrame("PlayerModel", nil, target)
	target.Model:SetAllPoints(target)
	target.Name = target:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	target.Name:SetPoint("BOTTOM", target, "TOP", 0, 4)
	target.Name:SetText(RSConstants.TEST_NPC_NAME)

	target.Marker = target:CreateTexture(nil, "ARTWORK")
	target.Marker:SetSize(40, 40)
	target.Marker:SetPoint("BOTTOM", target.Name, "TOP", 0, 6)

	-- The same textures as the pings of the game over an enemy
	target.Ping = CreateFrame("Frame", nil, target)
	target.Ping:SetSize(1, 1)
	target.Ping.Background = target.Ping:CreateTexture(nil, "BACKGROUND")
	target.Ping.Background:SetAtlas("Ping_UnitMarker_BG_Threat", true)
	target.Ping.Background:SetPoint("BOTTOM", target.Ping, "BOTTOM", 0, 0)
	target.Ping.Icon = target.Ping:CreateTexture(nil, "ARTWORK")
	target.Ping.Icon:SetAtlas("Ping_Marker_Icon_Threat", true)
	target.Ping.Icon:SetPoint("CENTER", target.Ping.Background, "CENTER", 0, 4)
	return target
end

local function ShowPreview(preview)
	preview.Target = preview.Target or CreateTarget(preview)
	local target = preview.Target
	target:Show()
	target.Model:SetDisplayInfo(RSConstants.TEST_NPC_DISPLAY_ID)

	local hasMarker = RSConfigDB.IsDisplayingMarkerOnTarget()
	target.Marker:SetShown(hasMarker)
	target.Marker:SetTexture(MARKER_TEXTURE..RSConfigDB.GetMarkerOnTarget())
	target.Ping:SetShown(RSConfigDB.IsPingingTarget())
	target.Ping:ClearAllPoints()
	target.Ping:SetPoint("BOTTOM", hasMarker and target.Marker or target.Name, "TOP", 0, 6)
end

local function HidePreview(preview)
	preview.Target:Hide()
end

RSSettingsSections.Add("target", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview })
