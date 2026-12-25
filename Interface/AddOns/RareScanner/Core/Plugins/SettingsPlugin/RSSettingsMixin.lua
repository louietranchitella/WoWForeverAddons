-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSOptionsColumn = private.ImportLib("RareScannerOptionsColumn")

RSSettingsMixin = { }

-- Order of the icons in their atlas (LuaTests/PackDesignerTextures.py)
local MENU_ICONS = { "Alert", "Catalog", "Frame", "Model", "Texts", "Arrows", "Loot", "Buttons", "Panels", "Tooltips",
	"Map", "MapIcons", "SpawnSpots", "Routes", "Animations", "Sounds", "Chat", "Minimap",
	"MapSearcher", "MapWaypoints", "MapReputation", "MapGuide",
	"LootFilters", "Profiles", "CustomNpcs", "CustomNpcsEdit", "Import", "Export", "Keybinds", "Target", "Scanner", "Telemetry" }

local MENU = {
	{ key = "about" },
	{
		key = "customization",
		children = {
			{
				key = "alert",
				icon = "Alert",
				-- The order in which an alert is designed
				isOrdered = true,
				children = {
					{ key = "catalog", icon = "Catalog" },
					{ key = "frame", icon = "Frame" },
					{ key = "model", icon = "Model" },
					{ key = "texts", icon = "Texts" },
					{ key = "arrows", icon = "Arrows" },
					{ key = "loot", icon = "Loot" },
					{ key = "buttons", icon = "Buttons" },
					{ key = "panels", icon = "Panels" },
					{ key = "tooltips", icon = "Tooltips" },
					{ key = "wanted", icon = "Wanted" },
				},
			},
			{
				key = "map",
				icon = "Map",
				children = {
					{ key = "mapIcons", icon = "MapIcons" },
					{ key = "spawnSpots", icon = "SpawnSpots" },
					{ key = "routes", icon = "Routes" },
					{ key = "mapTooltips", icon = "Tooltips" },
					{ key = "mapAnimations", icon = "Animations" },
					{ key = "mapReputation", icon = "MapReputation" },
					{ key = "mapGuide", icon = "MapGuide" },
					{ key = "mapSearcher", icon = "MapSearcher" },
				},
			},
			{
				key = "minimap",
				icon = "Minimap",
				children = {
					{ key = "minimapIcons", icon = "MapIcons" },
					{ key = "minimapRoutes", icon = "Routes" },
				},
			},
			{ key = "target", icon = "Target" },
			{ key = "lootDisplay", icon = "Loot" },
			{ key = "sounds", icon = "Sounds" },
			{ key = "chat", icon = "Chat" },
		},
	},
	{
		key = "general",
		children = {
			{
				key = "scanner",
				icon = "Scanner",
				children = {
					{ key = "scanner", icon = "Scanner" },
					{ key = "tracking", icon = "MapSearcher" },
				},
			},
			{
				key = "alertBehavior",
				icon = "Alert",
				children = {
					{ key = "alertBehavior", icon = "Alert" },
					{ key = "keybinds", icon = "Keybinds" },
					{ key = "waypoints", icon = "MapWaypoints" },
				},
			},
			{
				key = "map",
				icon = "Map",
				children = {
					{ key = "blizzardIcons", icon = "VignetteKill" },
					{ key = "iconTimers", icon = "MapIcons" },
					{ key = "mapWaypoints", icon = "MapWaypoints" },
					{ key = "mapButton", icon = "Buttons" },
				},
			},
			{ key = "minimap", icon = "Minimap" },
			{
				key = "customNpcs",
				icon = "CustomNpcs",
				children = {
					{ key = "customNpcs", icon = "CustomNpcsEdit" },
					{ key = "customNpcsImport", icon = "Import" },
				},
			},
			{ key = "lootFilters", icon = "LootFilters" },
			{ key = "chatWindow", icon = "Chat" },
			{ key = "telemetry", icon = "Telemetry" },
		},
	},
	{
		key = "filters",
		children = {
			{ key = "npcFilters", entityIcon = RSConstants.NORMAL_NPC_ICON },
			{ key = "containerFilters", entityIcon = RSConstants.NORMAL_CONTAINER_ICON },
			{ key = "eventFilters", entityIcon = RSConstants.NORMAL_EVENT_ICON },
			{ key = "zoneFilters", icon = "Map" },
		},
	},
	{ key = "profiles" },
}

local MENU_COLORS = {
	title = { 1, 1, 1, 0.165 },
	titleText = { 1, 0.82, 0 },
	group = { 0.37, 0.51, 0.69, 0.22 },
	groupText = { 0.88, 0.91, 0.95 },
	sectionText = { 0.75, 0.76, 0.79 },
	selected = { 0.47, 0.75, 1, 0.235 },
	selectedBar = { 0.51, 0.78, 1, 1 },
	selectedText = { 1, 1, 1 },
}
local MENU_TEXT_COLORS = { MENU_COLORS.titleText, MENU_COLORS.groupText, MENU_COLORS.sectionText }
local MENU_ATLAS_MARGIN = 0.13
local MENU_INDENTS = { 10, 10, 24 }
local OPTIONS_WIDTH = 390
local OPTIONS_MARGIN = 10
local COLUMN_WIDTH = 480 -- the tooltips are shown at the right of the options
local COLUMN_SPACE = 32

---============================================================================
-- Loading
---============================================================================

local function CreatePanel(frame)
	local background = frame:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints(frame)
	background:SetColorTexture(0.03, 0.03, 0.04, 0.85)

	local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	border:SetAllPoints(frame)
	border:SetBackdrop({ edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	border:SetBackdropBorderColor(0.3, 0.3, 0.32, 1)
end

local function InitScroll(panel)
	ScrollUtil.InitScrollFrameWithScrollBar(panel.Scroll, panel.ScrollBar)
	panel.ScrollBar:SetHideIfUnscrollable(true)
	panel.Scroll:HookScript("OnScrollRangeChanged", function(scroll, _, range)
		if (scroll:GetVerticalScroll() > range) then
			scroll:SetVerticalScroll(range)
		end
	end)
end

function RSSettingsMixin:OnLoad()
	self:SetTitle(AL["DESIGNER_TITLE"])
	self.section = "about"
	for _, frame in ipairs({ self.Menu, self.Options, self.Canvas }) do
		CreatePanel(frame)
	end

	InitScroll(self.Menu)
	InitScroll(self.Options)

	self:CreateMenu()
	self:LoadDesigner()
	self:CreateSectionPreview()
	self:FixBlackColorPicker()

	self:RegisterForDrag("LeftButton")
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
	tinsert(UISpecialFrames, self:GetName())
end

-- The color picker keeps the brightness of the current color: from black, any color of the wheel would still be black
function RSSettingsMixin:FixBlackColorPicker()
	local picker = ColorPickerFrame and ColorPickerFrame.Content and ColorPickerFrame.Content.ColorPicker
	if (not picker or not picker.GetColorHSV) then
		return
	end

	local lastHue, lastSaturation
	ColorPickerFrame:HookScript("OnShow", function()
		lastHue, lastSaturation = picker:GetColorHSV()
	end)
	picker:HookScript("OnColorSelect", function()
		local hue, saturation, value = picker:GetColorHSV()
		local wheelMoved = hue ~= lastHue or saturation ~= lastSaturation
		lastHue, lastSaturation = hue, saturation
		if (wheelMoved and value == 0 and self:IsShown() and ColorPickerFrame:IsShown()) then
			picker:SetColorHSV(hue, saturation, 1)
		end
	end)
end

---============================================================================
-- Menu
---============================================================================

-- icon: one of MENU_ICONS, an atlas of the game, or entityIcon: a column of the atlas of the map icons (original style)
local function SetMenuIcon(button, icon, indent, entityIcon)
	local iconIndex = icon and tIndexOf(MENU_ICONS, icon)
	local atlas = icon and C_Texture.GetAtlasInfo(icon)
	if (entityIcon) then
		local texture, texCoords = RSIcons.GetStyleIcon(entityIcon, RSConstants.ICON_STYLE_ORIGINAL)
		button.Icon:SetTexture(texture)
		button.Icon:SetTexCoord(unpack(texCoords))
	elseif (iconIndex) then
		button.Icon:SetTexture(RSButtonStyles.MENU_ICONS_ATLAS.file)
		button.Icon:SetTexCoord(RSButtonStyles.GetAtlasCoords(RSButtonStyles.MENU_ICONS_ATLAS, iconIndex - 1))
	elseif (atlas) then
		local left, right, top, bottom = atlas.leftTexCoord, atlas.rightTexCoord, atlas.topTexCoord, atlas.bottomTexCoord
		local marginX, marginY = (right - left) * MENU_ATLAS_MARGIN, (bottom - top) * MENU_ATLAS_MARGIN
		button.Icon:SetTexture(atlas.file or atlas.filename)
		button.Icon:SetTexCoord(left + marginX, right - marginX, top + marginY, bottom - marginY)
	else
		button.Icon:SetTexture([[Interface\AddOns\RareScanner\Media\Textures\WantedHeartOn]])
	end
	button.Icon:ClearAllPoints()
	button.Icon:SetPoint("LEFT", button, "LEFT", indent, 0)
end

local function SetMenuTitle(button, indent)
	button.Icon:Hide()
	button.Background:SetColorTexture(unpack(MENU_COLORS.title))
	button.Label:SetFontObject("GameFontHighlightMedium")
	button.Label:SetPoint("LEFT", button, "LEFT", indent, 0)
end

local function GetNodeLabel(node)
	return node.children and AL["DESIGNER_GROUP_"..string.upper(node.key)] or RSSettingsSections.GetLabel(node.key)
end

-- In alphabetical order in the language of the client (the main nodes keep the order of MENU)
local function GetSortedChildren(node)
	if (node.isOrdered) then
		return node.children
	end

	local children = { unpack(node.children) }
	table.sort(children, function(a, b) return strcmputf8i(GetNodeLabel(a), GetNodeLabel(b)) < 0 end)
	return children
end

function RSSettingsMixin:CreateMenuNode(node, level, parent)
	local button = CreateFrame("Button", nil, self.Menu.Scroll.Content, "RSSettingsMenuButtonTemplate")
	button.level = level
	button.parentNode = parent
	tinsert(self.menuNodes, button)

	if (node.icon or node.entityIcon) then
		SetMenuIcon(button, node.icon, MENU_INDENTS[level], node.entityIcon)
	else
		SetMenuTitle(button, MENU_INDENTS[level])
	end
	if (level > 1) then
		button.Label:SetFontObject("GameFontHighlight")
	end
	if (level == 2) then
		button.Background:SetColorTexture(unpack(MENU_COLORS.group))
	end
	button.Selected:SetColorTexture(unpack(MENU_COLORS.selected))
	button.SelectedBar:SetColorTexture(unpack(MENU_COLORS.selectedBar))

	if (not node.children) then
		button.section = node.key
		button.Label:SetText(RSSettingsSections.GetLabel(node.key))
		button:SetScript("OnClick", function()
			self:SelectSection(node.key)
		end)
		self.menuButtons[node.key] = button
		return
	end

	button.Label:SetText(GetNodeLabel(node))
	button.collapsed = level > 1
	button:SetScript("OnClick", function()
		if (not self.search) then
			button.collapsed = not button.collapsed
			self:LayoutMenu()
		end
	end)
	for _, child in ipairs(GetSortedChildren(node)) do
		self:CreateMenuNode(child, level + 1, button)
	end
end

function RSSettingsMixin:CreateMenu()
	self.menuNodes = {}
	self.menuButtons = {}
	self.Menu.Search:HookScript("OnTextChanged", function()
		self:UpdateSearch()
	end)
	self.Menu.NoResults:SetText(AL["DESIGNER_SEARCH_EMPTY"])
	self.Menu.NoResults:Hide()
	for _, node in ipairs(MENU) do
		self:CreateMenuNode(node, 1)
	end
	self:LayoutMenu()
end

local function IsMenuNodeVisible(button)
	local parent = button.parentNode
	return not parent or (not parent.collapsed and IsMenuNodeVisible(parent))
end

-- Sections with results, and the nodes that contain them
function RSSettingsMixin:GetFoundNodes()
	local found, firstSection = {}, nil
	for _, button in ipairs(self.menuNodes) do
		if (button.section and RSSettingsSections.HasOptions(button.section, self.search)) then
			firstSection = firstSection or button.section
			local node = button
			while (node) do
				found[node] = true
				node = node.parentNode
			end
		end
	end
	return found, firstSection
end

function RSSettingsMixin:UpdateSearch()
	local search = RSSettingsSections.GetSearchText(self.Menu.Search:GetText())
	if (search == "") then
		search = nil
	end
	if (search == self.search) then
		return
	end

	self.search = search
	local firstSection
	if (search) then
		self.foundNodes, firstSection = self:GetFoundNodes()
	else
		self.foundNodes = nil
	end
	self.Menu.NoResults:SetShown(search ~= nil and not firstSection)
	self.Options.Scroll:SetVerticalScroll(0)

	local selected = self.menuButtons[self.section]
	if (firstSection and not self.foundNodes[selected]) then
		self:SelectSection(firstSection)
	else
		self:ExpandMenuTo(selected)
		self:RefreshOptions()
	end
end

function RSSettingsMixin:ClearSearch()
	self.Menu.Search:SetText("")
	self.Menu.Search:ClearFocus()
	self:UpdateSearch()
end

-- With its group collapsed, the group is marked instead of the section
function RSSettingsMixin:UpdateMenuSelection()
	local selected = self.menuButtons[self.section]
	if (not self.search) then
		local parent = selected.parentNode
		while (parent) do
			if (parent.collapsed) then
				selected = parent
			end
			parent = parent.parentNode
		end
	end
	for _, button in ipairs(self.menuNodes) do
		button.Selected:SetShown(button == selected)
		button.SelectedBar:SetShown(button == selected)
		button.Label:SetTextColor(unpack(button == selected and MENU_COLORS.selectedText or MENU_TEXT_COLORS[button.level]))
	end
end

function RSSettingsMixin:LayoutMenu()
	local content = self.Menu.Scroll.Content
	local offset = -7
	for i, button in ipairs(self.menuNodes) do
		local isVisible
		if (self.search) then
			isVisible = self.foundNodes[button]
		else
			isVisible = IsMenuNodeVisible(button)
		end
		button:SetShown(isVisible)
		button.Toggle:SetShown(not button.section and not self.search)
		button.Toggle:SetTexture(button.collapsed and [[Interface\Buttons\UI-PlusButton-Up]] or [[Interface\Buttons\UI-MinusButton-Up]])
		if (isVisible) then
			if (button.level == 1 and i > 1) then
				offset = offset - 8
			end
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, offset)
			button:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, offset)
			offset = offset - button:GetHeight() - 2
		end
	end
	content:SetHeight(7 - offset)
	self:UpdateMenuSelection()
end

function RSSettingsMixin:ExpandMenuTo(button)
	local parent = button.parentNode
	while (parent) do
		parent.collapsed = false
		parent = parent.parentNode
	end
	self:LayoutMenu()
end

---============================================================================
-- Sections
---============================================================================

-- isMenuKept: the groups of the menu stay as they are
function RSSettingsMixin:SelectSection(section, isMenuKept)
	if (self.section ~= section) then
		self.Options.Scroll:SetVerticalScroll(0)
		if (RSSettingsSections.Get(section).OnOpen) then
			RSSettingsSections.Get(section).OnOpen(self.SectionPreview)
		end
	end
	local wasAlertSection = self:IsAlertSection()
	self.section = section
	if (isMenuKept) then
		self:LayoutMenu()
	else
		self:ExpandMenuTo(self.menuButtons[section])
	end

	self:UpdateOptionsWidth()
	self:OnSectionSelected()
	self:RefreshPreview()
	self:RefreshOptions()
	-- The alert can't be centered while it's hidden
	if (self:IsAlertSection() and not wasAlertSection) then
		self:UpdateCanvasSize()
	end
end

function RSSettingsMixin:IsAlertSection()
	return RSSettingsSections.Get(self.section).isAlert == true
end

function RSSettingsMixin:UpdateOptionsWidth()
	local hasPreview = self:IsAlertSection() or RSSettingsSections.Get(self.section).ShowPreview ~= nil
	self.Canvas:SetShown(hasPreview)
	self.Options:SetWidth(hasPreview and OPTIONS_WIDTH or self:GetWidth() - self.Menu:GetWidth() - 38)
end

function RSSettingsMixin:CreateOptionsColumn(index)
	local column = RSOptionsColumn.Create(self.Options.Scroll.Content, self:GetFrameStrata(),
		index == 1 and RSSettingsSections.APP_NAME or RSSettingsSections.SECOND_COLUMN_APP_NAME,
		function() return RSSettingsSections.GetOptions(self.section, self.search, index) end,
		function() self:UpdateOptionsHeight() end)
	column.frame:SetPoint("TOPLEFT", self.Options.Scroll.Content, "TOPLEFT", (index - 1) * (COLUMN_WIDTH + COLUMN_SPACE), 0)
	return column
end

function RSSettingsMixin:UpdateOptionsHeight()
	local height = 1
	for _, column in ipairs(self.optionsColumns) do
		if (column.frame:IsShown()) then
			height = math.max(height, column.frame:GetHeight())
		end
	end
	self.Options.Scroll.Content:SetHeight(height)
end

function RSSettingsMixin:RefreshOptions()
	if (not self:IsShown()) then
		return
	end

	self.optionsColumns = self.optionsColumns or { self:CreateOptionsColumn(1), self:CreateOptionsColumn(2) }
	local section = RSSettingsSections.Get(self.section)
	local width = self.Options:GetWidth() - OPTIONS_MARGIN * 2
	self.Options.Scroll.Content:SetWidth(width)
	self.optionsColumns[1]:SetWidth(section.isWide and width or math.min(width, COLUMN_WIDTH))
	self.optionsColumns[2]:SetWidth(COLUMN_WIDTH)
	self.optionsColumns[1].frame:Show()
	self.optionsColumns[2].frame:SetShown(section.secondColumn ~= nil and not self.search)
	for _, column in ipairs(self.optionsColumns) do
		if (column.frame:IsShown()) then
			RSOptionsColumn.Refresh(column)
		else
			column:ReleaseChildren()
		end
	end
	self:UpdateOptionsHeight()
end

-- AceConfigDialog only refreshes the column of the option that was changed
function RSSettingsMixin:RefreshOtherColumn(index)
	local column = self.optionsColumns[index == 1 and 2 or 1]
	if (column.frame:IsShown() and not self.search) then
		RSOptionsColumn.Refresh(column)
	end
end

function RSSettingsMixin:CreateSectionPreview()
	local preview = CreateFrame("Frame", nil, self.Canvas)
	preview:SetAllPoints(self.Canvas)
	preview:SetFrameLevel(self.Canvas:GetFrameLevel() + 5)
	preview:EnableMouseWheel(true)
	preview:SetScript("OnMouseWheel", function(_, delta)
		local onMouseWheel = RSSettingsSections.Get(self.section).OnMouseWheel
		if (onMouseWheel) then
			onMouseWheel(preview, delta)
		end
	end)
	preview:Hide()
	self.SectionPreview = preview
end

function RSSettingsMixin:HideSectionPreview()
	if (self.previewedSection) then
		self.previewedSection.HidePreview(self.SectionPreview)
		self.previewedSection = nil
	end
	self.SectionPreview:Hide()
end

function RSSettingsMixin:RefreshPreview()
	self:HideSectionPreview()
	local section = RSSettingsSections.Get(self.section)
	if (section.isAlert) then
		self:RefreshAlert()
	elseif (section.ShowPreview) then
		self.previewedSection = section
		self.SectionPreview:Show()
		section.ShowPreview(self.SectionPreview)
	end
end

-- For the changes made out of the options: nothing is done if the section isn't shown
function RSSettingsMixin:RefreshSection(section)
	if (self:IsShown() and self.section == section) then
		self:RefreshPreview()
		-- It may be called from an option: see OnHide
		C_Timer.After(0, function()
			self:RefreshOptions()
		end)
	end
end

function RSSettingsMixin:RefreshAll()
	self:RefreshPreview()
	self:RefreshOptions()
	self.Gallery:RefreshPage()
end

---============================================================================
-- Events
---============================================================================

function RSSettingsMixin:Open(section)
	if (InCombatLockdown()) then
		return
	end

	HideUIPanel(SettingsPanel)
	self:Show()
	if (section) then
		self:ClearSearch()
		self:SelectSection(section)
	end
end

-- link: "section" or "section/option". The option is shown and glows a moment
local GLOW_LOOPS = 3

function RSSettingsMixin:OpenOption(link)
	local section, key = string.match(link, "^([^/]+)/?(.*)$")
	self:Open(section)
	if (key ~= "") then
		-- The options are built in the next frame
		C_Timer.After(0, function() self:HighlightOption(key) end)
	end
end

local function FindOption(container, key)
	for _, child in ipairs(container.children or {}) do
		local path = child:GetUserDataTable().path
		if (path and path[#path] == key) then
			return child
		-- The boxes of the groups don't have a path, their options do
		elseif (path and path[#path - 1] == key and container.frame) then
			return container
		end
		local found = FindOption(child, key)
		if (found) then
			return found
		end
	end
end

function RSSettingsMixin:HighlightOption(key)
	local widget
	for _, column in ipairs(self.optionsColumns or {}) do
		widget = widget or FindOption(column, key)
	end
	if (not widget) then
		return
	end

	local scroll = self.Options.Scroll
	local offset = scroll.Content:GetTop() - widget.frame:GetTop() - 20
	scroll:SetVerticalScroll(math.max(math.min(offset, scroll:GetVerticalScrollRange()), 0))

	local glow = self.OptionGlow
	if (not glow) then
		glow = CreateFrame("Frame", nil, self.Options)
		glow.Texture = glow:CreateTexture(nil, "OVERLAY")
		glow.Texture:SetAllPoints(glow)
		glow.Texture:SetColorTexture(1, 0.82, 0, 0.35)
		glow.Texture:SetBlendMode("ADD")
		glow.Animation = glow:CreateAnimationGroup()
		glow.Animation:SetLooping("BOUNCE")
		local fade = glow.Animation:CreateAnimation("Alpha")
		fade:SetFromAlpha(0)
		fade:SetToAlpha(1)
		fade:SetDuration(0.35)
		glow.Animation:SetScript("OnLoop", function(animation)
			animation.loops = animation.loops + 1
			if (animation.loops >= GLOW_LOOPS * 2) then
				animation:Stop()
				glow:Hide()
			end
		end)
		self.OptionGlow = glow
	end
	glow:SetParent(widget.frame)
	glow:SetFrameLevel(widget.frame:GetFrameLevel() + 5)
	glow:ClearAllPoints()
	glow:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", -4, 4)
	glow:SetPoint("BOTTOMRIGHT", widget.frame, "BOTTOMRIGHT", 4, -4)
	glow:Show()
	glow.Animation.loops = 0
	glow.Animation:Restart()
end

function RSSettingsMixin:OnShow()
	self:OnDesignerShow()
	self:EnableKeyboard(true)
	self:SelectSection(self.section, true)
	self:UpdateCanvasSize()
end

function RSSettingsMixin:OnHide()
	self:ClearSearch()
	self:HideSectionPreview()
	self:EnableKeyboard(false)
	-- AceConfigDialog still uses the control that was clicked when an option closes the window
	C_Timer.After(0, function()
		if (self.optionsColumns and not self:IsShown()) then
			for _, column in ipairs(self.optionsColumns) do
				column:ReleaseChildren()
			end
		end
	end)
	self:OnDesignerHide()
end

function RSSettingsMixin:OnEvent(event)
	if (event == "PLAYER_REGEN_DISABLED") then
		self:Hide()
	end
end

function RSSettingsMixin:OnKeyDown(key)
	local handled = self:IsAlertSection() and self:OnDesignerKeyDown(key)
	if (not InCombatLockdown()) then
		self:SetPropagateKeyboardInput(not handled)
	end
end

function RSSettingsMixin:OnDragStart()
	self:StartMoving()
end

function RSSettingsMixin:OnDragStop()
	self:StopMovingOrSizing()
end

function RSSettingsMixin:Reload()
	if (not self:IsShown()) then
		self:ResetDesigner()
		return
	end

	-- The profile may be changed from this window: see OnHide
	C_Timer.After(0, function()
		self:ResetDesigner()
		if (self:IsShown()) then
			self:OnShow()
		end
	end)
end
