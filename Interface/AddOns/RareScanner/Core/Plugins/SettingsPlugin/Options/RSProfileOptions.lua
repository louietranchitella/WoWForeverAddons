-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local RareScanner = LibStub("AceAddon-3.0"):GetAddon("RareScanner")
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner internal libraries
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

-- Group with some of the options of AceDBOptions, that has its own texts in every language
local function GetGroup(profiles, order, name, keys)
	local args = {}
	for i, key in ipairs(keys) do
		args[key] = {}
		for field, value in pairs(profiles.args[key]) do
			args[key][field] = value
		end
		args[key].order = i
		if (args[key].type ~= "description") then
			args[key].width = "full"
		elseif (type(args[key].name) == "string") then
			args[key].name = strtrim(args[key].name)
		end
	end

	local group = RSSettingsSections.Group(order, name, args)
	group.handler = profiles.handler
	return group
end

local function GetOptions()
	local profiles = RareScanner:GetOptionsTable()
	local options = {
		current = GetGroup(profiles, 1, AL["PROFILES"], { "desc", "current" }),
		choose = GetGroup(profiles, 3, profiles.args.choose.name, { "choosedesc", "choose", "new" }),
		copy = GetGroup(profiles, 4, profiles.args.copyfrom.name, { "copydesc", "copyfrom" }),
		delete = GetGroup(profiles, 5, profiles.args.delete.name, { "deldesc", "delete" }),
		reset = GetGroup(profiles, 2, profiles.args.reset.name, { "descreset", "reset" }),
	}
	options.reset.args.reset.confirm = true
	return options
end

RSSettingsSections.Add("profiles", { GetOptions = GetOptions, secondColumn = { choose = true, copy = true, delete = true } })
