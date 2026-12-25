-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSTextEditor = private.NewLib("RareScannerTextEditor")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local MAX_BYTES = 10000

-- Text box for big texts. The game takes very long to paste them because it draws the text again with every character.
-- So the box only accepts MAX_BYTES, and the whole text is taken from OnChar, that also receives the rejected characters.
-- onPaste(numLines): a text that doesn't fit was pasted. numLines is nil if it has to be pasted again (see FinishPaste)
function RSTextEditor.Create(parent, onPaste)
	local editor = CreateFrame("ScrollFrame", nil, parent, "InputScrollFrameTemplate")
	editor.CharCount:Hide()
	editor:SetScript("OnSizeChanged", function(_, width) editor.EditBox:SetWidth(width - 18) end)

	local editBox = editor.EditBox
	local fullText, shownText
	local previousText = ""
	local chars, numChars = {}, 0
	local isUnlimited = false
	editBox:SetMaxLetters(0)
	editBox:SetMaxBytes(MAX_BYTES)

	local function ShowText(text)
		shownText = text
		editBox:SetText(text)
		previousText = text
	end

	local function FinishPaste()
		local pasted = table.concat(chars)
		wipe(chars)
		numChars = 0

		local text = editBox:GetText()
		local isAppended = not fullText and previousText ~= "" and string.sub(text, 1, #previousText) == previousText
		local before = isAppended and previousText or ""
		if (isUnlimited or #before + #pasted < MAX_BYTES) then
			previousText = text
			return
		end

		-- Without the line breaks the text is useless: the game has to paste it, even if it's slow
		if (string.find(text, "\n", #before + 1, true) and not string.find(pasted, "\n", 1, true)) then
			editor:Clear()
			editBox:SetMaxBytes(0)
			isUnlimited = true
			onPaste(nil)
			return
		end

		fullText = before..pasted
		editBox:SetMaxBytes(0)
		ShowText(string.sub(fullText, 1, MAX_BYTES).."\n...")
		editBox:SetMaxBytes(MAX_BYTES)
		onPaste(select(2, string.gsub(fullText, "\n", "\n")) + 1)
	end

	editBox:HookScript("OnChar", function(_, char)
		if (numChars == 0) then
			C_Timer.After(0, FinishPaste)
		end
		numChars = numChars + 1
		chars[numChars] = char
	end)
	editBox:HookScript("OnTextChanged", function(_, isUserInput)
		if (numChars > 0) then
			return
		end
		-- The beginning of a bigger text, and the texts to copy, can't be changed
		if (isUserInput and (fullText or editor.isReadOnly)) then
			editBox:SetText(shownText)
		else
			previousText = editBox:GetText()
		end
	end)

	function editor:GetFullText()
		return fullText or editBox:GetText()
	end

	function editor:Clear()
		self.isReadOnly = false
		isUnlimited = false
		fullText = nil
		editBox:SetMaxBytes(MAX_BYTES)
		ShowText("")
	end

	function editor:ShowFullText(text, isReadOnly)
		self:Clear()
		editBox:SetMaxBytes(0)
		ShowText(text)
		self.isReadOnly = isReadOnly
		if (isReadOnly) then
			editBox:SetFocus()
			editBox:HighlightText()
		end
	end
	return editor
end

-- Text box that uses the whole preview, with its buttons on top and a message at the bottom (panel.Status)
function RSTextEditor.CreatePanel(parent, onPaste)
	local margin = RSSettingsSections.PREVIEW_MARGIN
	local panel = CreateFrame("Frame", nil, parent)
	panel:SetAllPoints(parent)

	panel.Status = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	panel.Status:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", margin, margin)
	panel.Status:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -margin, margin)
	panel.Status:SetHeight(26)
	panel.Status:SetJustifyH("LEFT")

	panel.Editor = RSTextEditor.Create(panel, onPaste)
	panel.Editor:SetPoint("TOPLEFT", panel, "TOPLEFT", margin + 4, -margin - 36)
	panel.Editor:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -margin - 4, margin + 36)

	local lastButton
	function panel:AddButton(text, onClick)
		local button = CreateFrame("Button", nil, self, "UIPanelButtonTemplate")
		button:SetText(text)
		button:SetSize(math.max(button:GetTextWidth() + 30, 100), 24)
		button:SetScript("OnClick", onClick)
		if (lastButton) then
			button:SetPoint("LEFT", lastButton, "RIGHT", 8, 0)
		else
			button:SetPoint("TOPLEFT", self, "TOPLEFT", margin, -margin + 2)
		end
		lastButton = button
		return button
	end
	return panel
end
