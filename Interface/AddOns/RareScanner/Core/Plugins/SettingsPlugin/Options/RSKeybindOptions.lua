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
local RSUtils = private.ImportLib("RareScannerUtils")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local function IsButtonHidden()
	return not RSConfigDB.IsButtonDisplaying()
end

-- C_KeyBindings.GetBindingByKey returns the action of the base key if the combination (e.g. CTRL-DELETE) isn't in use
local function IsExactBinding(bindingAction, key)
	local key1, key2 = GetBindingKey(bindingAction)
	return (key1 and key1:upper() == key:upper()) or (key2 and key2:upper() == key:upper())
end

-- GetKey, SetKey: the ones of this option. GetOtherKey: the one that can't be repeated
local function Keybinding(order, name, desc, mouseButton, GetKey, SetKey, GetOtherKey)
	return {
		order = order,
		type = "keybinding",
		name = name,
		desc = desc,
		get = GetKey,
		set = function(_, value)
			-- Unbind previous key
			if (GetKey()) then
				SetBinding(GetKey())
			end

			-- Bind new key
			SetKey(value)
			if (value) then
				SetBindingClick(value, RSConstants.RS_BUTTON_NAME, mouseButton)
			end
		end,
		validate = function(_, value)
			local bindingAction = value and C_KeyBindings.GetBindingByKey(value)
			if (bindingAction and IsExactBinding(bindingAction, value)
				and (not RSUtils.Contains(bindingAction, RSConstants.RS_BUTTON_NAME) or value == GetOtherKey())) then
				return string.format(AL["KEYBINDING_ERROR"], bindingAction)
			end
			return true
		end,
		width = "relative",
		relWidth = 0.49,
		disabled = IsButtonHidden,
	}
end

local function GetOptions()
	return {
		note = {
			order = 0,
			type = "description",
			name = string.format("|cffff9933"..AL["DESIGNER_DISABLED_NOTE"].."|r", AL["DISPLAY_BUTTON"], RSSettingsSections.GetMenuPath({ AL["DESIGNER_GROUP_GENERAL"], AL["DESIGNER_GROUP_ALERTBEHAVIOR"], AL["DESIGNER_SECTION_ALERTBEHAVIOR"] }, "|cffff9933")),
			arg = "alertBehavior/displayButton",
			hidden = function() return not IsButtonHidden() end,
		},
		button = RSSettingsSections.Group(1, AL["MAIN_BUTTON_OPTIONS"], {
			target = Keybinding(1, AL["KEYBINDING_TARGET"], AL["KEYBINDING_TARGET_DESC"], "LeftButton",
				RSConfigDB.GetClickKeybinding, RSConfigDB.SetClickKeybinding, RSConfigDB.GetHideKeybinding),
			hide = Keybinding(2, AL["KEYBINDING_HIDE"], AL["KEYBINDING_HIDE_DESC"], "RightButton",
				RSConfigDB.GetHideKeybinding, RSConfigDB.SetHideKeybinding, RSConfigDB.GetClickKeybinding),
		}),
	}
end

RSSettingsSections.Add("keybinds", { GetOptions = GetOptions })
