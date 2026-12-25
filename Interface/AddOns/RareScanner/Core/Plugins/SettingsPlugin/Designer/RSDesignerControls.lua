-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSDesignerControls = private.NewLib("RareScannerDesignerControls")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")
local RSSettingsSections = private.ImportLib("RareScannerSettingsSections")

local PREFERRED_KEYS = { "parchment", "tooltip", "header", "rounded", "line", "soft" }
RSDesignerControls.HALF = 0.9

---============================================================================
-- Options of a value of the theme
---============================================================================

function RSDesignerControls.Path(path, key)
	local newPath = {}
	for i, value in ipairs(path) do
		newPath[i] = value
	end
	tinsert(newPath, key)
	return newPath
end

function RSDesignerControls.Resolve(style, path, length)
	local value = style
	for i = 1, length or #path do
		value = value[path[i]]
	end
	return value
end

function RSDesignerControls.GetValue(path)
	return RSDesignerControls.Resolve(RSSettingsFrame.style, path)
end

function RSDesignerControls.SetValue(path, value)
	RSSettingsFrame:ChangeStyle(table.concat(path, "."), function(style)
		RSDesignerControls.Resolve(style, path, #path - 1)[path[#path]] = value
	end)
end

function RSDesignerControls.Labels(list, prefix)
	local labels = {}
	for _, value in ipairs(list) do
		labels[value] = AL[prefix..string.upper(value)]
	end
	return labels
end

function RSDesignerControls.AssetLabels(assets, prefix)
	local labels = {}
	for key, _ in pairs(assets) do
		if (RSButtonStyles.IsAssetAvailable(assets, key)) then
			labels[key] = AL[prefix..string.upper(key)]
		end
	end
	return labels
end

function RSDesignerControls.AvailableOrder(assets, order)
	local available = {}
	for _, key in ipairs(order) do
		if (RSButtonStyles.IsAssetAvailable(assets, key)) then
			tinsert(available, key)
		end
	end
	return available
end

function RSDesignerControls.Header(order, name)
	return { order = order, type = "header", name = name }
end

RSDesignerControls.Group = RSSettingsSections.Group

function RSDesignerControls.Range(order, name, path, min, max, step, width, softMin, softMax)
	return {
		order = order,
		type = "range",
		name = name,
		min = min,
		max = max,
		softMin = softMin,
		softMax = softMax,
		step = step or 1,
		bigStep = step or 1,
		get = function() return RSDesignerControls.GetValue(path) end,
		set = function(_, value) RSDesignerControls.SetValue(path, value) end,
		width = width or "full",
	}
end

function RSDesignerControls.Toggle(order, name, path, width)
	return {
		order = order,
		type = "toggle",
		name = name,
		get = function() return RSDesignerControls.GetValue(path) end,
		set = function(_, value) RSDesignerControls.SetValue(path, value) end,
		width = width or "full",
	}
end

function RSDesignerControls.Color(order, name, path, width)
	return {
		order = order,
		type = "color",
		name = name,
		hasAlpha = true,
		get = function() return unpack(RSDesignerControls.GetValue(path)) end,
		set = function(_, r, g, b, a) RSDesignerControls.SetValue(path, { r, g, b, a }) end,
		width = width or "full",
	}
end

function RSDesignerControls.Select(order, name, path, values, sorting, width)
	return {
		order = order,
		type = "select",
		name = name,
		values = values,
		sorting = sorting,
		get = function() return RSDesignerControls.GetValue(path) end,
		set = function(_, value) RSDesignerControls.SetValue(path, value) end,
		width = width or "full",
	}
end

function RSDesignerControls.HiddenUnless(option, path, ...)
	local values = { ... }
	option.hidden = function()
		local current = RSDesignerControls.GetValue(path)
		for _, value in ipairs(values) do
			if (current == value) then
				return false
			end
		end
		return true
	end
	return option
end

function RSDesignerControls.DisabledUnless(option, ...)
	local paths = { ... }
	option.disabled = function()
		for _, path in ipairs(paths) do
			if (not RSDesignerControls.GetValue(path)) then
				return true
			end
		end
		return false
	end
	return option
end

---============================================================================
-- Art: backgrounds, borders and bars
---============================================================================

local function FirstAvailable(assets)
	for _, key in ipairs(PREFERRED_KEYS) do
		if (assets[key]) then
			return key
		end
	end

	local keys = {}
	for key, _ in pairs(assets) do
		if (RSButtonStyles.IsAssetAvailable(assets, key)) then
			tinsert(keys, key)
		end
	end
	table.sort(keys)
	return keys[1]
end

local function IsDark(color)
	return color[1] + color[2] + color[3] < 0.3
end

-- The color tints the textures: the dark one of a shape would hide the art of a game texture, and the white one
-- of a game texture would give a white shape
local function ResetTint(art, isBorder)
	if (art.type == "game" and art.key ~= "pixel") then
		art.color = { 1, 1, 1, 1 }
		art.gradient = false
	elseif (not isBorder and art.color[1] + art.color[2] + art.color[3] > 2.9) then
		art.color = { 0.1, 0.12, 0.17, 0.95 }
	end
end

local function IsBackdropBorder(art)
	return art.type == "game" and RSButtonStyles.BORDERS[art.key] and RSButtonStyles.BORDERS[art.key].edgeFile ~= nil
end

local function GetElementSize(style, path)
	local element = RSDesignerControls.Resolve(style, path, #path - 1)
	if (element.width) then
		return element.width, element.height
	end
	if (path[1] == "wanted") then
		return style.frame.width, style.frame.height
	elseif (path[1] == "resume") then
		return style.stop.width, style.stop.height
	end
	return RSSettingsFrame.Preview.LootBar.Panel:GetSize()
end

-- assetsByType: assets of each type (game, rs) and prefixes: prefix of their literals
-- features: inset, noSize, gradient, size, sizeName, scale, height, hover, border, shadow
function RSDesignerControls.ArtArgs(path, types, assetsByType, prefixes, features)
	local args = {}

	args.type = RSDesignerControls.Select(1, AL["DESIGNER_TYPE"], RSDesignerControls.Path(path, "type"), RSDesignerControls.Labels(types, "DESIGNER_TYPE_"), types, RSDesignerControls.HALF)
	args.type.set = function(_, value)
		if (value == RSDesignerControls.GetValue(path).type) then
			return
		end

		RSSettingsFrame:ChangeStyle(nil, function(style)
			local art = RSDesignerControls.Resolve(style, path)
			local assets = assetsByType[value]
			art.type = value
			if (assets and not assets[art.key]) then
				art.key = FirstAvailable(assets)
			end
			if (features.shadow) then
				art.radius = RSButtonStyles.GetCornerRadius(style.frame)
			else
				ResetTint(art, features.border)
			end
		end)
	end
	local function SetKey(_, value)
		RSSettingsFrame:ChangeStyle(nil, function(style)
			local art = RSDesignerControls.Resolve(style, path)
			art.key = value
			if (features.border and art.type == "game") then
				if (IsDark(art.color)) then
					ResetTint(art, true)
				end
				art.scale = RSButtonStyles.GetFittingScale(value, select(2, GetElementSize(style, path)))
			end
			art.textureX = 0.5
			art.textureY = 0.5
		end)
	end

	if (assetsByType.rs) then
		args.rsKey = RSDesignerControls.HiddenUnless(RSDesignerControls.Select(2, AL["DESIGNER_TEXTURE"], RSDesignerControls.Path(path, "key"), RSDesignerControls.AssetLabels(assetsByType.rs, prefixes.rs), nil, RSDesignerControls.HALF), RSDesignerControls.Path(path, "type"), "rs")
		args.rsKey.set = SetKey
	end
	if (assetsByType.game) then
		local labels = RSDesignerControls.AssetLabels(assetsByType.game, prefixes.game)
		args.gameKey = RSDesignerControls.HiddenUnless({
			order = 2,
			type = "execute",
			name = AL["DESIGNER_CHOOSE_TEXTURE"],
			desc = function()
				local key = RSDesignerControls.GetValue(path).key
				return labels[key] or key
			end,
			func = function()
				RSSettingsFrame.Gallery:Open({
					isBorder = features.border,
					assets = assetsByType.game,
					labels = labels,
					get = function() return RSDesignerControls.GetValue(path).key end,
					set = function(key) SetKey(nil, key) end,
				})
			end,
			width = RSDesignerControls.HALF,
		}, RSDesignerControls.Path(path, "type"), "game")
	end

	local visibleTypes = {}
	for _, artType in ipairs(types) do
		if (artType ~= "none") then
			tinsert(visibleTypes, artType)
		end
	end

	args.color = RSDesignerControls.HiddenUnless(RSDesignerControls.Color(3, AL["DESIGNER_COLOR"], RSDesignerControls.Path(path, "color"), features.hover and RSDesignerControls.HALF or "full"), RSDesignerControls.Path(path, "type"), unpack(visibleTypes))
	if (features.hover) then
		args.hoverColor = RSDesignerControls.HiddenUnless(RSDesignerControls.Color(4, AL["DESIGNER_HOVER_COLOR"], RSDesignerControls.Path(path, "hoverColor"), RSDesignerControls.HALF), RSDesignerControls.Path(path, "type"), unpack(visibleTypes))
	end

	if (features.gradient) then
		args.gradient = RSDesignerControls.HiddenUnless(RSDesignerControls.Toggle(5, AL["DESIGNER_GRADIENT"], RSDesignerControls.Path(path, "gradient")), RSDesignerControls.Path(path, "type"), unpack(visibleTypes))
		local gradientHidden = function()
			local art = RSDesignerControls.GetValue(path)
			return art.type == "none" or not art.gradient
		end
		args.gradientColor = RSDesignerControls.Color(6, AL["DESIGNER_GRADIENT_COLOR"], RSDesignerControls.Path(path, "gradientColor"), RSDesignerControls.HALF)
		args.gradientColor.hidden = gradientHidden
		args.orientation = RSDesignerControls.Select(7, AL["DESIGNER_ORIENTATION"], RSDesignerControls.Path(path, "orientation"), RSDesignerControls.Labels(RSButtonStyles.ORIENTATIONS, "DESIGNER_ORIENTATION_"), RSButtonStyles.ORIENTATIONS, RSDesignerControls.HALF)
		args.orientation.hidden = gradientHidden
	end

	if (assetsByType.game and not features.border) then
		local fits = { crop = AL["DESIGNER_FIT_CROP"], full = AL["DESIGNER_FIT_FULL"] }
		args.fit = RSDesignerControls.HiddenUnless(RSDesignerControls.Select(7.5, AL["DESIGNER_FIT"], RSDesignerControls.Path(path, "stretch"), fits, { "crop", "full" }), RSDesignerControls.Path(path, "type"), "game")
		args.fit.desc = AL["DESIGNER_FIT_DESC"]
		args.fit.get = function() return RSDesignerControls.GetValue(path).stretch and "full" or "crop" end
		args.fit.set = function(_, value)
			RSSettingsFrame:ChangeStyle(nil, function(style)
				local art = RSDesignerControls.Resolve(style, path)
				art.stretch = value == "full"
				if (art.stretch) then
					art.inset = 0
				end
			end)
		end

		local function GetAtlas()
			local art = RSDesignerControls.GetValue(path)
			local asset = art.type == "game" and RSButtonStyles.GetGameTexture(assetsByType.game, art.key)
			return asset and asset.atlas
		end

		local function GetCropRatio()
			local art = RSDesignerControls.GetValue(path)
			local atlas = GetAtlas()
			if (not atlas or art.stretch) then
				return 1
			end
			local width, height = GetElementSize(RSSettingsFrame.style, path)
			local inset = features.inset and art.inset * 2 or 0
			return RSButtonStyles.GetCropRatio(atlas, width - inset, (features.height and art.height or height) - inset) or 1
		end
		args.textureX = RSDesignerControls.Range(7.6, AL["DESIGNER_TEXTURE_X"], RSDesignerControls.Path(path, "textureX"), 0, 1, 0.01)
		args.textureX.isPercent = true
		args.textureX.hidden = function() return GetCropRatio() > 0.99 end
		args.textureY = RSDesignerControls.Range(7.7, AL["DESIGNER_TEXTURE_Y"], RSDesignerControls.Path(path, "textureY"), 0, 1, 0.01)
		args.textureY.isPercent = true
		args.textureY.hidden = function() return GetCropRatio() < 1.01 end

		if (not features.height and not features.noSize) then
			args.adaptSize = {
				order = 7.8,
				type = "execute",
				name = AL["DESIGNER_ADAPT_SIZE"],
				desc = AL["DESIGNER_ADAPT_SIZE_DESC"],
				func = function()
					local atlas = GetAtlas()
					local height = atlas and RSButtonStyles.GetHeightForAtlas(atlas, RSDesignerControls.Resolve(RSSettingsFrame.style, path, #path - 1).width)
					if (not height) then
						return
					end

					RSSettingsFrame:ChangeStyle(nil, function(style)
						local art = RSDesignerControls.Resolve(style, path)
						RSDesignerControls.Resolve(style, path, #path - 1).height = height
						art.stretch = true
						art.inset = 0
					end)
					RSSettingsFrame:CenterPreview()
				end,
				hidden = function()
					local atlas = GetAtlas()
					return not atlas or not RSButtonStyles.GetHeightForAtlas(atlas, 100)
				end,
				width = "full",
			}
		end
	end
	if (features.inset) then
		args.inset = RSDesignerControls.Range(8, AL["DESIGNER_INSET"], RSDesignerControls.Path(path, "inset"), -64, 32, 1, nil, -32, 32)
		args.inset.desc = AL["DESIGNER_INSET_DESC"]
	end
	if (features.size) then
		local sizeName = function()
			if (features.sizeName) then
				return features.sizeName
			end
			return RSDesignerControls.GetValue(path).type == "rs" and AL["DESIGNER_CORNER_SIZE"] or AL["DESIGNER_BORDER_SIZE"]
		end
		args.size = RSDesignerControls.Range(9, sizeName, RSDesignerControls.Path(path, "size"), 1, 64, 1)
		args.size.hidden = function()
			local art = RSDesignerControls.GetValue(path)
			return RSButtonStyles.IsRoundArt(art) or not (art.type == "rs" or (features.border and IsBackdropBorder(art)))
		end
	end
	if (features.scale) then
		args.scale = RSDesignerControls.Range(10, AL["DESIGNER_BORDER_SCALE"], RSDesignerControls.Path(path, "scale"), 0.1, 3, 0.01)
		args.scale.hidden = function()
			local art = RSDesignerControls.GetValue(path)
			return art.type ~= "game" or IsBackdropBorder(art)
		end
	end
	if (features.shadow) then
		args.radius = RSDesignerControls.HiddenUnless(RSDesignerControls.Range(10, AL["DESIGNER_SHADOW_RADIUS"], RSDesignerControls.Path(path, "radius"), 0, 64, 1), RSDesignerControls.Path(path, "type"), "rs")
		args.radius.desc = AL["DESIGNER_SHADOW_RADIUS_DESC"]
	end
	if (features.border or features.shadow) then
		args.extraWidth = RSDesignerControls.Range(12, AL["DESIGNER_EXTRA_WIDTH"], RSDesignerControls.Path(path, "extraWidth"), -400, 400, 2, RSDesignerControls.HALF, -50, 100)
		args.extraHeight = RSDesignerControls.Range(13, AL["DESIGNER_EXTRA_HEIGHT"], RSDesignerControls.Path(path, "extraHeight"), -400, 400, 2, RSDesignerControls.HALF, -50, 100)
	end
	if (features.border) then
		args.offsetX = RSDesignerControls.Range(14, AL["DESIGNER_X"], RSDesignerControls.Path(path, "offsetX"), -200, 200, 1, RSDesignerControls.HALF, -50, 50)
		args.offsetY = RSDesignerControls.Range(15, AL["DESIGNER_Y"], RSDesignerControls.Path(path, "offsetY"), -200, 200, 1, RSDesignerControls.HALF, -50, 50)
		args.additive = RSDesignerControls.Toggle(11, AL["DESIGNER_ADDITIVE"], RSDesignerControls.Path(path, "additive"))
		args.additive.desc = AL["DESIGNER_ADDITIVE_DESC"]
		args.additive.hidden = args.scale.hidden
	end
	for _, key in ipairs({ "extraWidth", "extraHeight", "offsetX", "offsetY" }) do
		if (args[key]) then
			RSDesignerControls.HiddenUnless(args[key], RSDesignerControls.Path(path, "type"), unpack(visibleTypes))
		end
	end
	if (features.height) then
		args.height = RSDesignerControls.HiddenUnless(RSDesignerControls.Range(11, AL["DESIGNER_BAR_HEIGHT"], RSDesignerControls.Path(path, "height"), 0, 60, 1), RSDesignerControls.Path(path, "type"), unpack(visibleTypes))
	end

	return args
end

local BACKGROUND_PREFIXES = { game = "DESIGNER_BACKGROUND_", rs = "DESIGNER_RS_BACKGROUND_" }
local BORDER_PREFIXES = { game = "DESIGNER_BORDER_", rs = "DESIGNER_RS_BORDER_" }

function RSDesignerControls.BackgroundArgs(path, noSize)
	return RSDesignerControls.ArtArgs(path, RSButtonStyles.BACKGROUND_TYPES, RSButtonStyles.BACKGROUND_ASSETS, BACKGROUND_PREFIXES, { inset = true, gradient = true, size = true, noSize = noSize })
end

function RSDesignerControls.BorderArgs(path, hover)
	return RSDesignerControls.ArtArgs(path, RSButtonStyles.BORDER_TYPES, RSButtonStyles.BORDER_ASSETS, BORDER_PREFIXES, { size = true, scale = true, hover = hover, border = true })
end

function RSDesignerControls.ShadowArgs(path)
	return RSDesignerControls.ArtArgs(path, RSButtonStyles.SHADOW_TYPES, RSButtonStyles.SHADOW_ASSETS, { rs = "DESIGNER_SHADOW_" }, { size = true, sizeName = AL["DESIGNER_SHADOW_SIZE"], shadow = true })
end

---============================================================================
-- Texts
---============================================================================

function RSDesignerControls.TextArgs(path, showName, parentPath)
	local args = {
		font = RSDesignerControls.Select(1, AL["DESIGNER_FONT"], RSDesignerControls.Path(path, "font"), RSButtonSkin.GetUsableFonts, nil, RSDesignerControls.HALF),
		size = RSDesignerControls.Range(2, AL["DESIGNER_FONT_SIZE"], RSDesignerControls.Path(path, "size"), 6, 40, 1, RSDesignerControls.HALF),
		color = RSDesignerControls.Color(3, AL["DESIGNER_COLOR"], RSDesignerControls.Path(path, "color"), RSDesignerControls.HALF),
		outline = RSDesignerControls.Select(4, AL["DESIGNER_OUTLINE"], RSDesignerControls.Path(path, "outline"), RSDesignerControls.Labels(RSButtonStyles.OUTLINES, "DESIGNER_OUTLINE_"), RSButtonStyles.OUTLINES, RSDesignerControls.HALF),
		shadow = RSDesignerControls.Toggle(6, AL["DESIGNER_SHADOW"], RSDesignerControls.Path(path, "shadow"), RSDesignerControls.HALF),
	}
	if (RSDesignerControls.GetValue(path).justify) then
		args.justify = RSDesignerControls.Select(5, AL["DESIGNER_JUSTIFY"], RSDesignerControls.Path(path, "justify"), RSDesignerControls.Labels(RSButtonStyles.JUSTIFY, "DESIGNER_JUSTIFY_"), RSButtonStyles.JUSTIFY, RSDesignerControls.HALF)
	end
	args.font.dialogControl = "LSM30_Font"
	for _, option in pairs(args) do
		RSDesignerControls.DisabledUnless(option, RSDesignerControls.Path(path, "show"), parentPath)
	end
	args.show = RSDesignerControls.Toggle(0, AL["DESIGNER_SHOW_"..showName], RSDesignerControls.Path(path, "show"))
	if (parentPath) then
		RSDesignerControls.DisabledUnless(args.show, parentPath)
	end
	return args
end

function RSDesignerControls.TextBoxArgs(path, ...)
	return RSDesignerControls.DisabledUnless(RSDesignerControls.Group(20, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs(RSDesignerControls.Path(path, "background"), true)), RSDesignerControls.Path(path, "show"), ...),
		RSDesignerControls.DisabledUnless(RSDesignerControls.Group(21, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs(RSDesignerControls.Path(path, "border"))), RSDesignerControls.Path(path, "show"), ...)
end

---============================================================================
-- Arrows
---============================================================================

local ARROW_ORDER = { "classic", "chevron", "chevronbold", "double", "triangle", "rounded", "simple", "dart", "circle", "gold", "gem", "feather", "fire", "common", "npe" }

function RSDesignerControls.ArrowArgs(elementKey)
	local order = RSDesignerControls.AvailableOrder(RSButtonStyles.ARROWS, ARROW_ORDER)
	local labels = RSDesignerControls.Labels(order, "DESIGNER_ARROWS_")
	local function GetKey()
		return RSSettingsFrame.style[elementKey].key
	end

	local args = {
		key = {
			order = 1,
			type = "execute",
			name = AL["DESIGNER_CHOOSE_ARROWS"],
			desc = function() return labels[GetKey()] or GetKey() end,
			func = function()
				RSSettingsFrame.Gallery:Open({
					isArrow = true,
					assets = RSButtonStyles.ARROWS,
					labels = labels,
					order = order,
					get = GetKey,
					set = function(key)
						RSSettingsFrame:ChangeStyle(nil, function(style)
							local asset = RSButtonStyles.ARROWS[key]
							local arrows = style[elementKey]
							arrows.key = key
							arrows.mirror = false
							arrows.color = asset and asset.color or { 1, 1, 1, 1 }
						end)
					end,
				})
			end,
			width = RSDesignerControls.HALF,
		},
		color = RSDesignerControls.Color(2, AL["DESIGNER_COLOR"], { elementKey, "color" }, RSDesignerControls.HALF),
		iconScale = RSDesignerControls.Range(3, AL["DESIGNER_ARROW_SCALE"], { elementKey, "iconScale" }, 0.1, 1, 0.01),
		mirror = RSDesignerControls.Toggle(4, AL["DESIGNER_ARROW_MIRROR"], { elementKey, "mirror" }),
		grouped = RSDesignerControls.Toggle(4.2, AL["DESIGNER_ARROWS_GROUPED"], { elementKey, "grouped" }),
		gap = RSDesignerControls.Range(4.3, AL["DESIGNER_ARROWS_GAP"], { elementKey, "gap" }, 0, 200, 1, nil, 0, 100),
		background = RSDesignerControls.Group(5, AL["DESIGNER_BACKGROUND"], RSDesignerControls.BackgroundArgs({ elementKey, "background" })),
		border = RSDesignerControls.Group(6, AL["DESIGNER_BORDER"], RSDesignerControls.BorderArgs({ elementKey, "border" })),
	}
	args.iconScale.isPercent = true
	args.grouped.set = function(_, value)
		RSSettingsFrame:ChangeStyle(nil, function(style)
			local arrows = style[elementKey]
			local default = RSButtonStyles.GetDefaultStyle()[elementKey]
			arrows.grouped = value
			arrows.x = value and 0 or default.x
			arrows.y = value and elementKey == "arrows" and (style.frame.height + arrows.height) / 2 + 4 or default.y
		end)
	end
	args.gap.hidden = function() return not RSDesignerControls.GetValue({ elementKey, "grouped" }) end
	args.mirror.hidden = function() return RSButtonStyles.ARROWS[GetKey()] ~= nil end
	return args
end
