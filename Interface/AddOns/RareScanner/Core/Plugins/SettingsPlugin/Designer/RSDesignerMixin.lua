-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local RareScanner = LibStub("AceAddon-3.0"):GetAddon("RareScanner")
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonStyleDB = private.ImportLib("RareScannerButtonStyleDB")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")
local LibDialog = LibStub("LibDialog-1.0RS")
local RSDesignerGallery = private.ImportLib("RareScannerDesignerGallery")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

RSDesignerMixin = { }

local ZOOM_MIN = 0.5
local ZOOM_MAX = 3
local ZOOM_STEP = 0.25
local PREVIEW_LOOT_EXTRA = 5
local PREVIEW_LOOT_PAGES = 3
local PREVIEW_ALERTS = { 1, 3 }
local PREVIEW_TIMER = 0.7
local PREVIEW_LOOT_QUALITIES = { 4, 3, 1, 1, 2, 3, 2, 4, 5, 1 }
local PREVIEW_LOOT_ICONS = {
	[[Interface\Icons\Ability_Mount_RidingHorse]],
	[[Interface\Icons\INV_Box_PetCarrier_01]],
	[[Interface\Icons\INV_Misc_Bag_08]],
	[[Interface\Icons\INV_Misc_Coin_01]],
	[[Interface\Icons\INV_Sword_04]],
	[[Interface\Icons\INV_Chest_Plate06]],
	[[Interface\Icons\INV_Misc_Gem_Pearl_05]],
	[[Interface\Icons\INV_Helmet_03]],
	[[Interface\Icons\INV_Jewelry_Ring_14]],
	[[Interface\Icons\INV_Misc_Book_09]],
}

---============================================================================
-- Loading
---============================================================================

local function CreateTextButton(parent, text, width)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetText(text)
	button:SetSize(math.max(width or 110, button:GetTextWidth() + 24), 24)
	return button
end

local function CreateCheckButton(parent, text, onClick)
	local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	check.Text:SetText(text)
	check.Text:SetFontObject("GameFontHighlightSmall")
	check:SetScript("OnClick", onClick)
	return check
end

-- The designer and its handles are part of the window of the settings
function RSDesignerMixin:LoadDesigner()
	self.zoom = 1
	self.panX = 0
	self.panY = 0
	self.showGrid = true
	self.guides = true
	self.filteredState = false
	self.editedButton = "close"
	self.editedPanel = RSButtonStyles.PANEL_KEYS[1]
	self.previewLootPage = 1
	self.editedKind = "npc"
	self.kindStyles = {}
	self:ResetHistory()

	self:CreateToolbar()
	self:CreateFooter()
	self:CreatePreview()
	self:CreateHandles()
	self.Gallery = RSDesignerGallery.Create(self)
end

function RSDesignerMixin:CreateToolbar()
	local toolbar = self.Toolbar

	toolbar.ZoomOut = CreateTextButton(toolbar, "-", 26)
	toolbar.ZoomOut:SetPoint("LEFT", toolbar, "LEFT", 0, 0)
	toolbar.ZoomOut:SetScript("OnClick", function() self:SetZoom(self.zoom - ZOOM_STEP) end)

	toolbar.ZoomText = toolbar:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	toolbar.ZoomText:SetPoint("LEFT", toolbar.ZoomOut, "RIGHT", 4, 0)
	toolbar.ZoomText:SetWidth(44)

	toolbar.ZoomIn = CreateTextButton(toolbar, "+", 26)
	toolbar.ZoomIn:SetPoint("LEFT", toolbar.ZoomText, "RIGHT", 4, 0)
	toolbar.ZoomIn:SetScript("OnClick", function() self:SetZoom(self.zoom + ZOOM_STEP) end)

	toolbar.Fit = CreateTextButton(toolbar, AL["DESIGNER_CENTER"], 80)
	toolbar.Fit:SetPoint("LEFT", toolbar.ZoomIn, "RIGHT", 6, 0)
	toolbar.Fit:SetScript("OnClick", function() self:CenterPreview() end)

	toolbar.Grid = CreateCheckButton(toolbar, AL["DESIGNER_GRID"], function(check)
		self.showGrid = check:GetChecked()
		self:UpdateGrid()
	end)
	toolbar.Grid:SetPoint("LEFT", toolbar.Fit, "RIGHT", 10, 0)
	toolbar.Grid:SetChecked(self.showGrid)

	toolbar.Guides = CreateCheckButton(toolbar, AL["DESIGNER_GUIDES"], function(check)
		self.guides = check:GetChecked()
	end)
	toolbar.Guides:SetPoint("LEFT", toolbar.Grid.Text, "RIGHT", 10, 0)
	toolbar.Guides:SetChecked(self.guides)

	toolbar.Filtered = CreateCheckButton(toolbar, AL["DESIGNER_FILTERED_STATE"], function(check)
		self:SetFilteredState(check:GetChecked())
	end)
	toolbar.Filtered:SetPoint("LEFT", toolbar.Guides.Text, "RIGHT", 10, 0)

	toolbar.Redo = CreateTextButton(toolbar, AL["DESIGNER_REDO"], 80)
	toolbar.Redo:SetPoint("RIGHT", toolbar, "RIGHT", 0, 0)
	toolbar.Redo:SetScript("OnClick", function() self:Redo() end)

	toolbar.Undo = CreateTextButton(toolbar, AL["DESIGNER_UNDO"], 80)
	toolbar.Undo:SetPoint("RIGHT", toolbar.Redo, "LEFT", -4, 0)
	toolbar.Undo:SetScript("OnClick", function() self:Undo() end)
end

function RSDesignerMixin:CreateFooter()
	local footer = self.Footer

	footer.Status = footer:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	footer.Status:SetPoint("LEFT", footer, "LEFT", 4, 0)

	footer.Apply = CreateTextButton(footer, AL["DESIGNER_APPLY"], 120)
	footer.Apply:SetPoint("RIGHT", footer, "RIGHT", 0, 0)
	footer.Apply:SetScript("OnClick", function() self:ApplyStyle() end)

	footer.Test = CreateTextButton(footer, AL["TEST"], 120)
	footer.Test:SetPoint("RIGHT", footer.Apply, "LEFT", -6, 0)
	footer.Test:SetScript("OnClick", function() self:TestStyle() end)

	footer.Revert = CreateTextButton(footer, AL["DESIGNER_REVERT"], 120)
	footer.Revert:SetPoint("RIGHT", footer.Test, "LEFT", -6, 0)
	footer.Revert:SetScript("OnClick", function() self:RevertStyle() end)

	footer.Help = footer:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	footer.Help:SetPoint("LEFT", footer.Status, "RIGHT", 16, 0)
	footer.Help:SetPoint("RIGHT", footer.Revert, "LEFT", -12, 0)
	footer.Help:SetJustifyH("LEFT")
	footer.Help:SetMaxLines(2)
	footer.Help:SetText(AL["DESIGNER_HELP"])
end

function RSDesignerMixin:CreateWantedHint()
	local hint = CreateFrame("Frame", nil, self.Canvas, "BackdropTemplate")
	hint:SetPoint("BOTTOMLEFT", self.Canvas, "BOTTOMLEFT", 10, 10)
	hint:SetPoint("BOTTOMRIGHT", self.Canvas, "BOTTOMRIGHT", -10, 10)
	hint:SetHeight(80)
	hint:SetFrameLevel(700)
	hint:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	hint:SetBackdropColor(0.16, 0.04, 0.06, 0.92)
	hint:SetBackdropBorderColor(0.75, 0.2, 0.25, 0.9)

	hint.Icon = hint:CreateTexture(nil, "ARTWORK")
	hint.Icon:SetSize(32, 32)
	hint.Icon:SetPoint("LEFT", hint, "LEFT", 14, 0)
	hint.Icon:SetTexture([[Interface\AddOns\RareScanner\Media\Textures\WantedHeartOn]])

	hint.Title = hint:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	hint.Title:SetPoint("TOPLEFT", hint, "TOPLEFT", 60, -10)
	hint.Title:SetPoint("RIGHT", hint, "RIGHT", -12, 0)
	hint.Title:SetJustifyH("LEFT")
	hint.Title:SetText(AL["DESIGNER_WANTED_HINT_TITLE"])

	hint.Text = hint:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	hint.Text:SetPoint("TOPLEFT", hint.Title, "BOTTOMLEFT", 0, -5)
	hint.Text:SetPoint("BOTTOMRIGHT", hint, "BOTTOMRIGHT", -12, 6)
	hint.Text:SetJustifyH("LEFT")
	hint.Text:SetJustifyV("TOP")
	hint.Text:SetText(AL["DESIGNER_WANTED_HINT"])
	hint:Hide()
	self.WantedHint = hint
end

---============================================================================
-- Kinds of alert: each one has its own design in the theme
---============================================================================

local function GetKindName(kind)
	return AL["DESIGNER_ALERT_KIND_"..string.upper(kind)]
end

function RSDesignerMixin:CreateKindSelector()
	local level = self.Canvas:GetFrameLevel() + 30
	local selector = CreateFrame("DropdownButton", nil, self.Canvas, "WowStyle1DropdownTemplate")
	selector:SetWidth(150)
	selector:SetPoint("TOPLEFT", self.Canvas, "TOPLEFT", 8, -8)
	selector:SetFrameLevel(level)
	selector:SetupMenu(function(_, rootDescription)
		for _, kind in ipairs(RSButtonStyles.ALERT_KINDS) do
			rootDescription:CreateRadio(GetKindName(kind), function() return self.editedKind == kind end, function() self:SetEditedKind(kind) end)
		end
	end)
	self.KindSelector = selector

	local copy = CreateFrame("DropdownButton", nil, self.Canvas, "WowStyle1DropdownTemplate")
	copy:SetWidth(150)
	copy:SetPoint("LEFT", selector, "RIGHT", 6, 0)
	copy:SetFrameLevel(level)
	copy:SetDefaultText(AL["DESIGNER_COPY_FROM"])
	copy:SetupMenu(function(_, rootDescription)
		for _, kind in ipairs(RSButtonStyles.ALERT_KINDS) do
			if (kind ~= self.editedKind) then
				rootDescription:CreateButton(GetKindName(kind), function() self:ConfirmCopyKind(kind) end)
			end
		end
	end)
	self.KindCopy = copy

	-- Easy to see: the changes don't apply to the other kinds
	local warning = self.Canvas:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	warning:SetPoint("LEFT", copy, "RIGHT", 10, 0)
	warning:SetPoint("RIGHT", self.Canvas, "RIGHT", -10, 0)
	warning:SetJustifyH("LEFT")
	warning:SetTextColor(1, 0.55, 0.15)
	self.KindWarning = warning
end

function RSDesignerMixin:ResetHistory()
	self.history = {}
	for _, kind in ipairs(RSButtonStyles.ALERT_KINDS) do
		self.history[kind] = { undo = {}, redo = {} }
	end
	self.undoStack = self.history[self.editedKind].undo
	self.redoStack = self.history[self.editedKind].redo
end

-- The theme with the design of every kind of alert
function RSDesignerMixin:GetTheme()
	self.kindStyles[self.editedKind] = self.style
	local theme = RSButtonStyles.CopyTable(self.kindStyles.npc)
	theme.variants = nil
	for _, kind in ipairs(RSButtonStyles.VARIANT_KINDS) do
		if (self.kindStyles[kind]) then
			theme.variants = theme.variants or {}
			theme.variants[kind] = RSButtonStyles.CopyTable(self.kindStyles[kind])
		end
	end
	return theme
end

function RSDesignerMixin:SetTheme(theme)
	self.kindStyles = { npc = RSButtonStyles.CopyTable(theme) }
	self.kindStyles.npc.variants = nil
	for _, kind in ipairs(RSButtonStyles.VARIANT_KINDS) do
		self.kindStyles[kind] = theme.variants and theme.variants[kind] and RSButtonStyles.CopyTable(theme.variants[kind]) or nil
	end
	self:UseKindStyle(self.editedKind)
end

-- A kind without its own design starts as a copy of the rares
function RSDesignerMixin:UseKindStyle(kind)
	self.kindStyles[kind] = self.kindStyles[kind] or RSButtonStyles.CopyForKind(self.kindStyles.npc, kind)
	self.editedKind = kind
	self.style = self.kindStyles[kind]
	self.undoStack = self.history[kind].undo
	self.redoStack = self.history[kind].redo
end

-- isRefreshed: the caller refreshes the window
function RSDesignerMixin:SetEditedKind(kind, isRefreshed)
	if (kind == self.editedKind) then
		return
	end

	self.kindStyles[self.editedKind] = self.style
	self:UseKindStyle(kind)
	self.lastMergeKey = nil
	self.Gallery:Hide()
	if (not isRefreshed) then
		self:RefreshAll()
		self:CenterPreview()
	end
end

function RSDesignerMixin:ConfirmCopyKind(kind)
	LibDialog:Spawn(RSConstants.CONFIRMATION_DIALOG, {
		text = string.format(AL["DESIGNER_COPY_FROM_CONFIRM"], GetKindName(self.editedKind), GetKindName(kind)),
		callback = function() self:CopyKind(kind) end,
	})
end

function RSDesignerMixin:CopyKind(kind)
	self.kindStyles[self.editedKind] = self.style
	local source = self.kindStyles[kind] or RSButtonStyles.CopyForKind(self.kindStyles.npc, kind)
	local copy = RSButtonStyles.CopyForKind(source, self.editedKind)
	copy.name = self.style.name
	self:ChangeStyle(nil, function(current)
		wipe(current)
		for key, value in pairs(copy) do
			current[key] = value
		end
	end)
	self:RefreshOptions()
	self:CenterPreview()
end

function RSDesignerMixin:UpdateKindSelector(isWanted)
	for _, control in ipairs({ self.KindSelector, self.KindCopy, self.KindWarning }) do
		control:SetShown(not isWanted)
	end
	self.KindSelector:GenerateMenu()
	self.KindWarning:SetText("|A:services-icon-warning:16:18|a "..string.format(AL["DESIGNER_ALERT_KIND_WARNING"], AL["DESIGNER_ALERT_KIND_"..string.upper(self.editedKind).."_PLURAL"]))
end

function RSDesignerMixin:GetThemeName()
	return self.kindStyles.npc and (self.editedKind == "npc" and self.style or self.kindStyles.npc).name
end

function RSDesignerMixin:SetThemeName(name)
	if (self.editedKind == "npc") then
		RSDesignerControls.SetValue({ "name" }, name)
	else
		self.kindStyles.npc.name = name
		self:SetDirty(true)
	end
end

function RSDesignerMixin:CreatePreview()
	local canvas = self.Canvas
	canvas.gridLines = {}

	local preview = CreateFrame("Button", nil, canvas)
	preview:SetFrameLevel(canvas:GetFrameLevel() + 20)
	RSButtonSkin.CreateComponents(preview, true)
	preview:EnableMouse(false)
	preview.lootItems = {}
	self:CreateKindSelector()
	preview.LootBar.OnPageChanged = function(page)
		self.previewLootPage = page
		self:LayoutPreviewLoot()
	end
	self.Preview = preview

	local guides = CreateFrame("Frame", nil, preview)
	guides:SetAllPoints(preview)
	guides:SetFrameLevel(700)
	for _, key in ipairs({ "Vertical", "Horizontal" }) do
		guides[key] = guides:CreateTexture(nil, "OVERLAY")
		guides[key]:SetColorTexture(1, 0.25, 0.85, 0.9)
		guides[key]:Hide()
	end
	self.Guides = guides

	canvas.Hint = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	canvas.Hint:SetText(AL["DESIGNER_CANVAS_HINT"])
	canvas.Hint:SetAlpha(0.8)

	self:CreateWantedHint()
	self.SampleTooltip = CreateFrame("GameTooltip", "RSSettingsSampleTooltip", self, "GameTooltipTemplate")

	canvas:EnableMouse(true)
	canvas:SetScript("OnMouseDown", function(_, mouseButton)
		if (mouseButton == "LeftButton" and self:IsAlertSection()) then
			self.selectedElement = nil
			self:ClearExtraSelection()
			self:UpdateHandles()
			self:StartDrag({ elementKey = "frame" }, "move")
		end
	end)
	canvas:SetScript("OnMouseUp", function() self:StopDrag() end)
	canvas:EnableMouseWheel(true)
	canvas:SetScript("OnMouseWheel", function(_, delta) self:ZoomAtCursor(delta) end)
end

---============================================================================
-- Window
---============================================================================

function RSDesignerMixin:OnDesignerShow()
	if (not self.style) then
		self:SetTheme(RSButtonStyleDB.GetActiveStyle())
		self:SetDirty(false)
	end
	RSButtonSkin.PreloadFonts()

	self.Preview.Title:SetText(RSNpcDB.GetNpcName(RSConstants.TEST_NPC_ID) or RSConstants.TEST_NPC_NAME)
end

function RSDesignerMixin:OnDesignerHide()
	self:StopDrag()
	self.Gallery:Hide()
	self.Gallery.keys = {}
	RSDesignerGallery.ReleaseLists()
	self:ResetHistory()
	self.lastMergeKey = nil

	if (self.testing) then
		self.testing = false
		RareScanner:ApplyButtonStyle()
	end
end

function RSDesignerMixin:ResetDesigner()
	self.style = nil
	self.editedKind = "npc"
	self.kindStyles = {}
	self:ResetHistory()
end

function RSDesignerMixin:UpdateMode()
	local isAlert = self:IsAlertSection()
	self.Toolbar:SetShown(isAlert)
	self.Preview:SetShown(isAlert)
	self.Canvas.Hint:SetShown(isAlert)
	self.Canvas:SetPoint("TOPLEFT", self.Toolbar, isAlert and "BOTTOMLEFT" or "TOPLEFT", 0, isAlert and -6 or 0)
	for _, key in ipairs({ "Apply", "Test", "Revert", "Help" }) do
		self.Footer[key]:SetShown(isAlert)
	end
	if (not isAlert) then
		for _, control in ipairs({ self.KindSelector, self.KindCopy, self.KindWarning }) do
			control:Hide()
		end
		self.WantedHint:Hide()
		self.SampleTooltip:Hide()
		self:UpdateHandles()
		self:UpdateGrid()
	end
	self:UpdateStatus()
end

function RSDesignerMixin:UpdateStatus()
	if (not self:IsAlertSection()) then
		self.Footer.Status:SetText(AL["DESIGNER_APPLIED_AT_ONCE"])
		self.Footer.Status:SetTextColor(0.4, 0.9, 0.4)
	elseif (self.dirty) then
		self.Footer.Status:SetText(AL["DESIGNER_UNSAVED"])
		self.Footer.Status:SetTextColor(1, 0.6, 0.2)
	else
		self.Footer.Status:SetText(AL["DESIGNER_SAVED"])
		self.Footer.Status:SetTextColor(0.4, 0.9, 0.4)
	end
end

---============================================================================
-- Preview
---============================================================================

function RSDesignerMixin:LayoutPreviewLoot()
	local preview = self.Preview
	local pageSize = RSButtonSkin.GetLootPageSize(self.style)
	local total = self.style.loot.layout == "pages" and pageSize * PREVIEW_LOOT_PAGES or pageSize + PREVIEW_LOOT_EXTRA
	-- The events have no loot
	if (self.editedKind == "event") then
		total = 0
	end
	local first, last = RSButtonSkin.GetLootPage(self.style, total, self.previewLootPage)
	local count = last - first + 1
	for i = 1, math.max(count, #preview.lootItems) do
		local item = preview.lootItems[i]
		if (i <= count) then
			if (not item) then
				item = CreateFrame("Frame", nil, preview.LootBar)
				item.Icon = item:CreateTexture(nil, "ARTWORK")
				item.Icon:SetPoint("CENTER")
				preview.lootItems[i] = item
			end
			item.quality = PREVIEW_LOOT_QUALITIES[(first + i - 2) % #PREVIEW_LOOT_QUALITIES + 1]
			item.Icon:SetTexture(PREVIEW_LOOT_ICONS[(first + i - 2) % #PREVIEW_LOOT_ICONS + 1])
			RSButtonSkin.LayoutLootItem(item, i)
			item:Show()
		elseif (item) then
			item:Hide()
		end
	end
	RSButtonSkin.UpdateLootPager(preview, total, self.previewLootPage)
	self.previewLootPage = preview.LootBar.page
end

function RSDesignerMixin:RefreshAlert()
	local preview = self.Preview
	RSButtonSkin.Apply(preview, self.style)
	local isWanted = self.section == "wanted"
	local entity = self.editedKind
	self:UpdateKindSelector(isWanted)
	if (entity ~= "npc" or not RSConfigDB.IsDisplayingModel()) then
		RSButtonSkin.SetModel(preview, nil)
	elseif (not preview.displayedModelID) then
		RSButtonSkin.SetModel(preview, RSConstants.TEST_NPC_DISPLAY_ID)
	end
	preview.Title:SetText(entity == "npc" and (RSNpcDB.GetNpcName(RSConstants.TEST_NPC_ID) or RSConstants.TEST_NPC_NAME) or AL["DESIGNER_ALERT_KIND_"..string.upper(entity).."_NAME"])
	preview.NextButton:SetShown(self.style.arrows.show)
	preview.PreviousButton:SetShown(self.style.arrows.show)
	preview.LootBar:SetShown(self.style.loot.show and entity ~= "event")
	RSButtonSkin.SetHighlighted(preview, self.hoverPreview)
	self:LayoutPreviewLoot()
	preview.Description_text:SetText(isWanted and AL["WANTED_POPUP_CLICK"] or (entity == "npc" and AL["CLICK_TARGET"] or AL["NOT_TARGETEABLE"]))
	RSButtonSkin.SetWantedMode(preview, isWanted)
	self.WantedHint:SetShown(isWanted)
	-- At the bottom, over the note of the wanted rares (the kind of alert is at the top)
	local hintAnchor = isWanted and self.WantedHint or self.Canvas
	self.Canvas.Hint:ClearAllPoints()
	self.Canvas.Hint:SetPoint("BOTTOMLEFT", hintAnchor, isWanted and "TOPLEFT" or "BOTTOMLEFT", 12, 8)
	self.Canvas.Hint:SetPoint("BOTTOMRIGHT", hintAnchor, isWanted and "TOPRIGHT" or "BOTTOMRIGHT", -12, 8)
	RSButtonSkin.UpdateTexts(preview)
	preview.FilterEntityButton:SetShown(not isWanted and not self.filteredState)
	preview.UnFilterEntityButton:SetShown(not isWanted and self.filteredState)
	RSButtonSkin.SetAlertCounter(preview, unpack(PREVIEW_ALERTS))
	RSButtonSkin.SetTimerPreview(preview, PREVIEW_TIMER)
	self:UpdatePreviewPosition()
	self:UpdateHandles()
	self:UpdateHistoryButtons()
	self:UpdateSampleTooltip()
end

local function GetScreenRect(region)
	local left, bottom, width, height = region:GetRect()
	if (not left) then
		return
	end

	local scale = region:GetEffectiveScale()
	return left * scale, bottom * scale, (left + width) * scale, (bottom + height) * scale
end

function RSDesignerMixin:UpdateSampleTooltip()
	if (self.section == "tooltips") then
		RSButtonSkin.ShowTooltip(self.SampleTooltip, self.Preview, AL["DISABLE_SEARCHING_TOOLTIP"], AL["DISABLE_SEARCHING_TOOLTIP_DESC"])
	else
		self.SampleTooltip:Hide()
	end
end

function RSDesignerMixin:SetHoverPreview(hover)
	self.hoverPreview = hover
	RSButtonSkin.SetHighlighted(self.Preview, hover)
end

function RSDesignerMixin:SetFilteredState(filtered)
	self.filteredState = filtered
	if (self.section == "buttons" and self.editedButton ~= "close") then
		self:EditButton(filtered and "resume" or "stop")
	else
		self:RefreshPreview()
	end
end

-- With the zoom at 100% the preview has the size of the real button, which ignores the scale of the interface
function RSDesignerMixin:GetPreviewScale()
	return self.zoom * self.style.scale / self.Canvas:GetEffectiveScale()
end

function RSDesignerMixin:UpdateCanvasSize()
	local galleryHeight = self.Gallery:IsShown() and self.Gallery:GetHeight() + 6 or 0
	self.Canvas:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -14, 48 + galleryHeight)

	-- The new size of the canvas is available in the next frame
	C_Timer.After(0, function()
		if (self:IsShown()) then
			self:CenterPreview()
		end
	end)
end

function RSDesignerMixin:UpdatePreviewPosition()
	local scale = self:GetPreviewScale()
	self.Preview:SetScale(scale)
	RSButtonSkin.RefreshModelSize(self.Preview)
	self.Preview:ClearAllPoints()
	self.Preview:SetPoint("CENTER", self.Canvas, "CENTER", self.panX / scale, self.panY / scale)
	self.Toolbar.ZoomText:SetText(string.format("%d%%", self.zoom * 100))
	self:UpdateGrid()
end

function RSDesignerMixin:SetZoom(zoom)
	self.zoom = math.min(math.max(zoom, ZOOM_MIN), ZOOM_MAX)
	self:UpdatePreviewPosition()
end

function RSDesignerMixin:ZoomAtCursor(delta)
	local left, bottom, right, top = GetScreenRect(self.Canvas)
	if (self.drag or not left or not self:IsAlertSection()) then
		return
	end

	local scale = self.Canvas:GetEffectiveScale()
	local cursorX, cursorY = GetCursorPosition()
	local x = (cursorX - (left + right) / 2) / scale
	local y = (cursorY - (bottom + top) / 2) / scale
	local previousZoom = self.zoom
	self.zoom = math.min(math.max(previousZoom + delta * ZOOM_STEP, ZOOM_MIN), ZOOM_MAX)
	self.panX = x - (x - self.panX) * self.zoom / previousZoom
	self.panY = y - (y - self.panY) * self.zoom / previousZoom
	self:UpdatePreviewPosition()
end

function RSDesignerMixin:GetPreviewBounds()
	local preview = self.Preview
	local left, bottom, right, top = GetScreenRect(preview)
	if (not left) then
		return
	end

	for _, region in ipairs({ preview.Thumbnail, preview.LootBar, preview.NextButton, preview.PreviousButton, preview.NavCounter, preview.FilterEntityButton,
		preview.LootPageText, preview.LootCounter, preview.LootNextButton, preview.LootPreviousButton, unpack(preview.Panels) }) do
		if (region:IsVisible()) then
			local l, b, r, t = GetScreenRect(region)
			if (l) then
				left, bottom, right, top = math.min(left, l), math.min(bottom, b), math.max(right, r), math.max(top, t)
			end
		end
	end
	return left, bottom, right, top
end

function RSDesignerMixin:CenterPreview()
	self.panX = 0
	self.panY = 0
	self:UpdatePreviewPosition()

	local left, bottom, right, top = self:GetPreviewBounds()
	if (not left) then
		return
	end

	local canvasLeft, canvasBottom, canvasRight, canvasTop = GetScreenRect(self.Canvas)
	if (right - left > canvasRight - canvasLeft or top - bottom > canvasTop - canvasBottom) then
		left, bottom, right, top = GetScreenRect(self.Preview)
	end
	local scale = self.Canvas:GetEffectiveScale()
	self.panX = ((canvasLeft + canvasRight) - (left + right)) / 2 / scale
	self.panY = ((canvasBottom + canvasTop) - (bottom + top)) / 2 / scale
	self:UpdatePreviewPosition()
end

function RSDesignerMixin:UpdateGrid()
	local canvas = self.Canvas
	for _, line in ipairs(canvas.gridLines) do
		line:Hide()
	end
	if (not self.showGrid or not self:IsAlertSection()) then
		return
	end

	local spacing = RSConstants.DESIGNER_GRID_SIZE * self:GetPreviewScale()
	local width, height = canvas:GetSize()
	local centerX = width / 2 + self.panX
	local centerY = height / 2 + self.panY
	local index = 0

	local function DrawLine(vertical, offset, major)
		index = index + 1
		local line = canvas.gridLines[index]
		if (not line) then
			line = canvas:CreateTexture(nil, "BORDER")
			canvas.gridLines[index] = line
		end
		line:ClearAllPoints()
		if (vertical) then
			line:SetPoint("TOPLEFT", canvas, "TOPLEFT", offset, 0)
			line:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", offset, 0)
			line:SetWidth(1)
		else
			line:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", 0, offset)
			line:SetPoint("BOTTOMRIGHT", canvas, "BOTTOMRIGHT", 0, offset)
			line:SetHeight(1)
		end
		line:SetColorTexture(1, 1, 1, major and 0.09 or 0.035)
		line:Show()
	end

	for _, vertical in ipairs({ true, false }) do
		local center = vertical and centerX or centerY
		local size = vertical and width or height
		local first = -math.floor(center / spacing)
		local last = math.floor((size - center) / spacing)
		for i = first, last do
			DrawLine(vertical, center + i * spacing, i % 5 == 0)
		end
	end
end

---============================================================================
-- Changes and history
---============================================================================

function RSDesignerMixin:PushHistory(snapshot, mergeKey)
	local now = GetTime()
	if (mergeKey and mergeKey == self.lastMergeKey and now - self.lastMergeTime < 1) then
		self.lastMergeTime = now
		return
	end

	self.lastMergeKey = mergeKey
	self.lastMergeTime = now
	tinsert(self.undoStack, snapshot)
	if (#self.undoStack > RSConstants.DESIGNER_HISTORY_SIZE) then
		tremove(self.undoStack, 1)
	end
	wipe(self.redoStack)
end

function RSDesignerMixin:ChangeStyle(mergeKey, change)
	self:PushHistory(RSButtonStyles.CopyTable(self.style), mergeKey)
	change(self.style)
	self.style = RSButtonStyles.Sanitize(self.style)
	self.hoverPreview = mergeKey == "frame.border.hoverColor"
	self:SetDirty(true)
	self:RefreshPreview()
end

-- Every kind of alert of the theme. The undo of the other kinds is lost
function RSDesignerMixin:LoadStyle(theme)
	self.modelSize = nil
	self:PushHistory(RSButtonStyles.CopyTable(self.style))
	local undo, redo = self.undoStack, self.redoStack
	self:ResetHistory()
	self.history[self.editedKind] = { undo = undo, redo = redo }
	self:SetTheme(RSButtonStyles.Sanitize(theme))
	self:SetDirty(true)
	self:RefreshPreview()
	self:CenterPreview()
end

-- The thumbnail of the rares is an option of the profile: its steps only keep that value
local function RestoreStep(self, from, to)
	local step = tremove(from)
	self.lastMergeKey = nil
	if (step.displayingModel ~= nil) then
		tinsert(to, { displayingModel = RSConfigDB.IsDisplayingModel() })
		self:ShowModel(step.displayingModel)
	else
		tinsert(to, self.style)
		self.style = step
		self:SetDirty(true)
	end
	self:RefreshAll()
end

function RSDesignerMixin:Undo()
	if (#self.undoStack > 0) then
		RestoreStep(self, self.undoStack, self.redoStack)
	end
end

function RSDesignerMixin:Redo()
	if (#self.redoStack > 0) then
		RestoreStep(self, self.redoStack, self.undoStack)
	end
end

function RSDesignerMixin:UpdateHistoryButtons()
	self.Toolbar.Undo:SetEnabled(#self.undoStack > 0)
	self.Toolbar.Redo:SetEnabled(#self.redoStack > 0)
end

function RSDesignerMixin:SetDirty(dirty)
	self.dirty = dirty
	self:UpdateStatus()
	self.Footer.Apply:SetEnabled(dirty)
end

---============================================================================
-- Main button
---============================================================================

local function GetMainButton()
	return _G[RSConstants.RS_BUTTON_NAME]
end

function RSDesignerMixin:SetDisplayingModel(value)
	if (value ~= RSConfigDB.IsDisplayingModel()) then
		self:PushHistory({ displayingModel = RSConfigDB.IsDisplayingModel() })
	end
	self:ShowModel(value)
end

function RSDesignerMixin:ShowModel(value)
	RSConfigDB.SetDisplayingModel(value)
	self.Gallery:Hide()
	self:RefreshPreview()

	local button = GetMainButton()
	if (button:IsShown() and not InCombatLockdown()) then
		RSButtonSkin.SetModel(button, value and button.displayID or nil)
	end
end

function RSDesignerMixin:ApplyStyle()
	RSButtonStyleDB.SetActiveStyle(self:GetTheme())
	RareScanner:ApplyButtonStyle()
	self.testing = false
	self:SetDirty(false)
end

function RSDesignerMixin:TestStyle()
	if (InCombatLockdown()) then
		return
	end

	-- The alert of the kind that is being edited, with the theme of the window
	local button = GetMainButton()
	button.theme = self:GetTheme()
	RSButtonSkin.Apply(button, RSButtonStyles.GetKindStyle(button.theme, self.editedKind))
	self.testing = true
	RareScanner:Test(self.editedKind)
end

function RSDesignerMixin:RevertStyle()
	self:LoadStyle(RSButtonStyleDB.GetActiveStyle())
	self:SetDirty(false)
	self.Gallery:Hide()
	self:RefreshAll()
end
