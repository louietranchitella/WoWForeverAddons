-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")
local RSDesignerControls = private.ImportLib("RareScannerDesignerControls")

local OVERLAY_ORDER = { "explorer", "explorergold", "ring", "ringthick", "ringdouble", "elite", "rareelite", "rareelitewinged", "boss" }

local function SetOverlay(model, key)
	local asset = RSButtonStyles.PORTRAIT_OVERLAYS[key]
	model.overlay = {
		key = key,
		scale = asset and (asset.scale or 1) or RSButtonStyles.PORTRAIT_OVERLAY_SCALE,
		x = 0,
		y = 0,
		mirror = model.overlay.mirror,
		behind = asset ~= nil and asset.behind == true,
		color = asset and asset.color or { 1, 1, 1, 1 },
	}
end

local function SetModelMode(value)
	if (value == RSSettingsFrame.style.model.mode) then
		return
	end

	RSSettingsFrame.Gallery:Hide()
	RSSettingsFrame:ChangeStyle(nil, function(style)
		local model = style.model
		model.mode = value
		if (value == "portrait") then
			RSSettingsFrame.modelSize = { model.width, model.height }
			local size = math.min(model.width, model.height, RSButtonStyles.PORTRAIT_SIZE)
			model.width, model.height = size, size
			model.mask = "circle"
			if (model.overlay.key == "none" and RSButtonStyles.IsAssetAvailable(RSButtonStyles.PORTRAIT_OVERLAYS, "explorer")) then
				SetOverlay(model, "explorer")
			end
		elseif (RSSettingsFrame.modelSize) then
			model.width, model.height = unpack(RSSettingsFrame.modelSize)
		end
	end)
end

local function OverlayArgs()
	local path = { "model", "overlay" }
	local overlays = RSButtonStyles.PORTRAIT_OVERLAYS
	local labels = RSDesignerControls.Labels(RSDesignerControls.AvailableOrder(overlays, OVERLAY_ORDER), "DESIGNER_OVERLAY_")
	local hiddenIfNone = function() return RSDesignerControls.GetValue(path).key == "none" end

	local function SetKey(key)
		RSSettingsFrame:ChangeStyle(nil, function(style) SetOverlay(style.model, key) end)
	end

	local args = {
		color = RSDesignerControls.Color(2, AL["DESIGNER_COLOR"], RSDesignerControls.Path(path, "color")),
		mirror = RSDesignerControls.Toggle(3, AL["DESIGNER_MIRROR"], RSDesignerControls.Path(path, "mirror"), RSDesignerControls.HALF),
		behind = RSDesignerControls.Toggle(3.5, AL["DESIGNER_OVERLAY_BEHIND"], RSDesignerControls.Path(path, "behind"), RSDesignerControls.HALF),
		scale = RSDesignerControls.Range(4, AL["DESIGNER_SCALE"], RSDesignerControls.Path(path, "scale"), 0.2, 3, 0.01),
		x = RSDesignerControls.Range(5, AL["DESIGNER_X"], RSDesignerControls.Path(path, "x"), -800, 800, 1, RSDesignerControls.HALF, -60, 60),
		y = RSDesignerControls.Range(6, AL["DESIGNER_Y"], RSDesignerControls.Path(path, "y"), -800, 800, 1, RSDesignerControls.HALF, -60, 60),
	}
	for _, option in pairs(args) do
		option.hidden = hiddenIfNone
	end
	args.mirror.hidden = function()
		local asset = RSButtonStyles.GetPortraitOverlay(RSDesignerControls.GetValue(path).key)
		return not asset or not asset.atlas
	end

	args.type = RSDesignerControls.Select(1, AL["DESIGNER_TYPE"], path, RSDesignerControls.Labels({ "none", "game" }, "DESIGNER_TYPE_"), { "none", "game" }, RSDesignerControls.HALF)
	args.type.get = function() return hiddenIfNone() and "none" or "game" end
	args.type.set = function(_, value)
		if (value == args.type.get()) then
			return
		elseif (value == "none") then
			RSSettingsFrame.Gallery:Hide()
			RSSettingsFrame.lastOverlay = RSDesignerControls.GetValue(path).key
			SetKey("none")
		else
			SetKey(RSSettingsFrame.lastOverlay or RSDesignerControls.AvailableOrder(overlays, OVERLAY_ORDER)[1])
		end
	end
	args.gallery = {
		order = 1.5,
		type = "execute",
		name = AL["DESIGNER_CHOOSE_TEXTURE"],
		desc = function()
			local key = RSDesignerControls.GetValue(path).key
			return labels[key] or key
		end,
		hidden = hiddenIfNone,
		func = function()
			RSSettingsFrame.Gallery:Open({
				isPortrait = true,
				assets = overlays,
				labels = labels,
				order = RSDesignerControls.AvailableOrder(overlays, OVERLAY_ORDER),
				get = function() return RSDesignerControls.GetValue(path).key end,
				set = SetKey,
			})
		end,
		width = RSDesignerControls.HALF,
	}
	args.star = RSDesignerControls.Toggle(7, AL["DESIGNER_STAR"], { "model", "star" })
	args.star.hidden = function() return not RSButtonStyles.GetStarAtlas() end
	return args
end

local function IsRare()
	return RSSettingsFrame.editedKind == "npc"
end

-- The treasures and the events: an image of the game, hidden by default
local function GetImageValues()
	local values = {}
	for _, atlas in ipairs(RSButtonStyles.ENTITY_IMAGES[RSSettingsFrame.editedKind] or {}) do
		if (C_Texture.GetAtlasInfo(atlas)) then
			values[atlas] = string.format("|A:%s:20:20|a  %s", atlas, AL["DESIGNER_ENTITY_IMAGE_"..string.upper((string.gsub(atlas, "-", "_")))])
		end
	end
	return values
end

local function ImageArgs()
	local args = {
		show = RSDesignerControls.Toggle(1, AL["DESIGNER_ENTITY_IMAGE_SHOW"], { "model", "entityShow" }),
		image = RSDesignerControls.Select(2, AL["DESIGNER_ENTITY_IMAGE"], { "model", "entityAtlas" }, GetImageValues, function()
			local sorting = {}
			for _, atlas in ipairs(RSButtonStyles.ENTITY_IMAGES[RSSettingsFrame.editedKind] or {}) do
				if (C_Texture.GetAtlasInfo(atlas)) then
					tinsert(sorting, atlas)
				end
			end
			return sorting
		end),
	}
	args.image.disabled = function() return not RSDesignerControls.GetValue({ "model", "entityShow" }) end
	return args
end

local function ProfileToggle(order, name, desc, get, set)
	return {
		order = order,
		type = "toggle",
		name = name,
		desc = desc,
		get = function() return get() end,
		set = function(_, value) set(value) end,
		width = "full",
	}
end

local function GetOptions()
	local modePath = { "model", "mode" }
	local args = {
		mode = RSDesignerControls.Select(1, AL["DESIGNER_MODEL_MODE"], modePath, RSDesignerControls.Labels(RSButtonStyles.MODEL_MODES, "DESIGNER_MODEL_MODE_"), RSButtonStyles.MODEL_MODES),
		mask = RSDesignerControls.HiddenUnless(RSDesignerControls.Select(2, AL["DESIGNER_MASK"], { "model", "mask" }, RSDesignerControls.Labels(RSButtonStyles.MASKS, "DESIGNER_MASK_"), RSButtonStyles.MASKS), modePath, "portrait"),
		overlay = RSDesignerControls.HiddenUnless(RSDesignerControls.Group(6, AL["DESIGNER_OVERLAY"], OverlayArgs()), modePath, "portrait"),
		background = RSDesignerControls.Group(7, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ "model", "background" })),
		border = RSDesignerControls.Group(8, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ "model", "border" })),
	}
	args.mode.set = function(_, value) SetModelMode(value) end
	args.whole = RSDesignerControls.HiddenUnless(RSDesignerControls.Select(2, AL["DESIGNER_MODEL_SIZE"], { "model", "whole" }, { whole = AL["DESIGNER_MODEL_SIZE_WHOLE"], zoom = AL["DESIGNER_MODEL_SIZE_ZOOM"] }, { "whole", "zoom" }), modePath, "model")
	args.whole.desc = AL["DESIGNER_MODEL_SIZE_DESC"]
	args.whole.get = function() return RSDesignerControls.GetValue({ "model", "whole" }) and "whole" or "zoom" end
	args.whole.set = function(_, value) RSDesignerControls.SetValue({ "model", "whole" }, value == "whole") end
	for _, option in pairs(args) do
		option.disabled = function() return not RSConfigDB.IsDisplayingModel() end
	end
	args.display = ProfileToggle(0, AL["DISPLAY_MINIATURE"], AL["DESIGNER_PROFILE_OPTION_DESC"], RSConfigDB.IsDisplayingModel, function(value) RSSettingsFrame:SetDisplayingModel(value) end)

	-- The options of the model only for the rares
	for key, option in pairs(args) do
		local hidden = option.hidden
		option.hidden = function() return not IsRare() or (hidden and hidden()) end
		if (key == "background" or key == "border" or key == "overlay") then
			option.hidden = hidden
			option.disabled = function() if (IsRare()) then return not RSConfigDB.IsDisplayingModel() end return not RSDesignerControls.GetValue({ "model", "entityShow" }) end
		end
	end
	args.image = RSDesignerControls.Group(0.5, AL["DESIGNER_ENTITY_IMAGE"], ImageArgs())
	args.image.hidden = IsRare
	args.image.disabled = function() return IsRare() and not RSConfigDB.IsDisplayingModel() end
	return args
end

RSSettingsSections.Add("model", { isAlert = true, GetOptions = GetOptions })
