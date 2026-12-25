-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local AceGUI = LibStub("AceGUI-3.0")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

-- Information of the toc, with the texts in the language of the client
local about = LibStub("LibAboutPanel-2.0RS"):AboutOptionsTable("RareScanner")

local WIDGET_TYPE = "RSSettingsAbout"
local ROWS = { "version", "date", "author", "credits", "category", "license", "localizations", "email", "website" }
local ROW_MARGIN = 8
local LABEL_WIDTH = 170

---============================================================================
-- Page
---============================================================================

-- The library writes "|cffe6cc80Label: |rvalue"
local function GetRowTexts(option)
	local label, value = string.match(option.name, "^|c%x%x%x%x%x%x%x%x(.-):%s*|r(.*)$")
	if (option.get) then
		value = string.gsub(option.get(), "^|c%x%x%x%x%x%x%x%x", "")
	end
	return label, value
end

local function CreateHeader(frame)
	local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", ROW_MARGIN, -ROW_MARGIN)
	title:SetText("RareScanner")

	frame.Notes = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	frame.Notes:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	frame.Notes:SetJustifyH("LEFT")
	frame.Notes:SetText(about.args.notes and about.args.notes.name or "")
end

-- Text that can be selected and copied, but not changed
local function CreateCopyBox(row, text)
	local editBox = CreateFrame("EditBox", nil, row)
	editBox:SetFontObject("GameFontHighlightSmall")
	editBox:SetAutoFocus(false)
	editBox:SetHeight(18)
	editBox:SetPoint("LEFT", row, "LEFT", LABEL_WIDTH, 0)
	editBox:SetPoint("RIGHT", row, "RIGHT", -ROW_MARGIN, 0)
	editBox:SetText(text)
	editBox:SetTextColor(0.47, 0.75, 1)
	editBox:SetScript("OnEscapePressed", editBox.ClearFocus)
	editBox:SetScript("OnEditFocusGained", function() editBox:HighlightText() end)
	editBox:SetScript("OnEditFocusLost", function() editBox:HighlightText(0, 0) end)
	editBox:SetScript("OnTextChanged", function(_, isUserInput)
		if (isUserInput) then
			editBox:SetText(text)
			editBox:HighlightText()
		end
	end)
	return editBox
end

local function CreateRow(frame, label, value, isCopyable)
	local row = CreateFrame("Frame", nil, frame)
	row.Background = row:CreateTexture(nil, "BACKGROUND")
	row.Background:SetAllPoints(row)
	row.Background:SetColorTexture(1, 1, 1, #frame.rows % 2 == 0 and 0.06 or 0.02)

	row.Label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.Label:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_MARGIN, -ROW_MARGIN)
	row.Label:SetTextColor(1, 0.82, 0)
	row.Label:SetText(label)

	row.Value = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.Value:SetPoint("TOPLEFT", row, "TOPLEFT", LABEL_WIDTH, -ROW_MARGIN)
	row.Value:SetJustifyH("LEFT")
	row.Value:SetText(value)
	if (isCopyable) then
		row.Value:Hide()
		row.CopyBox = CreateCopyBox(row, value)
	end
	tinsert(frame.rows, row)
end

-- Returns the height of the page
local function LayoutPage(frame, width)
	frame.Notes:SetWidth(width - ROW_MARGIN * 2)
	local offset = frame.Notes:GetStringHeight() + 44
	for _, row in ipairs(frame.rows) do
		row.Value:SetWidth(width - LABEL_WIDTH - ROW_MARGIN)
		row:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -offset)
		row:SetSize(width, math.max(row.Label:GetStringHeight(), row.Value:GetStringHeight()) + ROW_MARGIN * 2)
		offset = offset + row:GetHeight()
	end
	return offset
end

AceGUI:RegisterWidgetType(WIDGET_TYPE, function()
	local frame = CreateFrame("Frame", nil, UIParent)
	frame:Hide()
	frame.rows = {}
	CreateHeader(frame)
	for _, key in ipairs(ROWS) do
		local option = about.args[key]
		if (option) then
			local label, value = GetRowTexts(option)
			CreateRow(frame, label, value, option.type == "input")
		end
	end
	CreateRow(frame, AL["DESIGNER_ABOUT_TELEMETRY"], RSConstants.TELEMETRY_PORTAL_URL, true)

	local widget = { type = WIDGET_TYPE, frame = frame }
	function widget:OnAcquire() self:SetWidth(200) end
	function widget:OnWidthSet(width) self:SetHeight(LayoutPage(frame, width)) end
	-- AceConfigDialog uses them in every description
	function widget:SetText() end
	function widget:SetFontObject() end
	return AceGUI:RegisterAsWidget(widget)
end, 1)

---============================================================================
-- Section
---============================================================================

local function GetOptions()
	return { page = { order = 1, type = "description", name = about.name, dialogControl = WIDGET_TYPE } }
end

RSSettingsSections.Add("about", { label = about.name, isWide = true, GetOptions = GetOptions })
