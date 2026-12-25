-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local AceGUI = LibStub("AceGUI-3.0")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

local NPC_ICONS = { RSConstants.NORMAL_NPC_ICON, RSConstants.RED_NPC_ICON, RSConstants.PINK_NPC_ICON, RSConstants.BLUE_NPC_ICON, RSConstants.LIGHT_BLUE_NPC_ICON, RSConstants.PURPLE_NPC_ICON }
local CONTAINER_ICONS = { RSConstants.NORMAL_CONTAINER_ICON, RSConstants.RED_CONTAINER_ICON, RSConstants.PINK_CONTAINER_ICON, RSConstants.BLUE_CONTAINER_ICON, RSConstants.LIGHT_GREEN_CONTAINER_ICON }
local EVENT_ICONS = { RSConstants.NORMAL_EVENT_ICON, RSConstants.RED_EVENT_ICON, RSConstants.PINK_EVENT_ICON, RSConstants.BLUE_EVENT_ICON }

local ICON_STYLES_SORTING = {}
for style = 0, RSConstants.NUM_ICON_STYLES - 1 do
	tinsert(ICON_STYLES_SORTING, style)
end

-- Dropdown item (like Dropdown-Item-Toggle) that shows the icons of the style in a tooltip
local function RegisterIconStyleItem(widgetType, columns, getIconText)
	local ItemBase = LibStub("AceGUI-3.0-DropDown-ItemBase").GetItemBase()

	local function UpdateCheck(self)
		if (self.value) then
			self.check:Show()
		else
			self.check:Hide()
		end
	end

	local function SetValue(self, value)
		self.value = value
		UpdateCheck(self)
	end

	local function GetValue(self)
		return self.value
	end

	local function OnRelease(self)
		ItemBase.OnRelease(self)
		self:SetValue(nil)
	end

	local function OnClick(frame)
		local self = frame.obj
		if (self.disabled) then
			return
		end
		self:SetValue(not self.value)
		self:Fire("OnValueChanged", self.value)
	end

	local function ShowPreview(self)
		local icons = {}
		for _, column in ipairs(columns) do
			tinsert(icons, getIconText(column, self.userdata.value, 48))
		end
		GameTooltip:SetOwner(self.frame, "ANCHOR_RIGHT")
		GameTooltip:AddLine(table.concat(icons, " "))
		GameTooltip:Show()
	end

	local function HidePreview()
		GameTooltip:Hide()
	end

	-- The pullout replaces SetOnEnter and the callbacks are cleared on release
	local function OnAcquire(self)
		ItemBase.OnAcquire(self)
		self:SetCallback("OnEnter", ShowPreview)
		self:SetCallback("OnLeave", HidePreview)
	end

	local function Constructor()
		local self = ItemBase.Create(widgetType)
		self.frame:SetScript("OnClick", OnClick)
		self.SetValue = SetValue
		self.GetValue = GetValue
		self.OnAcquire = OnAcquire
		self.OnRelease = OnRelease
		AceGUI:RegisterAsWidget(self)
		return self
	end

	AceGUI:RegisterWidgetType(widgetType, Constructor, 1 + ItemBase.version)
end

RegisterIconStyleItem("RSIconStyleItem-Npc", NPC_ICONS, RSIcons.GetNpcIconText)
RegisterIconStyleItem("RSIconStyleItem-Container", CONTAINER_ICONS, RSIcons.GetContainerIconText)
RegisterIconStyleItem("RSIconStyleItem-Event", EVENT_ICONS, RSIcons.GetEventIconText)

local function GetIconStyles(getIconText, column)
	local styles = {}
	for _, style in ipairs(ICON_STYLES_SORTING) do
		if (style == RSConstants.ICON_STYLE_ORIGINAL) then
			styles[style] = string.format("%s %s", getIconText(column, style), AL["MAP_ICON_STYLE_ORIGINAL"])
		else
			styles[style] = string.format("%s %s", getIconText(column, style), string.format(AL["MAP_ICON_STYLE"], style))
		end
	end
	return styles
end

local function GetOptions()
	return {
		scale = {
			order = 1,
			type = "range",
			name = AL["MAP_SCALE_ICONS"],
			desc = AL["MAP_SCALE_ICONS_DESC"],
			min	= 0.3,
			max	= 1.4,
			step = 0.01,
			bigStep = 0.05,
			get = function() return RSConfigDB.GetIconsWorldMapScale() end,
			set = function(_, value)
				RSConfigDB.SetIconsWorldMapScale(value)
			end,
			width = "full",
			disabled = function() return (not RSConfigDB.IsShowingNpcs() and not RSConfigDB.IsShowingContainers() and not RSConfigDB.IsShowingEvents()) end,
		},
		iconStyles = RSSettingsSections.Group(2, AL["MAP_ICON_STYLES"], {
			npcIconStyle = {
				order = 1,
				type = "select",
				name = AL["MAP_NPC_ICON_STYLE"],
				desc = AL["MAP_NPC_ICON_STYLE_DESC"],
				values = function() return GetIconStyles(RSIcons.GetNpcIconText, RSConstants.NORMAL_NPC_ICON) end,
				itemControl = "RSIconStyleItem-Npc",
				sorting = ICON_STYLES_SORTING,
				get = function() return RSConfigDB.GetNpcIconStyle() end,
				set = function(_, value)
					RSConfigDB.SetNpcIconStyle(value)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
			},
			containerIconStyle = {
				order = 2,
				type = "select",
				name = AL["MAP_CONTAINER_ICON_STYLE"],
				desc = AL["MAP_CONTAINER_ICON_STYLE_DESC"],
				values = function() return GetIconStyles(RSIcons.GetContainerIconText, RSConstants.NORMAL_CONTAINER_ICON) end,
				itemControl = "RSIconStyleItem-Container",
				sorting = ICON_STYLES_SORTING,
				get = function() return RSConfigDB.GetContainerIconStyle() end,
				set = function(_, value)
					RSConfigDB.SetContainerIconStyle(value)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
			},
			eventIconStyle = {
				order = 3,
				type = "select",
				name = AL["MAP_EVENT_ICON_STYLE"],
				desc = AL["MAP_EVENT_ICON_STYLE_DESC"],
				values = function() return GetIconStyles(RSIcons.GetEventIconText, RSConstants.NORMAL_EVENT_ICON) end,
				itemControl = "RSIconStyleItem-Event",
				sorting = ICON_STYLES_SORTING,
				get = function() return RSConfigDB.GetEventIconStyle() end,
				set = function(_, value)
					RSConfigDB.SetEventIconStyle(value)
					RSMinimap.RefreshAllData(true)
				end,
				width = "full",
			},
		}),
	}
end

---============================================================================
-- Preview
---============================================================================

local function ShowPreview(preview)
	local map = RSMapPreview.Show(preview)
	for row, icons in ipairs({ { RSIcons.GetNpcIcon, NPC_ICONS }, { RSIcons.GetContainerIcon, CONTAINER_ICONS }, { RSIcons.GetEventIcon, EVENT_ICONS } }) do
		for i, column in ipairs(icons[2]) do
			RSMapPreview.AddEntityPin(map, icons[1], column, 0.06 + i * 0.13 + (row % 2) * 0.04, row * 0.25 + (i % 2) * 0.07)
		end
	end

	RSMapPreview.ShowMinimapIcons(preview)
end

RSSettingsSections.Add("mapIcons", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = RSMapPreview.Hide })
