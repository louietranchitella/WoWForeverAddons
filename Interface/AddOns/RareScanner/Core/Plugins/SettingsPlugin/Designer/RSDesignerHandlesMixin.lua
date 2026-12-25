-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")

RSDesignerHandlesMixin = { }

-- Smaller elements get higher levels so they are picked first
local ELEMENTS = {
	frame = { section = "frame", resize = "frame", level = 600 },
	model = { section = "model", resize = "box", level = 610 },
	loot = { section = "loot", resize = "icon", level = 620 },
	title = { section = "texts", resize = "width", level = 625 },
	subtitle = { section = "texts", resize = "width", level = 625 },
	wantedText = { section = "wanted", resize = "width", level = 625 },
	lootPage = { section = "loot", resize = "width", level = 626 },
	lootCounter = { section = "loot", resize = "box", level = 626 },
	navCounter = { section = "arrows", resize = "box", level = 632 },
	timer = { section = "frame", resize = "box", level = 615 },
	arrows = { section = "arrows", resize = "arrows", level = 630 },
	lootArrows = { section = "loot", resize = "arrows", level = 631 },
	close = { section = "buttons", resize = "box", level = 640 },
	stop = { section = "buttons", resize = "box", level = 640 },
}
for i, key in ipairs(RSButtonStyles.PANEL_KEYS) do
	ELEMENTS[key] = { section = "panels", resize = "box", level = 600 + i }
end

local HANDLE_COLOR = { 0.3, 0.6, 1 }
local SELECTED_COLOR = { 1, 0.82, 0 }
local MIN_WIDTH = 8
local NUDGES = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }

---============================================================================
-- Handles over the elements of the preview
---============================================================================

local function SetHandleColor(handle, color, borderAlpha, fillAlpha)
	handle:SetBackdropBorderColor(color[1], color[2], color[3], borderAlpha)
	handle.Fill:SetColorTexture(color[1], color[2], color[3], fillAlpha)
end

function RSDesignerHandlesMixin:IsSelected(elementKey)
	return self.selectedElement == elementKey or self.extraSelected[elementKey] == true
end

function RSDesignerHandlesMixin:UpdateHandle(handle)
	local selected = self:IsSelected(handle.elementKey)
	if (selected) then
		SetHandleColor(handle, SELECTED_COLOR, 1, 0.1)
	elseif (handle:IsMouseOver()) then
		SetHandleColor(handle, HANDLE_COLOR, 0.9, 0.08)
	else
		SetHandleColor(handle, HANDLE_COLOR, handle.elementKey == "frame" and 0 or 0.35, 0)
	end
	handle.Label:SetShown(selected or handle:IsMouseOver())
	-- Only one element can be resized
	handle.Grip:SetShown(self.selectedElement == handle.elementKey and next(self.extraSelected) == nil)
end

function RSDesignerHandlesMixin:CreateHandle(elementKey, target)
	local element = ELEMENTS[elementKey]
	local handle = CreateFrame("Button", nil, self.Canvas, "BackdropTemplate")
	handle:SetFrameLevel(element.level)
	handle:SetAllPoints(target)
	handle:SetBackdrop({ edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	handle:RegisterForClicks("LeftButtonUp")
	handle.elementKey = elementKey
	handle.target = target

	handle.Fill = handle:CreateTexture(nil, "BACKGROUND")
	handle.Fill:SetAllPoints(handle)

	handle.Label = handle:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	handle.Label:SetPoint("BOTTOMLEFT", handle, "TOPLEFT", 0, 2)
	handle.Label:SetText(AL["DESIGNER_ELEMENT_"..string.upper(elementKey)])

	handle.Grip = CreateFrame("Button", nil, handle)
	handle.Grip:SetSize(10, 10)
	handle.Grip:SetFrameLevel(handle:GetFrameLevel() + 5)
	if (element.resize == "width") then
		handle.Grip:SetPoint("CENTER", handle, "RIGHT")
	else
		handle.Grip:SetPoint("CENTER", handle, "BOTTOMRIGHT")
	end
	local gripTexture = handle.Grip:CreateTexture(nil, "OVERLAY")
	gripTexture:SetAllPoints(handle.Grip)
	gripTexture:SetColorTexture(SELECTED_COLOR[1], SELECTED_COLOR[2], SELECTED_COLOR[3], 1)

	handle:SetScript("OnEnter", function(h)
		self:UpdateHandle(h)
		self:SetHoverPreview(true)
	end)
	handle:SetScript("OnLeave", function(h)
		self:UpdateHandle(h)
		self:SetHoverPreview(false)
	end)
	handle:SetScript("OnMouseDown", function(h, mouseButton)
		if (mouseButton ~= "LeftButton") then
			return
		end

		local inGroup = not IsControlKeyDown() and next(self.extraSelected) and self:IsSelected(h.elementKey)
		if (inGroup) then
			-- A click in the group drags all of it. Without moving, only that element stays selected
			if (self.selectedElement ~= h.elementKey) then
				self.extraSelected[self.selectedElement] = true
				self.extraSelected[h.elementKey] = nil
			end
		elseif (IsControlKeyDown() and h.elementKey ~= "frame") then
			if (not self:ToggleSelected(h.elementKey)) then
				return
			end
		else
			self:ClearExtraSelection()
		end
		self:SelectElement(h.elementKey)
		self:StartDrag(h, "move")
		self.drag.selectsOne = inGroup
	end)
	handle:SetScript("OnMouseUp", function() self:StopDrag() end)
	handle.Grip:SetScript("OnMouseDown", function(_, mouseButton)
		if (mouseButton == "LeftButton") then
			self:StartDrag(handle, "resize")
		end
	end)
	handle.Grip:SetScript("OnMouseUp", function() self:StopDrag() end)

	tinsert(self.handles, handle)
	self:UpdateHandle(handle)
	return handle
end

function RSDesignerHandlesMixin:CreateHandles()
	self.extraSelected = {}
	local preview = self.Preview
	self.handles = {}
	self:CreateHandle("frame", preview)
	self:CreateHandle("model", preview.Thumbnail)
	self:CreateHandle("loot", preview.LootBar)
	self:CreateHandle("title", preview.Title)
	self:CreateHandle("subtitle", preview.Description_text)
	self:CreateHandle("wantedText", preview.Description_text)
	self:CreateHandle("lootPage", preview.LootPageText)
	self:CreateHandle("lootCounter", preview.LootCounter)
	self:CreateHandle("navCounter", preview.NavCounter)
	self:CreateHandle("timer", preview.TimerBar)
	for i, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		self:CreateHandle(key, preview.Panels[i])
	end
	self:CreateHandle("lootArrows", preview.LootNextButton)
	self:CreateHandle("lootArrows", preview.LootPreviousButton).mirrored = true
	self:CreateHandle("arrows", preview.NextButton)
	self:CreateHandle("arrows", preview.PreviousButton).mirrored = true
	self:CreateHandle("close", preview.CloseButton)
	self:CreateHandle("stop", preview.FilterEntityButton)
end

function RSDesignerHandlesMixin:UpdateHandles()
	if (not self:IsAlertSection()) then
		for _, handle in ipairs(self.handles) do
			handle:Hide()
		end
		return
	end

	local isInline = RSButtonSkin.IsInlineText(self.Preview)
	for _, handle in ipairs(self.handles) do
		local targetShown = handle.target:IsVisible()
		if (handle.elementKey == "stop") then
			handle:SetAllPoints(self.filteredState and self.Preview.UnFilterEntityButton or self.Preview.FilterEntityButton)
			targetShown = true
		elseif (handle.elementKey == "title") then
			handle:SetAllPoints(isInline and self.Preview.TitleArea or self.Preview.Title)
		elseif (handle.elementKey == "subtitle") then
			targetShown = targetShown and not isInline
		end
		if (self.section == "wanted" or handle.elementKey == "wantedText") then
			targetShown = self.section == "wanted" and handle.elementKey == "wantedText"
		end
		if (not targetShown and self.selectedElement == handle.elementKey) then
			self.selectedElement = nil
		end
		if (not targetShown) then
			self.extraSelected[handle.elementKey] = nil
		end
		handle:SetShown(targetShown)
		self:UpdateHandle(handle)
	end
end

---============================================================================
-- Selection
---============================================================================

function RSDesignerHandlesMixin:OnSectionSelected()
	if (self.section == "wanted") then
		self:SetEditedKind("npc", true)
	end
	self.Gallery:Hide()
	if (self.selectedElement and ELEMENTS[self.selectedElement].section ~= self.section) then
		self.selectedElement = nil
	end
	self:UpdateMode()
end

function RSDesignerHandlesMixin:SelectElement(elementKey)
	self.selectedElement = elementKey
	local editedButton = self.editedButton
	if (elementKey == "close") then
		editedButton = "close"
	elseif (elementKey == "stop") then
		editedButton = self.filteredState and "resume" or "stop"
	end
	local isOtherPanel = ELEMENTS[elementKey].section == "panels" and elementKey ~= self.editedPanel
	if (isOtherPanel) then
		self.editedPanel = elementKey
	end

	if (ELEMENTS[elementKey].section ~= self.section) then
		self.editedButton = editedButton
		self:SelectSection(ELEMENTS[elementKey].section)
	elseif (editedButton ~= self.editedButton) then
		self:EditButton(editedButton)
	elseif (isOtherPanel) then
		self:EditPanel(elementKey)
	end
	self:UpdateHandles()
end

---============================================================================
-- Selection of several elements (Ctrl + click): they are moved together. The last one clicked is the main one, the
-- one of the options
---============================================================================

function RSDesignerHandlesMixin:ClearExtraSelection()
	wipe(self.extraSelected)
end

-- Returns true if the element is selected now
function RSDesignerHandlesMixin:ToggleSelected(elementKey)
	if (self:IsSelected(elementKey)) then
		self.extraSelected[elementKey] = nil
		if (self.selectedElement == elementKey) then
			self.selectedElement = next(self.extraSelected)
			self.extraSelected[self.selectedElement or ""] = nil
		end
		self:UpdateHandles()
		return false
	end

	if (self.selectedElement and self.selectedElement ~= "frame") then
		self.extraSelected[self.selectedElement] = true
	end
	return true
end

-- Keys of every selected element that can be moved
function RSDesignerHandlesMixin:GetSelectedElements()
	local keys = {}
	if (self.selectedElement and self.selectedElement ~= "frame") then
		tinsert(keys, self.selectedElement)
	end
	for key in pairs(self.extraSelected) do
		tinsert(keys, key)
	end
	return keys
end

function RSDesignerHandlesMixin:EditPanel(editedPanel)
	self.editedPanel = editedPanel
	self.selectedElement = self.style[editedPanel].show and editedPanel or nil
	self.Gallery:Hide()
	self:UpdateHandles()
	self:RefreshOptions()
end

function RSDesignerHandlesMixin:EditButton(editedButton)
	self.editedButton = editedButton
	self.selectedElement = editedButton == "close" and "close" or "stop"
	if (editedButton ~= "close") then
		self.filteredState = editedButton == "resume"
		self.Toolbar.Filtered:SetChecked(self.filteredState)
	end
	self.Gallery:Hide()
	self:RefreshPreview()
	self:RefreshOptions()
end

---============================================================================
-- Dragging and resizing on the canvas
---============================================================================

local function Round(value)
	return math.floor(value + 0.5)
end

local function GetPointFactors(point)
	local h = string.find(point, "LEFT") and 0 or (string.find(point, "RIGHT") and 1 or 0.5)
	local v = string.find(point, "BOTTOM") and 0 or (string.find(point, "TOP") and 1 or 0.5)
	return h, v
end

local function ResizeElement(element, origin, newWidth, newHeight)
	local h, v = GetPointFactors(element.point)
	if (newWidth) then
		element.width = newWidth
		element.x = origin.x + h * (newWidth - origin.width)
	end
	if (newHeight) then
		element.height = newHeight
		element.y = origin.y - (1 - v) * (newHeight - origin.height)
	end
end

local ELEMENT_REGIONS = { model = "Thumbnail", loot = "LootBar", title = "Title", subtitle = "Description_text", wantedText = "Description_text", close = "CloseButton", stop = "FilterEntityButton",
	lootPage = "LootPageText", lootCounter = "LootCounter", navCounter = "NavCounter", timer = "TimerBar" }

local function GetElementRegion(preview, key)
	if (key == "title" and RSButtonSkin.IsInlineText(preview)) then
		return preview.TitleArea
	end
	local panelIndex = tIndexOf(RSButtonStyles.PANEL_KEYS, key)
	return panelIndex and preview.Panels[panelIndex] or preview[ELEMENT_REGIONS[key]]
end

function RSDesignerHandlesMixin:SetOwnPlace(style, key)
	if (key ~= "wantedText" or style.wantedText.custom) then
		return
	end

	local place = { custom = true }
	if (RSButtonSkin.IsInlineText(self.Preview)) then
		local left, bottom, width, height = self.Preview.Description_text:GetRect()
		local previewLeft, previewBottom, _, previewHeight = self.Preview:GetRect()
		place.point, place.relativePoint = "TOPLEFT", "TOPLEFT"
		place.x, place.y = Round(left - previewLeft), Round(bottom + height - previewBottom - previewHeight)
		place.width = math.ceil(width)
	else
		for _, field in ipairs({ "point", "relativePoint", "x", "y", "width" }) do
			place[field] = style.subtitle[field]
		end
	end
	style.wantedText = place
end

-- The frame grows from its top left corner, that doesn't move, and the elements anchored to its other sides stay
-- where they were. Without rounding: a rounded position would jump 1 px with each pixel of the frame
local FRAME_ELEMENTS = { "title", "subtitle", "wantedText", "model", "loot", "close", "stop", "navCounter", "timer", unpack(RSButtonStyles.PANEL_KEYS) }
local POINT_X = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, CENTER = 0.5, TOP = 0.5, BOTTOM = 0.5, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local POINT_Y = { BOTTOM = 0, BOTTOMLEFT = 0, BOTTOMRIGHT = 0, CENTER = 0.5, LEFT = 0.5, RIGHT = 0.5, TOP = 1, TOPLEFT = 1, TOPRIGHT = 1 }

local function KeepPlacesOnResize(style, origin)
	local growX, growY = style.frame.width - origin.frame.width, style.frame.height - origin.frame.height
	for _, key in ipairs(FRAME_ELEMENTS) do
		local element, before = style[key], origin[key]
		if (element.relativePoint) then
			element.x = before.x - POINT_X[element.relativePoint] * growX
			element.y = before.y + (1 - POINT_Y[element.relativePoint]) * growY
		end
	end
	-- The arrows together are anchored to the center
	if (style.arrows.grouped) then
		style.arrows.x = origin.arrows.x - growX / 2
		style.arrows.y = origin.arrows.y + growY / 2
	end
end

-- The arrows apart move only up and down: their x is the distance to the sides of the frame
local function MoveElement(element, origin, moveX, moveY)
	if (element.grouped == false) then
		moveX = 0
	end
	element.x = origin.x + moveX
	element.y = origin.y + moveY
end

function RSDesignerHandlesMixin:StartDrag(handle, mode)
	local x, y = GetCursorPosition()
	local base = RSButtonStyles.CopyTable(self.style)
	self:SetOwnPlace(base, handle.elementKey)
	for key in pairs(self.extraSelected) do
		self:SetOwnPlace(base, key)
	end
	self.drag = {
		handle = handle,
		mode = mode,
		startX = x,
		startY = y,
		origin = RSButtonStyles.CopyTable(self.style),
		base = base,
		panX = self.panX,
		panY = self.panY,
	}
	self.Canvas:SetScript("OnUpdate", function() self:OnDragUpdate() end)
end

function RSDesignerHandlesMixin:StopDrag()
	local drag = self.drag
	if (not drag) then
		return
	end

	self.drag = nil
	self.Canvas:SetScript("OnUpdate", nil)
	self:ShowGuides(nil, nil)
	if (drag.changed) then
		self:PushHistory(drag.origin)
		self:SetDirty(true)
		self:RefreshOptions()
	elseif (drag.selectsOne) then
		self:ClearExtraSelection()
		self:UpdateHandles()
	elseif (drag.handle.elementKey == "lootArrows" and drag.mode == "move") then
		self.Preview.LootBar.OnPageChanged(self.previewLootPage + (drag.handle.mirrored and -1 or 1))
	end
end

function RSDesignerHandlesMixin:OnDragUpdate()
	local drag = self.drag
	if (not drag or not IsMouseButtonDown("LeftButton")) then
		self:StopDrag()
		return
	end

	local x, y = GetCursorPosition()
	local scale = self.Preview:GetEffectiveScale()
	local dx = (x - drag.startX) / scale
	local dy = (y - drag.startY) / scale
	if (dx == 0 and dy == 0 and not drag.changed) then
		return
	end

	local key = drag.handle.elementKey
	local style = RSButtonStyles.CopyTable(drag.base)
	local origin = drag.base

	if (drag.mode == "move") then
		if (key == "frame") then
			self.panX = drag.panX + dx * self:GetPreviewScale()
			self.panY = drag.panY + dy * self:GetPreviewScale()
			self:UpdatePreviewPosition()
			return
		elseif (ELEMENTS[key].resize == "arrows") then
			local direction = drag.handle.mirrored and not origin[key].grouped and -1 or 1
			style[key].x = Round(origin[key].x + dx * direction)
			style[key].y = Round(origin[key].y + dy)
		else
			style[key].x = Round(origin[key].x + dx)
			style[key].y = Round(origin[key].y + dy)
			if (self.guides) then
				self:SnapToGuides(key, style[key])
			end
		end
		-- The rest of the selection follows the main element, with its snap to the guides
		if (next(self.extraSelected)) then
			local moveX, moveY = style[key].x - origin[key].x, style[key].y - origin[key].y
			if (ELEMENTS[key].resize == "arrows" and drag.handle.mirrored and not origin[key].grouped) then
				moveX = -moveX
			end
			for extraKey in pairs(self.extraSelected) do
				MoveElement(style[extraKey], origin[extraKey], moveX, moveY)
			end
		end
	else
		local resize = ELEMENTS[key].resize
		if (resize == "frame") then
			style.frame.width = math.max(Round(origin.frame.width + dx), MIN_WIDTH)
			style.frame.height = Round(origin.frame.height - dy)
			KeepPlacesOnResize(style, origin)
			-- The preview is centered in the canvas: it moves half of what it grows, so its top left corner stays
			local scale = self:GetPreviewScale()
			self.panX = drag.panX + (style.frame.width - origin.frame.width) / 2 * scale
			self.panY = drag.panY - (style.frame.height - origin.frame.height) / 2 * scale
			self:UpdatePreviewPosition()
		elseif (resize == "box") then
			local minWidth = ELEMENTS[key].section == "panels" and 1 or MIN_WIDTH
			ResizeElement(style[key], origin[key], math.max(Round(origin[key].width + dx), minWidth), math.max(Round(origin[key].height - dy), 1))
		elseif (resize == "arrows") then
			style[key].width = math.max(Round(origin[key].width + dx), MIN_WIDTH)
			style[key].height = Round(origin[key].height - dy)
			style[key].y = Round(origin[key].y + dy / 2)
			if (not drag.handle.mirrored and not origin[key].grouped) then
				style[key].x = Round(origin[key].x + dx)
			end
		elseif (resize == "width") then
			ResizeElement(style[key], origin[key], math.max(Round(origin[key].width + dx), MIN_WIDTH))
		elseif (resize == "icon") then
			local columns = math.max(math.min(RSButtonSkin.GetLootPageSize(origin), origin.loot.perRow), 1)
			style.loot.iconSize = math.floor(origin.loot.iconSize + dx / columns + 0.5)
		end
	end

	self.style = RSButtonStyles.Sanitize(style)
	drag.changed = true
	self:RefreshPreview()
end

function RSDesignerHandlesMixin:SnapToGuides(key, element)
	local preview = self.Preview
	local left, bottom, width, height = GetElementRegion(preview, key):GetRect()
	local previewLeft, previewBottom = preview:GetRect()
	if (not left or not previewLeft) then
		return
	end

	local current = self.style[key]
	left = left + element.x - current.x
	bottom = bottom + element.y - current.y

	local targetsX, targetsY = {}, {}
	local function AddTargets(l, b, w, h)
		for _, factor in ipairs({ 0, 0.5, 1 }) do
			tinsert(targetsX, l + factor * w)
			tinsert(targetsY, b + factor * h)
		end
	end
	AddTargets(preview:GetRect())
	for otherKey, element in pairs(ELEMENTS) do
		local other = otherKey ~= key and otherKey ~= "frame" and element.resize ~= "arrows" and GetElementRegion(preview, otherKey)
		if (other and other ~= preview[ELEMENT_REGIONS[key]] and other:IsVisible()) then
			local l, b, w, h = other:GetRect()
			if (l and w > 0 and h > 0) then
				AddTargets(l, b, w, h)
			end
		end
	end

	local threshold = RSConstants.DESIGNER_GUIDE_DISTANCE / self:GetPreviewScale()
	local function Closest(start, size, targets)
		local bestDiff, bestTarget
		for _, target in ipairs(targets) do
			for _, factor in ipairs({ 0, 0.5, 1 }) do
				local diff = target - (start + factor * size)
				if (math.abs(diff) <= threshold and (not bestDiff or math.abs(diff) < math.abs(bestDiff))) then
					bestDiff = diff
					bestTarget = target
				end
			end
		end
		return bestDiff, bestTarget
	end

	local diffX, guideX = Closest(left, width, targetsX)
	local diffY, guideY = Closest(bottom, height, targetsY)
	element.x = element.x + (diffX or 0)
	element.y = element.y + (diffY or 0)
	self:ShowGuides(guideX and guideX - previewLeft, guideY and guideY - previewBottom)
end

function RSDesignerHandlesMixin:ShowGuides(x, y)
	local preview = self.Preview
	local thickness = 1 / self:GetPreviewScale()
	local vertical = self.Guides.Vertical
	local horizontal = self.Guides.Horizontal

	vertical:SetShown(x ~= nil)
	if (x) then
		vertical:ClearAllPoints()
		vertical:SetPoint("TOP", preview, "BOTTOMLEFT", x, 3000)
		vertical:SetPoint("BOTTOM", preview, "BOTTOMLEFT", x, -3000)
		vertical:SetWidth(thickness)
	end

	horizontal:SetShown(y ~= nil)
	if (y) then
		horizontal:ClearAllPoints()
		horizontal:SetPoint("LEFT", preview, "BOTTOMLEFT", -3000, y)
		horizontal:SetPoint("RIGHT", preview, "BOTTOMLEFT", 3000, y)
		horizontal:SetHeight(thickness)
	end
end

function RSDesignerHandlesMixin:Nudge(dx, dy)
	local keys = self:GetSelectedElements()
	if (#keys == 0) then
		return
	end

	self:ChangeStyle("nudge"..table.concat(keys, ","), function(style)
		for _, key in ipairs(keys) do
			self:SetOwnPlace(style, key)
			local element = style[key]
			if (#keys == 1) then
				element.x, element.y = element.x + dx, element.y + dy
			else
				MoveElement(element, RSButtonStyles.CopyTable(element), dx, dy)
			end
		end
	end)
	self:RefreshOptions()
end

-- Delete: the selected elements are hidden, as if their option to show them was unchecked. The close and stop
-- buttons are always shown
function RSDesignerHandlesMixin:HideSelected()
	local keys, hidesModel = {}, false
	for _, key in ipairs(self:GetSelectedElements()) do
		if (key == "model") then
			hidesModel = true
		elseif (self.style[key] and self.style[key].show ~= nil) then
			tinsert(keys, key)
		end
	end
	if (#keys == 0 and not hidesModel) then
		return false
	end

	local isRareModel = hidesModel and self.editedKind == "npc"
	if (#keys > 0 or (hidesModel and not isRareModel)) then
		self:ChangeStyle(nil, function(style)
			for _, key in ipairs(keys) do
				style[key].show = false
			end
			if (hidesModel and not isRareModel) then
				style.model.entityShow = false
			end
		end)
	end
	if (isRareModel) then
		self:SetDisplayingModel(false)
	end
	self.selectedElement = nil
	self:ClearExtraSelection()
	self:UpdateHandles()
	self:RefreshOptions()
	return true
end

-- Returns true if the key does something
function RSDesignerHandlesMixin:OnDesignerKeyDown(key)
	if (key == "DELETE") then
		return self:HideSelected()
	elseif (NUDGES[key] and self.selectedElement) then
		local step = IsShiftKeyDown() and RSConstants.DESIGNER_NUDGE_BIG_STEP or 1
		if (self.selectedElement == "frame") then
			-- The frame moves the view, like dragging it
			self.panX = self.panX + NUDGES[key][1] * step * self:GetPreviewScale()
			self.panY = self.panY + NUDGES[key][2] * step * self:GetPreviewScale()
			self:UpdatePreviewPosition()
		else
			self:Nudge(NUDGES[key][1] * step, NUDGES[key][2] * step)
		end
		return true
	elseif (IsControlKeyDown() and key == "Z") then
		self:Undo()
		return true
	elseif (IsControlKeyDown() and key == "Y") then
		self:Redo()
		return true
	end
	return false
end
