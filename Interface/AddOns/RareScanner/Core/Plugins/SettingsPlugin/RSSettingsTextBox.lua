-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local AceGUI = _G.LibStub("AceGUI-3.0")
local AL = _G.LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local MARGIN = 10
-- The same box as the groups of options
local BACKDROP = {
	bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	tile = true, tileSize = 16, edgeSize = 16, insets = { left = 3, right = 3, top = 5, bottom = 3 },
}

local function UpdateHeight(widget)
	local text, margin = widget.frame.Text, widget.margin
	text:SetWidth((widget.frame.width or widget.frame:GetWidth()) - margin * 2)
	widget:SetHeight(text:GetStringHeight() + margin * 2)
end

-- The arg of a description can be a section of the window, and an option of it ("section/option"): a click opens it.
-- AceConfigDialog gives it with SetCustomData
local function AddLink(widget)
	local frame = widget.frame
	local function GetSection()
		return widget.section
	end
	function widget:SetCustomData(section)
		self.section = section
	end
	frame:EnableMouse(true)
	frame:SetScript("OnEnter", function()
		if (GetSection()) then
			GameTooltip:SetOwner(frame, "ANCHOR_CURSOR")
			GameTooltip:SetText(AL["DESIGNER_LINK_TOOLTIP"], 1, 1, 1)
			GameTooltip:Show()
		end
	end)
	frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
	frame:SetScript("OnMouseUp", function()
		local section = GetSection()
		-- AceConfigDialog still uses this control
		if (section) then
			C_Timer.After(0, function() RSSettingsFrame:OpenOption(section) end)
		end
	end)
end

-- Texts for the options of type "description": inside of a box if they have a background color
local function RegisterTextBox(widgetType, font, backgroundColor)
	AceGUI:RegisterWidgetType(widgetType, function()
		local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		frame:Hide()
		local margin = backgroundColor and MARGIN or 0
		if (backgroundColor) then
			frame:SetBackdrop(BACKDROP)
			frame:SetBackdropColor(unpack(backgroundColor))
			frame:SetBackdropBorderColor(0.4, 0.4, 0.4)
		end
		frame.Text = frame:CreateFontString(nil, "ARTWORK", font)
		frame.Text:SetPoint("TOPLEFT", frame, "TOPLEFT", margin, -margin)
		frame.Text:SetJustifyH("LEFT")

		local widget = { type = widgetType, frame = frame, margin = margin, OnWidthSet = UpdateHeight }
		AddLink(widget)
		function widget:OnAcquire()
			self.section = nil
			self:SetWidth(200)
		end
		function widget:SetText(text)
			frame.Text:SetText(text)
			UpdateHeight(self)
		end
		-- AceConfigDialog uses it in every description
		function widget:SetFontObject() end
		return AceGUI:RegisterAsWidget(widget)
	end, 1)
end

RegisterTextBox("RSSettingsNote", "GameFontHighlightSmall", { 0.1, 0.1, 0.1, 0.5 })
RegisterTextBox("RSSettingsLinkText", "GameFontHighlightSmall")

-- The multiline input of AceGUI with the text box of the game, that has the modern scroll bar
local LINE_HEIGHT = 14
local LABEL_HEIGHT = 18
local BUTTON_HEIGHT = 24
AceGUI:RegisterWidgetType("RSSettingsMultiLine", function()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	label:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	label:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	label:SetJustifyH("LEFT")
	label:SetHeight(LABEL_HEIGHT)
	local scroll = CreateFrame("ScrollFrame", nil, frame, "InputScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -4)
	scroll:SetPoint("RIGHT", frame, "RIGHT", -6, 0)
	scroll.CharCount:Hide()
	local editBox = scroll.EditBox
	editBox:SetFontObject("ChatFontNormal")
	editBox:SetMaxLetters(0)
	editBox:SetAutoFocus(false)
	scroll:SetScript("OnSizeChanged", function(_, width) editBox:SetWidth(width - 18) end)
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetSize(100, BUTTON_HEIGHT)
	button:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
	button:SetText(ACCEPT)
	button:Disable()

	local widget = { type = "RSSettingsMultiLine", frame = frame, button = button, numLines = 4 }
	local function UpdateHeight()
		local textHeight = widget.numLines * LINE_HEIGHT + 10
		scroll:SetHeight(textHeight)
		widget:SetHeight(LABEL_HEIGHT + 4 + textHeight + 8 + BUTTON_HEIGHT)
	end
	button:SetScript("OnClick", function()
		editBox:ClearFocus()
		widget:Fire("OnEnterPressed", editBox:GetText())
		button:Disable()
	end)
	editBox:HookScript("OnTextChanged", function(_, isUserInput)
		if (isUserInput) then
			button:Enable()
			widget:Fire("OnTextChanged", editBox:GetText())
		end
	end)

	function widget:OnAcquire()
		self:SetWidth(200)
		self:SetNumLines(4)
		self:SetDisabled(false)
		button:Disable()
	end
	function widget:SetLabel(text) label:SetText(text or "") end
	function widget:SetText(text) editBox:SetText(text or "") button:Disable() end
	function widget:GetText() return editBox:GetText() end
	function widget:SetNumLines(value)
		self.numLines = math.max(tonumber(value) or 4, 2)
		UpdateHeight()
	end
	function widget:SetMaxLetters(value) editBox:SetMaxLetters(value or 0) end
	function widget:DisableButton(disabled) button:SetShown(not disabled) end
	function widget:SetDisabled(disabled)
		editBox:SetEnabled(not disabled)
		label:SetTextColor(disabled and 0.5 or 1, disabled and 0.5 or 0.82, disabled and 0.5 or 0)
	end
	function widget:ClearFocus() editBox:ClearFocus() end
	function widget:SetFocus() editBox:SetFocus() end
	return AceGUI:RegisterAsWidget(widget)
end, 1)

-- Text to copy: it can't be changed, and a click selects all of it (the game doesn't let the addons copy it)
local COPY_HEIGHT = 90
AceGUI:RegisterWidgetType("RSSettingsCopyText", function()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()
	frame:SetHeight(COPY_HEIGHT)
	local scroll = CreateFrame("ScrollFrame", nil, frame, "InputScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -6)
	scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6)
	scroll.CharCount:Hide()
	local editBox = scroll.EditBox
	editBox:SetFontObject("GameFontHighlightSmall")
	editBox:SetMaxLetters(0)
	editBox:SetAutoFocus(false)

	local widget = { type = "RSSettingsCopyText", frame = frame }
	local function SelectAll()
		editBox:SetFocus()
		editBox:HighlightText()
	end
	editBox:HookScript("OnMouseUp", SelectAll)
	editBox:HookScript("OnEditFocusGained", function() editBox:HighlightText() end)
	editBox:HookScript("OnTextChanged", function(_, isUserInput)
		if (isUserInput) then
			editBox:SetText(widget.text or "")
			editBox:HighlightText()
		end
	end)
	scroll:SetScript("OnSizeChanged", function(_, width) editBox:SetWidth(width - 18) end)

	function widget:OnAcquire()
		self:SetWidth(200)
		self:SetHeight(COPY_HEIGHT)
	end
	function widget:SetText(text)
		self.text = text
		editBox:SetText(text or "")
	end
	-- AceConfigDialog uses it in every description
	function widget:SetFontObject() end
	return AceGUI:RegisterAsWidget(widget)
end, 1)
RegisterTextBox("RSSettingsExample", "GameFontHighlight", { 0, 0, 0, 0.8 })
