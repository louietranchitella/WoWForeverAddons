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
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSScrollList = private.ImportLib("RareScannerScrollList")

-- RareScanner service libraries
local RSAudioAlerts = private.ImportLib("RareScannerAudioAlerts")

local CHANNELS = {
	["Master"] = AL["CHANNEL_MASTER"],
	["SFX"] = AL["CHANNEL_SFX"],
	["Music"] = AL["CHANNEL_MUSIC"],
	["Ambience"] = AL["CHANNEL_AMBIENCE"],
	["Dialog"] = AL["CHANNEL_DIALOG"],
}

-- Text box that keeps the text while the player writes, without the button to accept it. arg: function that receives it
local LIVE_INPUT = "RSSettingsLiveInput"
AceGUI:RegisterWidgetType(LIVE_INPUT, function()
	local widget = AceGUI.WidgetRegistry["EditBox"]()
	widget.type = LIVE_INPUT
	local OnAcquire = widget.OnAcquire
	widget.OnAcquire = function(self)
		OnAcquire(self)
		self:DisableButton(true)
	end
	widget.editbox:HookScript("OnTextChanged", function(editbox, isUserInput)
		local option = isUserInput and widget:GetUserData("option")
		if (option) then
			option.arg(editbox:GetText())
		end
	end)
	return widget
end, 1)

local newSound = { name = "", file = "", message = "" }

local function NewSoundInput(order, key, name, desc)
	return {
		order = order,
		type = "input",
		dialogControl = LIVE_INPUT,
		name = name,
		desc = desc,
		arg = function(text) newSound[key] = text end,
		get = function() return newSound[key] end,
		set = function(_, value) newSound[key] = value end,
		width = "full",
	}
end

local function AddNewSound()
	local name, file = strtrim(newSound.name), strtrim(newSound.file)
	if (name == "" or not (string.find(string.lower(file), "%.ogg$") or string.find(string.lower(file), "%.mp3$"))) then
		newSound.message = "|cffff6666"..AL["DESIGNER_SOUND_ADD_ERROR"].."|r"
	elseif (RSConstants.DEFAULT_SOUNDS[name]) then
		newSound.message = "|cffff6666"..AL["DESIGNER_SOUND_ADD_REPEATED"].."|r"
	else
		RSConfigDB.AddCustomSound(name, file)
		newSound.name, newSound.file = "", ""
		newSound.message = "|cff66e666"..string.format(AL["DESIGNER_SOUND_ADDED"], name).."|r"
	end
end

local function GetOptions()
	local function Step(order, name)
		return { order = order, type = "description", name = name }
	end

	return {
		soundDisabled = {
			order = 0,
			name = AL["DISABLE_SOUND"],
			desc = AL["DISABLE_SOUND_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsPlayingSound() end,
			set = function(_, value)
				RSConfigDB.SetPlayingSound(value)
			end,
			width = "full",
		},
		soundObjectDisabled = {
			order = 1,
			name = AL["DISABLE_OBJECTS_SOUND"],
			desc = AL["DISABLE_OBJECTS_SOUND_DESC"],
			type = "toggle",
			get = function() return RSConfigDB.IsPlayingObjectsSound() end,
			set = function(_, value)
				RSConfigDB.SetPlayingObjectsSound(value)
			end,
			width = "full",
		},
		soundChannel = {
			order = 2.1,
			type = "select",
			name = AL["SOUND_CHANNEL"],
			desc = AL["SOUND_CHANNEL_DESC"],
			values = CHANNELS,
			get = function() return RSConfigDB.GetSoundChannel() end,
			set = function(_, value)
				RSConfigDB.SetSoundChannel(value)
			end,
			width = 1.5,
			disabled = function() return RSConfigDB.IsPlayingSound() and RSConfigDB.IsPlayingObjectsSound() end,
		},
		soundVolume = {
			order = 2.2,
			type = "range",
			name = AL["SOUND_VOLUME"],
			desc = AL["SOUND_VOLUME_DESC"],
			min	= 1,
			max	= 5,
			step = 1,
			bigStep = 1,
			get = function() return RSConfigDB.GetSoundVolume() end,
			set = function(_, value)
				RSConfigDB.SetSoundVolume(value)
			end,
			width = 1.5,
			disabled = function() return RSConfigDB.IsPlayingSound() and RSConfigDB.IsPlayingObjectsSound() end,
		},
		custom = RSSettingsSections.Group(4, AL["DESIGNER_SOUND_CUSTOM"], {
			soundCustomFolder = {
				order = 1,
				type = "input",
				name = AL["SOUND_CUSTOM_FOLDER"],
				desc = AL["SOUND_CUSTOM_FOLDER_DESC"],
				get = function(_, value) return RSConfigDB.GetCustomSoundsFolder() end,
				set = function(_, value)
					RSConfigDB.SetCustomSoundsFolder(value)
				end,
				width = "full",
				validate = function(_, value)
					if (not value or value == '') then
						return false
					end
					
					return true
				end,
				disabled = function() return RSConfigDB.IsPlayingSound() and RSConfigDB.IsPlayingObjectsSound() end,
			},
			instructions = RSSettingsSections.Group(2, AL["SOUND_CUSTOM_FILE_INFO"], {
				step1 = Step(1, function() return string.format(AL["SOUND_CUSTOM_FILE_INFO1"], RSConfigDB.GetCustomSoundsFolder()) end),
				step2 = Step(2, AL["SOUND_CUSTOM_FILE_INFO2"]),
				step3 = Step(3, string.format(AL["SOUND_CUSTOM_FILE_INFO3"], AL["SOUND_RELOAD"])),
				step4 = Step(4, AL["DESIGNER_SOUND_STEP4"]),
			}),
			add = RSSettingsSections.Group(3, AL["SOUND_ADD"], {
				name = NewSoundInput(1, "name", AL["DESIGNER_STYLE_NAME"], AL["DESIGNER_SOUND_NAME_DESC"]),
				file = NewSoundInput(2, "file", AL["SOUND_CUSTOM_FILE"], AL["SOUND_CUSTOM_FILE_DESC"]),
				add = {
					order = 3,
					type = "execute",
					name = AL["DESIGNER_SOUND_ADD"],
					func = function()
						AddNewSound()
						RSSettingsFrame:RefreshPreview()
					end,
					width = 0.8,
				},
				reload = {
					order = 4,
					type = "execute",
					name = AL["SOUND_RELOAD"],
					desc = AL["SOUND_RELOAD_DESC"],
					func = function() ReloadUI() end,
					width = 0.8,
				},
				message = {
					order = 5,
					type = "description",
					name = function() return newSound.message end,
					hidden = function() return newSound.message == "" end,
				},
			}),
		}),
	}
end

---============================================================================
-- Preview
---============================================================================

local SOUND_ROW_HEIGHT = 26
local SOUND_MESSAGE_HEIGHT = 36

local function ChooseSound(setSound, sound)
	setSound(sound)
	RSSettingsFrame:RefreshAll()
end

local function CreateSoundButton(row, x, width)
	local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetPoint("RIGHT", row, "RIGHT", x, 0)
	return button
end

local function CreateSoundRow(row)
	row.Play = CreateFrame("Button", nil, row)
	row.Play:SetSize(18, 18)
	row.Play:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.Play:SetNormalTexture([[Interface\Common\VoiceChat-Speaker]])
	row.Play:SetHighlightTexture([[Interface\Common\VoiceChat-On]], "ADD")
	row.Play:SetScript("OnClick", function()
		local isPlayed = RSAudioAlerts.PreviewSound(row.sound)
		row:GetParent().Message:SetText(not isPlayed and AL["DESIGNER_SOUND_NOT_PLAYED"] or "")
	end)

	row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.Name:SetPoint("LEFT", row.Play, "RIGHT", 8, 0)
	row.Name:SetPoint("RIGHT", row, "RIGHT", -292, 0)
	row.Name:SetJustifyH("LEFT")
	row.Name:SetWordWrap(false)

	row.Npcs = CreateSoundButton(row, -134, 126)
	row.Npcs:SetScript("OnClick", function() ChooseSound(RSConfigDB.SetSoundPlayedWithNpcs, row.sound) end)
	row.Objects = CreateSoundButton(row, -4, 126)
	row.Objects:SetScript("OnClick", function() ChooseSound(RSConfigDB.SetSoundPlayedWithObjects, row.sound) end)

	row.Delete = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
	row.Delete:SetSize(20, 20)
	row.Delete:SetPoint("RIGHT", row.Npcs, "LEFT", -4, 0)
	row.Delete:SetScript("OnClick", function() ChooseSound(RSConfigDB.DeleteCustomSound, row.sound) end)
end

local function SetSoundButton(button, text, isChosen)
	button:SetText((isChosen and "|cff40ff40" or "|cffffffff")..text.."|r")
	button:SetEnabled(not isChosen)
end

local function UpdateSoundRow(row, sound)
	local customFile = RSConfigDB.GetCustomSound(sound)
	row.sound = sound
	row.Name:SetText(customFile and string.format("|cffffd100%s|r  |cff909090%s|r", sound, customFile) or sound)
	row.Delete:SetShown(customFile ~= nil)
	SetSoundButton(row.Npcs, AL["DESIGNER_SOUND_NPCS"], sound == RSConfigDB.GetSoundPlayedWithNpcs())
	SetSoundButton(row.Objects, AL["DESIGNER_SOUND_OBJECTS"], sound == RSConfigDB.GetSoundPlayedWithObjects())
end

local function CreateSounds(parent)
	local sounds = RSScrollList.Create(parent, SOUND_ROW_HEIGHT, RSAudioAlerts.GetSoundNames, CreateSoundRow, UpdateSoundRow)
	sounds:SetPoint("TOPLEFT", parent, "TOPLEFT", RSSettingsSections.PREVIEW_MARGIN, -RSSettingsSections.PREVIEW_MARGIN)
	sounds:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -RSSettingsSections.PREVIEW_MARGIN, RSSettingsSections.PREVIEW_MARGIN + SOUND_MESSAGE_HEIGHT)

	sounds.Message = sounds:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	sounds.Message:SetPoint("TOPLEFT", sounds, "BOTTOMLEFT", 4, -6)
	sounds.Message:SetPoint("RIGHT", sounds, "RIGHT", -4, 0)
	sounds.Message:SetJustifyH("LEFT")
	sounds.Message:SetTextColor(1, 0.4, 0.4)
	return sounds
end

local function ShowPreview(preview)
	preview.Sounds = preview.Sounds or CreateSounds(preview)
	preview.Sounds:Show()
	preview.Sounds:Refresh()
end

local function HidePreview(preview)
	preview.Sounds:Hide()
end

local function OnOpen(preview)
	newSound.message = ""
	if (preview.Sounds) then
		preview.Sounds.Message:SetText("")
	end
end

local function OnMouseWheel(preview, delta)
	preview.Sounds.ScrollBar:ScrollStepInDirection(-delta)
end

RSSettingsSections.Add("sounds", { GetOptions = GetOptions, ShowPreview = ShowPreview, HidePreview = HidePreview, OnOpen = OnOpen, OnMouseWheel = OnMouseWheel })
