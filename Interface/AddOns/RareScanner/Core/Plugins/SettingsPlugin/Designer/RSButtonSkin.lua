-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local LSM = LibStub("LibSharedMedia-3.0")

local RSButtonSkin = private.NewLib("RareScannerButtonSkin")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")

local CIRCLE_MASK = [[Interface\CharacterFrame\TempPortraitAlphaMask]]
local WHITE = [[Interface\Buttons\WHITE8X8]]
local NINE_SLICE_PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
local FONT_SAMPLE = "Flagglemurk the Cruel WMQ 0123456789"

---============================================================================
-- Components shared by the main button and the preview of the designer
---============================================================================

local function CreateSlices(frame, layer, subLevel)
	local slices = {}
	for i = 1, 9 do
		slices[i] = frame:CreateTexture(nil, layer, nil, subLevel)
		slices[i]:Hide()
	end
	return slices
end

local function CreateArtFrames(parent, frameLevel)
	parent.Background = parent:CreateTexture(nil, "BACKGROUND")
	parent.BackgroundSlices = CreateSlices(parent, "BACKGROUND")
	parent.Backdrop = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	parent.Backdrop:SetAllPoints(parent)
	parent.NineSlice = CreateFrame("Frame", nil, parent)
	parent.NineSlice:SetAllPoints(parent)
	parent.Slices = CreateFrame("Frame", nil, parent)
	parent.Slices:SetAllPoints(parent)
	parent.BorderSlices = CreateSlices(parent.Slices, "BORDER")
	if (frameLevel) then
		parent.Backdrop:SetFrameLevel(frameLevel)
		parent.NineSlice:SetFrameLevel(frameLevel)
		parent.Slices:SetFrameLevel(frameLevel)
	end
end

local function CreateLootPanel(lootBar)
	lootBar.Panel = CreateFrame("Frame", nil, lootBar)
	lootBar.Panel:SetPoint("CENTER")
	lootBar.Panel:SetFrameLevel(lootBar:GetFrameLevel())
	CreateArtFrames(lootBar.Panel, lootBar:GetFrameLevel())
end

local function CreateTextBox(parent, frameLevel)
	local box = CreateFrame("Frame", nil, parent)
	box:SetFrameLevel(frameLevel)
	CreateArtFrames(box, frameLevel)
	box.Text = box:CreateFontString(nil, "OVERLAY")
	box.Text:SetPoint("CENTER")
	return box
end

local function CreateLootPager(button)
	local lootBar = button.LootBar
	local frameLevel = lootBar:GetFrameLevel() + 5
	for _, name in ipairs({ "LootPreviousButton", "LootNextButton" }) do
		local arrow = CreateFrame("Button", nil, lootBar)
		arrow:SetFrameLevel(frameLevel)
		CreateArtFrames(arrow)
		arrow.Texture = arrow:CreateTexture(nil, "ARTWORK")
		arrow.Texture:SetPoint("CENTER")
		arrow.HighlightTexture = arrow:CreateTexture(nil, "HIGHLIGHT")
		arrow.HighlightTexture:SetAllPoints(arrow.Texture)
		arrow:SetScript("OnClick", function()
			if (lootBar.OnPageChanged) then
				lootBar.OnPageChanged(lootBar.page + (name == "LootNextButton" and 1 or -1))
			end
		end)
		arrow:Hide()
		button[name] = arrow
	end

	local texts = CreateFrame("Frame", nil, lootBar)
	texts:SetAllPoints(lootBar)
	texts:SetFrameLevel(frameLevel)
	button.LootPageText = texts:CreateFontString(nil, "OVERLAY")
	button.LootCounter = CreateTextBox(lootBar, frameLevel)
end

local function CreateActionButton(button, name, template)
	local actionButton = CreateFrame("Button", name, button, template)
	CreateArtFrames(actionButton)
	actionButton.Label = actionButton:CreateFontString(nil, "OVERLAY")
	actionButton.Label:SetPoint("CENTER")
	actionButton:SetFontString(actionButton.Label)
	return actionButton
end

local function CreateNavigation(button, template, isPreview)
	local nav = CreateFrame("Frame", nil, button, not isPreview and template or nil)
	if (isPreview) then
		nav.Texture = nav:CreateTexture(nil, "ARTWORK")
		nav.HighlightTexture = nav:CreateTexture(nil, "HIGHLIGHT")
	end
	nav:SetFrameLevel(button:GetFrameLevel() + 10)
	CreateArtFrames(nav)
	nav.Texture:ClearAllPoints()
	nav.Texture:SetPoint("CENTER")
	nav.HighlightTexture:ClearAllPoints()
	nav.HighlightTexture:SetAllPoints(nav.Texture)
	return nav
end

-- Levels under the button: panels behind the frame, frame, its border and panels over it
local NUM_PANELS = #RSButtonStyles.PANEL_KEYS
local SKIN_LEVEL = -NUM_PANELS - 4

local function CreateTimerBar(button)
	button.TimerBar = CreateFrame("Frame", nil, button)
	button.TimerBar:SetFrameLevel(button:GetFrameLevel() + 2)
	button.TimerBar.Background = button.TimerBar:CreateTexture(nil, "BACKGROUND")
	button.TimerBar.Background:SetAllPoints(button.TimerBar)
	button.TimerBar.Fill = button.TimerBar:CreateTexture(nil, "ARTWORK")
	button.TimerBar.Fill:SetPoint("TOPLEFT")
	button.TimerBar.Fill:SetPoint("BOTTOMLEFT")
	button.TimerBar:SetScript("OnUpdate", function()
		RSButtonSkin.UpdateTimer(button)
	end)
end

function RSButtonSkin.CreateComponents(button, isPreview)
	button.Skin = CreateFrame("Frame", nil, button)
	button.Skin:SetAllPoints(button)
	button.Skin:SetFrameLevel(math.max(button:GetFrameLevel() + SKIN_LEVEL, 0))
	CreateArtFrames(button.Skin, math.max(button:GetFrameLevel() + SKIN_LEVEL + 1, 0))
	button.Panels = {}
	for i = 1, NUM_PANELS do
		button.Panels[i] = CreateFrame("Frame", nil, button)
		CreateArtFrames(button.Panels[i])
	end
	button.Skin.ShadowSlices = CreateSlices(button.Skin, "BACKGROUND", -8)

	button.TitleBackground = button:CreateTexture(nil, "BORDER")
	button.Title = button:CreateFontString(nil, "OVERLAY", "GameFontNormal", 1)
	button.Title:SetNonSpaceWrap(true)
	button.TitleArea = CreateFrame("Frame", nil, button)
	button.TitleSeparator = button:CreateFontString(nil, "OVERLAY")
	button.TitleSeparator:Hide()
	if (button.SetFontString) then
		button:SetFontString(button.Title)
	end

	button.Description_text = button:CreateFontString(nil, "OVERLAY", "GameFontWhiteTiny")

	button.WantedIcon = CreateFrame("Frame", nil, button)
	button.WantedIcon:SetFrameLevel(button:GetFrameLevel() + 8)
	button.WantedIcon:SetSize(12, 12)
	button.WantedIcon.Texture = button.WantedIcon:CreateTexture(nil, "OVERLAY")
	button.WantedIcon.Texture:SetAllPoints(button.WantedIcon)
	button.WantedIcon.Texture:SetTexture([[Interface\AddOns\RareScanner\Media\Textures\WantedHeartOn]])
	button.WantedIcon:Hide()

	button.Thumbnail = CreateFrame("Frame", nil, button)
	CreateArtFrames(button.Thumbnail)
	button.Thumbnail.OverlayBehind = button.Thumbnail:CreateTexture(nil, "BORDER")
	button.Thumbnail.Portrait = button.Thumbnail:CreateTexture(nil, "ARTWORK")
	button.Thumbnail.EntityIcon = button.Thumbnail:CreateTexture(nil, "ARTWORK")
	button.Thumbnail.EntityIcon:SetPoint("CENTER")
	button.Thumbnail.PortraitMask = button.Thumbnail:CreateMaskTexture()
	button.Thumbnail.PortraitMask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	button.Thumbnail.PortraitMask:SetAllPoints(button.Thumbnail.Portrait)
	button.ModelView = CreateFrame("PlayerModel", not isPreview and "mxpplayermodel" or nil, button.Thumbnail)
	-- The 3D model doesn't follow the scale of its parents: it has its own, and the size in pixels
	button.ModelView:SetIgnoreParentScale(true)
	button.ModelView:SetScript("OnModelLoaded", function()
		RSButtonSkin.RefreshModelSize(button)
	end)
	for _, frame in ipairs({ button.Thumbnail.Backdrop, button.Thumbnail.NineSlice, button.Thumbnail.Slices }) do
		frame:SetFrameLevel(button.ModelView:GetFrameLevel() + 1)
	end
	button.Thumbnail.Overlay = CreateFrame("Frame", nil, button.Thumbnail)
	button.Thumbnail.Overlay:SetAllPoints(button.Thumbnail)
	button.Thumbnail.Overlay:SetFrameLevel(button.ModelView:GetFrameLevel() + 2)
	button.Thumbnail.Overlay.Texture = button.Thumbnail.Overlay:CreateTexture(nil, "OVERLAY")
	button.Thumbnail.Overlay.Star = button.Thumbnail.Overlay:CreateTexture(nil, "OVERLAY", nil, 1)

	button.CloseButton = CreateActionButton(button, not isPreview and "CloseButton" or nil, isPreview and "UIPanelCloseButtonNoScripts" or "UIPanelCloseButton")
	button.FilterEntityButton = CreateActionButton(button, not isPreview and "FilterEntityButton" or nil, "UIPanelCloseButtonNoScripts")
	button.UnFilterEntityButton = CreateActionButton(button, not isPreview and "FilterEntityButton" or nil, "UIPanelCloseButtonNoScripts")

	button.LootBar = CreateFrame("Frame", not isPreview and "LootBar" or nil, button)
	CreateLootPanel(button.LootBar)
	CreateLootPager(button)

	button.NextButton = CreateNavigation(button, "RSRightNavTemplate", isPreview)
	button.PreviousButton = CreateNavigation(button, "RSLeftNavTemplate", isPreview)
	button.NextButton:Hide()
	button.PreviousButton:Hide()
	button.NavCounter = CreateTextBox(button, button:GetFrameLevel() + 11)
	CreateTimerBar(button)

	RSButtonSkin.Apply(button, RSButtonStyles.GetDefaultStyle())
end

---============================================================================
-- Art: backgrounds, bars and borders
---============================================================================

local function SetAtlasTexture(texture, atlas, art, width, height)
	local info = C_Texture.GetAtlasInfo(atlas)
	local file = info.file or info.filename
	if (art.stretch and file and not info.sliceData) then
		texture:SetTexture(file)
		texture:SetTexCoord(info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord)
		return
	end

	texture:SetHorizTile(info.tilesHorizontally or false)
	texture:SetVertTile(info.tilesVertically or false)
	texture:SetAtlas(atlas, false, nil, true)

	local ratio = RSButtonStyles.GetCropRatio(atlas, width, height)
	if (not ratio) then
		return
	end

	local left, right, top, bottom = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	if (ratio > 1) then
		local visible = (bottom - top) / ratio
		top = top + (bottom - top - visible) * art.textureY
		bottom = top + visible
	else
		local visible = (right - left) * ratio
		left = left + (right - left - visible) * art.textureX
		right = left + visible
	end
	texture:SetTexture(file)
	texture:SetTexCoord(left, right, top, bottom)
end

local function SetGameTexture(texture, asset, art, width, height)
	if (asset.atlas) then
		SetAtlasTexture(texture, asset.atlas, art, width, height)
	else
		texture:SetTexture(asset.file)
		if (asset.texCoords) then
			texture:SetTexCoord(unpack(asset.texCoords))
		else
			texture:SetTexCoord(0, 1, 0, 1)
		end
	end
end

local function SetSolidTexture(texture)
	texture:SetColorTexture(1, 1, 1, 1)
	texture:SetTexCoord(0, 1, 0, 1)
end

-- defaultAsset: for the textures that don't exist in this client (styles of other players)
local function ApplyTextureArt(texture, art, assets, defaultAsset, width, height)
	if (art.type == "none") then
		texture:Hide()
		return
	end

	texture:ClearTextureSlice()
	texture:SetHorizTile(false)
	texture:SetVertTile(false)

	local asset = art.type == "game" and RSButtonStyles.GetGameTexture(assets, art.key)
	if (asset) then
		SetGameTexture(texture, asset, art, width, height)
	elseif (art.type ~= "color") then
		SetGameTexture(texture, defaultAsset)
	else
		SetSolidTexture(texture)
	end

	if (art.gradient) then
		texture:SetGradient(art.orientation, CreateColor(unpack(art.color)), CreateColor(unpack(art.gradientColor)))
	else
		texture:SetVertexColor(unpack(art.color))
	end
	texture:Show()
end

local function HideSlices(slices)
	for _, piece in ipairs(slices) do
		piece:Hide()
	end
end

local function LerpColor(from, to, t)
	return CreateColor(from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t, from[3] + (to[3] - from[3]) * t, from[4] + (to[4] - from[4]) * t)
end

local function ApplySlices(slices, parent, asset, art, width, height)
	local outset = -(art.inset or 0)
	local size = math.min(art.size, width / 2, height / 2)
	if (asset.round) then
		size = math.max(math.min(width, height) / 2 + outset, 1)
	end

	local cx, cy = asset.cornerX or asset.corner, asset.corner
	local coordsX = { { 0, cx }, { cx, 1 - cx }, { 1 - cx, 1 } }
	local coordsY = { { 0, cy }, { cy, 1 - cy }, { 1 - cy, 1 } }
	local columns = { { "LEFT", -outset, "LEFT", size - outset }, { "LEFT", size - outset, "RIGHT", outset - size }, { "RIGHT", outset - size, "RIGHT", outset } }
	local rows = { { "TOP", outset, "TOP", outset - size }, { "TOP", outset - size, "BOTTOM", size - outset }, { "BOTTOM", size - outset, "BOTTOM", -outset } }

	local vertical = art.orientation == "VERTICAL"
	local total = math.max(vertical and height or width, 1)
	local corner = math.min(size / total, 0.5)
	local stops = { 0, corner, 1 - corner, 1 }

	for row = 1, 3 do
		for column = 1, 3 do
			local piece = slices[(row - 1) * 3 + column]
			local r, col = rows[row], columns[column]
			piece:ClearAllPoints()
			piece:SetPoint("TOPLEFT", parent, r[1]..col[1], col[2], r[2])
			piece:SetPoint("BOTTOMRIGHT", parent, r[3]..col[3], col[4], r[4])
			piece:SetTexture(asset.file)
			piece:SetTexCoord(coordsX[column][1], coordsX[column][2], coordsY[row][1], coordsY[row][2])
			if (art.gradient) then
				local segment = vertical and 4 - row or column
				piece:SetGradient(art.orientation, LerpColor(art.color, art.gradientColor, stops[segment]), LerpColor(art.color, art.gradientColor, stops[segment + 1]))
			else
				piece:SetVertexColor(unpack(art.color))
			end
			piece:Show()
		end
	end
end

local function ApplyBackground(parent, art, width, height, assets)
	local inset = art.inset
	HideSlices(parent.BackgroundSlices)
	if (art.type == "rs" and RSButtonStyles.RS_BACKGROUNDS[art.key]) then
		parent.Background:Hide()
		ApplySlices(parent.BackgroundSlices, parent, RSButtonStyles.RS_BACKGROUNDS[art.key], art, width, height)
		return
	end

	parent.Background:ClearAllPoints()
	parent.Background:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -inset)
	parent.Background:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -inset, inset)
	ApplyTextureArt(parent.Background, art, assets or RSButtonStyles.BACKGROUNDS, RSButtonStyles.BACKGROUNDS.parchment, width - inset * 2, height - inset * 2)
end

local function SetBorderColor(parent, color)
	if (parent.borderMode == "backdrop") then
		parent.Backdrop:SetBackdropBorderColor(unpack(color))
	elseif (parent.borderMode == "nineslice") then
		for _, pieceName in ipairs(NINE_SLICE_PIECES) do
			local piece = parent.NineSlice[pieceName]
			if (piece) then
				piece:SetVertexColor(unpack(color))
			end
		end
	elseif (parent.borderMode == "slices") then
		for _, piece in ipairs(parent.BorderSlices) do
			piece:SetVertexColor(unpack(color))
		end
	end
end

local function SetBorderPoints(border, parent, art, scale)
	border:ClearAllPoints()
	border:SetPoint("TOPLEFT", parent, "TOPLEFT", (art.offsetX - art.extraWidth / 2) / scale, (art.offsetY + art.extraHeight / 2) / scale)
	border:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", (art.offsetX + art.extraWidth / 2) / scale, (art.offsetY - art.extraHeight / 2) / scale)
end

local function ApplyBorder(parent, art, width, height)
	parent.Backdrop:Hide()
	parent.NineSlice:Hide()
	HideSlices(parent.BorderSlices)
	parent.borderMode = nil
	if (art.type == "none") then
		return
	end

	if (art.type == "rs") then
		local asset = RSButtonStyles.RS_BORDERS[art.key]
		if (asset) then
			SetBorderPoints(parent.Slices, parent, art, 1)
			ApplySlices(parent.BorderSlices, parent.Slices, asset, art, math.max(width + art.extraWidth, 1), math.max(height + art.extraHeight, 1))
			parent.borderMode = "slices"
		end
		return
	end

	local asset = RSButtonStyles.GetGameBorder(art.key)
	local edgeFile = asset and asset.edgeFile
	local layout = asset and asset.layout

	if (layout) then
		NineSliceUtil.ApplyLayout(parent.NineSlice, layout)
		for _, pieceName in ipairs(NINE_SLICE_PIECES) do
			if (parent.NineSlice[pieceName]) then
				parent.NineSlice[pieceName]:SetShown(layout[pieceName] ~= nil)
				parent.NineSlice[pieceName]:SetBlendMode(art.additive and "ADD" or "BLEND")
			end
		end
		if (parent.NineSlice.Center) then
			parent.NineSlice.Center:Hide()
		end
		parent.NineSlice:SetScale(art.scale)
		SetBorderPoints(parent.NineSlice, parent, art, art.scale)
		parent.NineSlice:Show()
		parent.borderMode = "nineslice"
	elseif (edgeFile) then
		SetBorderPoints(parent.Backdrop, parent, art, 1)
		parent.Backdrop:SetBackdrop({ edgeFile = edgeFile, edgeSize = art.size })
		parent.Backdrop:Show()
		parent.borderMode = "backdrop"
	end
	SetBorderColor(parent, art.color)
end

local function ApplyShadow(skin, art, width, height)
	HideSlices(skin.ShadowSlices)
	local asset = art.type == "rs" and RSButtonStyles.RS_SHADOWS[art.key]
	if (not asset) then
		return
	end

	local left, right, top, bottom = art.size * asset.sides[1], art.size * asset.sides[2], art.size * asset.sides[3], art.size * asset.sides[4]
	local x, y = art.extraWidth / 2, art.extraHeight / 2

	local steps = RSConstants.BUTTON_STYLE_SHADOW_STEPS
	local maxRadius = math.max(math.min(width / 2 + x, height / 2 + y), 0)
	local radius = math.min(art.radius, maxRadius)
	local step = math.min(math.floor(radius / (radius + art.size) * steps + 0.5), steps - 1)
	if (art.size * step / (steps - step) > maxRadius) then
		step = step - 1
	end
	radius = art.size * step / (steps - step)

	local function SetPiece(slice, index, edgeLeft, x1, edgeTop, y1, edgeRight, x2, edgeBottom, y2, u1, u2, v1, v2)
		local piece = skin.ShadowSlices[slice]
		local leftCoord, rightCoord, topCoord, bottomCoord = RSButtonStyles.GetAtlasCoords(RSButtonStyles.SHADOWS_ATLAS, index)
		piece:ClearAllPoints()
		piece:SetPoint("TOPLEFT", skin, edgeTop..edgeLeft, x1, y1)
		piece:SetPoint("BOTTOMRIGHT", skin, edgeBottom..edgeRight, x2, y2)
		piece:SetTexture(RSButtonStyles.SHADOWS_ATLAS.file)
		piece:SetTexCoord(Lerp(leftCoord, rightCoord, u1), Lerp(leftCoord, rightCoord, u2), Lerp(topCoord, bottomCoord, v1), Lerp(topCoord, bottomCoord, v2))
		piece:SetVertexColor(unpack(art.color))
		piece:Show()
	end

	local topIndex = (asset.topIndex or asset.atlasIndex) + step
	local bottomIndex = (asset.bottomIndex or asset.atlasIndex) + step
	SetPiece(1, topIndex, "LEFT", -x - left, "TOP", y + top, "LEFT", radius - x, "TOP", y - radius, 0, 1, 0, 1)
	SetPiece(3, topIndex, "RIGHT", x - radius, "TOP", y + top, "RIGHT", x + right, "TOP", y - radius, 1, 0, 0, 1)
	SetPiece(7, bottomIndex, "LEFT", -x - left, "BOTTOM", radius - y, "LEFT", radius - x, "BOTTOM", -y - bottom, 0, 1, 1, 0)
	SetPiece(9, bottomIndex, "RIGHT", x - radius, "BOTTOM", radius - y, "RIGHT", x + right, "BOTTOM", -y - bottom, 1, 0, 1, 0)

	local sideIndex = asset.atlasIndex
	SetPiece(2, sideIndex, "LEFT", radius - x, "TOP", y + top, "RIGHT", x - radius, "TOP", y, 0.99, 0.99, 0, 1)
	SetPiece(8, sideIndex, "LEFT", radius - x, "BOTTOM", -y, "RIGHT", x - radius, "BOTTOM", -y - bottom, 0.99, 0.99, 1, 0)
	SetPiece(4, sideIndex, "LEFT", -x - left, "TOP", y - radius, "LEFT", -x, "BOTTOM", radius - y, 0, 1, 0.99, 0.99)
	SetPiece(6, sideIndex, "RIGHT", x, "TOP", y - radius, "RIGHT", x + right, "BOTTOM", radius - y, 1, 0, 0.99, 0.99)
end

RSButtonSkin.CreateArt = CreateArtFrames

function RSButtonSkin.ApplyArt(frame, background, border, width, height, backgroundAssets)
	ApplyBackground(frame, background, width, height, backgroundAssets)
	ApplyBorder(frame, border, width, height)
end

local function GetFrameArt(button, name)
	local wantedArt = button.style.wanted[name]
	return button.isWantedMode == true and wantedArt.type ~= "none" and wantedArt or button.style.frame[name]
end

function RSButtonSkin.SetHighlighted(button, highlighted)
	local border = GetFrameArt(button, "border")
	SetBorderColor(button.Skin, highlighted and border.hoverColor or border.color)
end

---============================================================================
-- Elements
---============================================================================

local function SetElementPoint(region, element, button)
	region:ClearAllPoints()
	region:SetPoint(element.point, button, element.relativePoint, element.x, element.y)
end
RSButtonSkin.SetElementPoint = SetElementPoint

local function GetFontPath(fontKey)
	if (fontKey == RSButtonStyles.DEFAULT_FONT) then
		return STANDARD_TEXT_FONT
	end

	return LSM:Fetch("font", fontKey, true) or STANDARD_TEXT_FONT
end

-- Fonts that really change the text: the ones that are missing in this client are drawn like the default one
function RSButtonSkin.GetUsableFonts()
	if (not RSButtonSkin.fontTester) then
		RSButtonSkin.fontTester = CreateFrame("Frame"):CreateFontString()
	end
	local tester = RSButtonSkin.fontTester
	tester:SetFont(STANDARD_TEXT_FONT, 32, "")
	tester:SetText(FONT_SAMPLE)
	local defaultWidth = tester:GetStringWidth()

	local fonts = { [RSButtonStyles.DEFAULT_FONT] = STANDARD_TEXT_FONT }
	for key, file in pairs(LSM:HashTable("font")) do
		tester:SetFont(STANDARD_TEXT_FONT, 32, "")
		local ok, loaded = pcall(tester.SetFont, tester, file, 32, "")
		if (ok and loaded and math.abs(tester:GetStringWidth() - defaultWidth) > 0.5) then
			fonts[key] = file
		end
	end
	return fonts
end

local function SetTextFont(fontString, text, size)
	local flags = text.outline ~= "NONE" and text.outline or ""
	if (not fontString:SetFont(GetFontPath(text.font), size, flags)) then
		fontString:SetFont(STANDARD_TEXT_FONT, size, flags)
	end
end

local function ApplyFont(fontString, text)
	SetTextFont(fontString, text, text.size)
	fontString:SetTextColor(unpack(text.color))
	fontString:SetJustifyH(text.justify)
	fontString:SetWidth(text.width)
	if (text.shadow) then
		fontString:SetShadowColor(0, 0, 0, 1)
		fontString:SetShadowOffset(1, -1)
	else
		fontString:SetShadowOffset(0, 0)
	end
end

local function ApplyText(fontString, text, button)
	ApplyFont(fontString, text)
	SetElementPoint(fontString, text, button)
end

local function ApplyTextBox(box, text, anchor)
	box:SetSize(text.width, text.height)
	SetElementPoint(box, text, anchor)
	ApplyBackground(box, text.background, text.width, text.height)
	ApplyBorder(box, text.border, text.width, text.height)
	ApplyFont(box.Text, text)
end

local FIT_MIN_RATIO = 0.6
local FIT_MIN_SIZE = 8

local function FitText(fontString, text, width)
	fontString:SetWordWrap(not text.fit)
	if (text.fit) then
		fontString:SetWidth(0)
		local minSize = math.min(math.max(text.size * FIT_MIN_RATIO, FIT_MIN_SIZE), text.size)
		local size = text.size
		while (size > minSize and fontString:GetStringWidth() > width) do
			size = math.max(size - 0.5, minSize)
			SetTextFont(fontString, text, size)
		end
	end
	fontString:SetWidth(width)
end

local SEPARATOR_GAP = 4
local HEART_GAP = 19
local HEART_SPACE = 15

local function SetTitleBackgroundPoints(button, region)
	button.TitleBackground:ClearAllPoints()
	button.TitleBackground:SetPoint("TOPLEFT", region, "TOPLEFT")
	button.TitleBackground:SetPoint("TOPRIGHT", region, "TOPRIGHT")
end

function RSButtonSkin.IsInlineText(button)
	local style = button.style
	if (button.isWantedMode == true) then
		return style.subtitle.inline and not style.wantedText.custom
	end
	return style.subtitle.inline and style.title.show and style.subtitle.show
end

local function GetDescriptionPlace(button)
	local style = button.style
	if (button.isWantedMode ~= true) then
		return style.subtitle
	end

	local place = style.wantedText.custom and style.wantedText or style.subtitle
	local justify = style.subtitle.justify
	if (not style.wanted.icon or (justify ~= "LEFT" and not style.subtitle.fit)) then
		return place
	end

	local width = math.max(place.width - (justify == "CENTER" and HEART_SPACE * 2 or HEART_SPACE), 1)
	local x = place.x
	if (justify ~= "CENTER") then
		local factor = string.find(place.point, "LEFT") and 1 or (string.find(place.point, "RIGHT") and 0 or 0.5)
		x = x + HEART_SPACE * factor
	end
	return { point = place.point, relativePoint = place.relativePoint, x = x, y = place.y, width = width }
end

local function LayoutInlineText(button)
	local title, description, separator, area = button.Title, button.Description_text, button.TitleSeparator, button.TitleArea
	local style = button.style.title
	local subtitle = button.style.subtitle
	separator:Hide()
	SetTextFont(title, style, style.size)
	SetTextFont(description, subtitle, subtitle.size)
	SetElementPoint(title, style, button)
	local place = GetDescriptionPlace(button)
	SetElementPoint(description, place, button)
	if (not RSButtonSkin.IsInlineText(button)) then
		FitText(title, style, style.width)
		FitText(description, subtitle, place.width)
		SetTitleBackgroundPoints(button, title)
		return
	end

	area:SetSize(style.width, style.size)
	SetElementPoint(area, style, button)
	SetTitleBackgroundPoints(button, area)
	title:SetWidth(0)
	description:SetWidth(0)
	title:ClearAllPoints()
	description:ClearAllPoints()

	local hasHeart = button.isWantedMode == true and button.style.wanted.icon
	local titleWidth = title:GetStringWidth()
	local gap = hasHeart and HEART_GAP or separator:GetStringWidth() + SEPARATOR_GAP * 2
	local freeWidth = style.width - titleWidth - gap - description:GetStringWidth()
	if (freeWidth < 0 or string.find(description:GetText() or "", "\n", 1, true)) then
		FitText(title, style, style.width)
		FitText(description, subtitle, style.width - (hasHeart and HEART_SPACE * 2 or 0))
		title:SetPoint("BOTTOM", area, "CENTER", 0, 0)
		description:SetPoint("TOP", area, "CENTER", 0, -1)
		return
	end

	local x = style.justify == "LEFT" and 0 or (style.justify == "RIGHT" and freeWidth or freeWidth / 2)
	title:SetPoint("LEFT", area, "LEFT", x, 0)
	description:SetPoint("LEFT", area, "LEFT", x + titleWidth + gap, 0)
	separator:ClearAllPoints()
	separator:SetPoint("CENTER", area, "LEFT", x + titleWidth + gap / 2, 0)
	separator:SetShown(not hasHeart)
end

local function UpdateTextVisibility(button)
	local title = button.style.title
	local showTitle = title.show or button.isWantedMode == true
	button.Title:SetShown(showTitle)
	button.TitleBackground:SetShown(showTitle and title.bar.type ~= "none")
	button.Description_text:SetShown(button.style.subtitle.show or button.isWantedMode == true)
end

local function ApplyFrameArt(button)
	local width, height = button.style.frame.width, button.style.frame.height
	ApplyShadow(button.Skin, GetFrameArt(button, "shadow"), width, height)
	ApplyBackground(button.Skin, GetFrameArt(button, "background"), width, height)
	ApplyBorder(button.Skin, GetFrameArt(button, "border"), width, height)
end

local function UpdateWantedIcon(button)
	local isShown = button.isWantedMode == true and button.style.wanted.icon
	button.WantedIcon:SetShown(isShown)
	if (not isShown) then
		return
	end

	local text = button.Description_text
	local justify = button.style.subtitle.justify
	local point, x = "TOPLEFT", 0
	if (justify ~= "LEFT") then
		local textWidth = text:GetWrappedWidth()
		point = justify == "CENTER" and "TOP" or "TOPRIGHT"
		x = justify == "CENTER" and -textWidth / 2 or -textWidth
	end
	button.WantedIcon:ClearAllPoints()
	button.WantedIcon:SetPoint("TOPRIGHT", text, point, x - 3, 1)
end

-- It has to be called after changing the name or the description
function RSButtonSkin.UpdateTexts(button)
	LayoutInlineText(button)
	UpdateWantedIcon(button)
end

function RSButtonSkin.SetWantedMode(button, enabled)
	if ((button.isWantedMode == true) == enabled) then
		return
	end

	button.isWantedMode = enabled
	ApplyFrameArt(button)
	UpdateTextVisibility(button)
	RSButtonSkin.UpdateTexts(button)
end

local ENTITY_ICON_RATIO = 0.8

local function PlaceModel(button, model)
	local inset = math.max(model.background.inset, 0)
	local width, height = math.max(model.width - inset * 2, 1), math.max(model.height - inset * 2, 1)
	-- The game zooms the 3D model in if its frame is not a square
	if (model.whole) then
		width = math.min(width, height)
		height = width
	end
	local scale = button.Thumbnail:GetEffectiveScale() / button.ModelView:GetEffectiveScale()
	button.ModelView:ClearAllPoints()
	button.ModelView:SetPoint("CENTER", button.Thumbnail, "CENTER")
	button.ModelView:SetSize(width * scale, height * scale)
end

local function ApplyThumbnail(button, model)
	local thumbnail = button.Thumbnail
	thumbnail:SetSize(model.width, model.height)
	SetElementPoint(thumbnail, model, button)
	ApplyBackground(thumbnail, model.background, model.width, model.height)
	ApplyBorder(thumbnail, model.border, model.width, model.height)

	local inset = math.max(model.background.inset, 0)
	thumbnail.Portrait:ClearAllPoints()
	thumbnail.Portrait:SetPoint("TOPLEFT", thumbnail, "TOPLEFT", inset, -inset)
	thumbnail.Portrait:SetPoint("BOTTOMRIGHT", thumbnail, "BOTTOMRIGHT", -inset, inset)
	PlaceModel(button, model)

	thumbnail.Portrait:RemoveMaskTexture(thumbnail.PortraitMask)
	if (model.mask == "circle") then
		thumbnail.Portrait:AddMaskTexture(thumbnail.PortraitMask)
	end

	if (button.ModelView:IsShown()) then
		RSButtonSkin.AdjustModel(button.ModelView)
	end
end

-- After a change of the scale of the button or of its parents
function RSButtonSkin.RefreshModelSize(button)
	if (button.style) then
		PlaceModel(button, button.style.model)
	end
end

local function SetOverlayTexture(texture, key, mirror)
	local asset = RSButtonStyles.GetPortraitOverlay(key)
	local info = asset and asset.atlas and C_Texture.GetAtlasInfo(asset.atlas)
	if (info) then
		local left, right = info.leftTexCoord, info.rightTexCoord
		texture:SetTexture(info.file or info.filename)
		texture:SetTexCoord(mirror and right or left, mirror and left or right, info.topTexCoord, info.bottomTexCoord)
		return asset, info.width, info.height
	elseif (asset and asset.file) then
		texture:SetTexture(asset.file)
		texture:SetTexCoord(0, 1, 0, 1)
		return asset, 1, 1
	end
end

function RSButtonSkin.ApplyOverlayIcon(texture, key, size)
	local asset, width, height = SetOverlayTexture(texture, key)
	texture:SetShown(asset ~= nil)
	if (asset) then
		local scale = size / math.max(width, height)
		texture:SetSize(width * scale, height * scale)
		texture:SetVertexColor(unpack(asset.color or { 1, 1, 1, 1 }))
	end
end

local function ApplyOverlay(thumbnail, model)
	local overlay = model.overlay
	local texture = overlay.behind and thumbnail.OverlayBehind or thumbnail.Overlay.Texture
	local star = thumbnail.Overlay.Star
	thumbnail.OverlayBehind:Hide()
	thumbnail.Overlay.Texture:Hide()
	star:Hide()
	if (model.mode ~= "portrait") then
		return
	end

	local portraitSize = math.min(model.width, model.height)
	local factor = portraitSize / RSButtonStyles.PORTRAIT_REFERENCE_SIZE
	local asset, width, height = SetOverlayTexture(texture, overlay.key, overlay.mirror)
	if (asset) then
		texture:ClearAllPoints()
		if (asset.offset) then
			local scale = factor * overlay.scale
			local offsetX, offsetY = asset.offset[1] * scale, asset.offset[2] * scale
			local point = overlay.mirror and "TOPLEFT" or "TOPRIGHT"
			texture:SetSize(width * scale, height * scale)
			texture:SetPoint(point, thumbnail, point, (overlay.mirror and -offsetX or offsetX) + overlay.x, offsetY + overlay.y)
		else
			local scale = portraitSize * overlay.scale / math.max(width, height)
			local hole = asset.hole or { 0, 0 }
			local holeX = (overlay.mirror and -hole[1] or hole[1]) * width * scale
			texture:SetSize(width * scale, height * scale)
			texture:SetPoint("CENTER", thumbnail, "CENTER", overlay.x - holeX, overlay.y - hole[2] * height * scale)
		end
		texture:SetVertexColor(unpack(overlay.color))
		texture:Show()
	end

	local starAtlas = model.star and RSButtonStyles.GetStarAtlas()
	local starInfo = starAtlas and C_Texture.GetAtlasInfo(starAtlas)
	if (starInfo) then
		star:SetAtlas(starAtlas, false, nil, true)
		star:SetSize(starInfo.width * factor, starInfo.height * factor)
		star:ClearAllPoints()
		star:SetPoint("CENTER", thumbnail, "BOTTOM", 0, 0)
		star:Show()
	end
end

local function SetArrowTexture(texture, asset, isLeft, mirror, isHighlight)
	if (mirror) then
		isLeft = not isLeft
	end

	if (asset.atlas) then
		local atlas = asset.atlas
		local pointsLeft, oppositeAtlas = RSButtonStyles.GetArrowDirection(atlas)
		local flip = pointsLeft ~= isLeft
		if (flip and oppositeAtlas) then
			atlas = oppositeAtlas
			flip = false
		end
		local info = C_Texture.GetAtlasInfo(atlas)
		local left, right = info.leftTexCoord, info.rightTexCoord
		texture:SetTexture(info.file or info.filename)
		texture:SetTexCoord(flip and right or left, flip and left or right, info.topTexCoord, info.bottomTexCoord)
		return info.width, info.height
	end

	local file = isHighlight and asset.highlightFile or asset.file
	local leftFile = isHighlight and asset.leftHighlightFile or asset.leftFile
	local flip = isLeft and not leftFile
	texture:SetTexture(isLeft and leftFile or file)
	local left, right, top, bottom = 0, 1, 0, 1
	if (asset.texCoords) then
		left, right, top, bottom = unpack(asset.texCoords)
	end
	texture:SetTexCoord(flip and right or left, flip and left or right, top, bottom)
	return 1, 1
end

function RSButtonSkin.ApplyArrowIcon(texture, key, size)
	local asset = RSButtonStyles.GetArrow(key)
	texture:SetShown(asset ~= nil)
	if (asset) then
		local width, height = SetArrowTexture(texture, asset, false, false)
		local scale = size / math.max(width, height)
		texture:SetSize(width * scale, height * scale)
		texture:SetVertexColor(unpack(asset.color or { 1, 1, 1, 1 }))
	end
end

local function ApplyArrows(nextButton, previousButton, anchor, arrows)
	local asset = RSButtonStyles.GetArrow(arrows.key) or RSButtonStyles.ARROWS.classic
	local mirror = arrows.mirror and asset.atlas ~= nil
	local iconSize = math.min(arrows.width, arrows.height) * arrows.iconScale
	for _, nav in ipairs({ nextButton, previousButton }) do
		local isLeft = nav == previousButton
		nav:SetSize(arrows.width, arrows.height)
		nav:ClearAllPoints()
		if (arrows.grouped) then
			local offset = (arrows.width + arrows.gap) / 2
			nav:SetPoint("CENTER", anchor, "CENTER", arrows.x + (isLeft and -offset or offset), arrows.y)
		elseif (isLeft) then
			nav:SetPoint("LEFT", anchor, "LEFT", -arrows.x, arrows.y)
		else
			nav:SetPoint("RIGHT", anchor, "RIGHT", arrows.x, arrows.y)
		end
		ApplyBackground(nav, arrows.background, arrows.width, arrows.height)
		ApplyBorder(nav, arrows.border, arrows.width, arrows.height)

		local width, height = SetArrowTexture(nav.Texture, asset, isLeft, mirror)
		local scale = iconSize / math.max(width, height)
		nav.Texture:SetSize(width * scale, height * scale)
		nav.Texture:SetVertexColor(unpack(arrows.color))

		SetArrowTexture(nav.HighlightTexture, asset, isLeft, mirror, true)
		nav.HighlightTexture:SetBlendMode(asset.highlightFile and "BLEND" or "ADD")
		nav.HighlightTexture:SetVertexColor(unpack(asset.highlightFile and { 1, 1, 1, 1 } or arrows.color))
	end
end

-- source: atlas, or file and texCoords. SetAtlas keeps the previous coordinates unless they are reset
local function SetIconTexture(texture, source, size, offsetX, color, blendMode)
	local width, height = 1, 1
	if (source.atlas) then
		local info = C_Texture.GetAtlasInfo(source.atlas)
		texture:SetAtlas(source.atlas, false, nil, true)
		width, height = info.width, info.height
	else
		texture:SetTexture(source.file)
		texture:SetTexCoord(unpack(source.texCoords))
	end

	local scale = size / math.max(width, height)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", texture:GetParent(), "CENTER", offsetX, 0)
	texture:SetSize(width * scale, height * scale)
	texture:SetBlendMode(blendMode)
	texture:SetVertexColor(unpack(color))
end

function RSButtonSkin.ApplyButtonIcon(texture, key, size)
	local source = RSButtonStyles.GetButtonIcon(key)
	texture:SetShown(source ~= nil)
	if (source) then
		SetIconTexture(texture, source, size, 0, { 1, 1, 1, 1 }, "BLEND")
	end
end

local function ApplyButtonLabel(actionButton, text, defaultLabel)
	if (not text or not text.show) then
		actionButton:SetText("")
		return 0
	end

	local label = actionButton.Label
	local flags = text.outline ~= "NONE" and text.outline or ""
	if (not label:SetFont(GetFontPath(text.font), text.size, flags)) then
		label:SetFont(STANDARD_TEXT_FONT, text.size, flags)
	end
	label:SetTextColor(unpack(text.color))
	label:SetShadowColor(0, 0, 0, 1)
	label:SetShadowOffset(text.shadow and 1 or 0, text.shadow and -1 or 0)
	actionButton:SetPushedTextOffset(1, -1)
	actionButton:SetText(text.label ~= "" and text.label or defaultLabel)
	return label:GetStringWidth()
end

local ICON_TEXT_GAP = 3

local function ApplyActionButton(actionButton, key, spec, width, height, defaultLabel)
	actionButton:SetSize(width, height)
	ApplyBackground(actionButton, spec.background, width, height)
	ApplyBorder(actionButton, spec.border, width, height)

	local default = RSButtonStyles.DEFAULT_BUTTONS[key]
	local icon = spec.iconType == "game" and RSButtonStyles.GetButtonIcon(spec.iconKey)
	local isDefault = spec.iconType == "default" or (spec.iconType == "game" and not icon)
	local hasIcon = isDefault or icon
	local iconSize = hasIcon and math.min(width, height) * spec.iconScale or 0
	local textWidth = ApplyButtonLabel(actionButton, spec.text, defaultLabel)
	local gap = hasIcon and textWidth > 0 and ICON_TEXT_GAP or 0
	actionButton.Label:ClearAllPoints()
	actionButton.Label:SetPoint("CENTER", actionButton, "CENTER", (iconSize + gap) / 2, 0)

	actionButton:SetHighlightTexture(WHITE, "ADD")
	local highlight = actionButton:GetHighlightTexture()
	if (not hasIcon) then
		actionButton:ClearNormalTexture()
		actionButton:ClearPushedTexture()
		local hasBox = spec.background.type ~= "none" and not RSButtonStyles.IsRoundArt(spec.background)
		highlight:SetTexCoord(0, 1, 0, 1)
		highlight:ClearAllPoints()
		highlight:SetPoint("TOPLEFT", actionButton, "TOPLEFT", 2, -2)
		highlight:SetPoint("BOTTOMRIGHT", actionButton, "BOTTOMRIGHT", -2, 2)
		highlight:SetVertexColor(1, 1, 1, hasBox and 0.15 or 0)
		return
	end

	local offsetX = -(textWidth + gap) / 2
	local color = isDefault and { 1, 1, 1, 1 } or spec.iconColor
	local pushedColor = isDefault and color or { color[1] * 0.65, color[2] * 0.65, color[3] * 0.65, color[4] }
	local highlightColor = isDefault and color or { color[1], color[2], color[3], color[4] * 0.5 }
	actionButton:SetNormalTexture(WHITE)
	actionButton:SetPushedTexture(WHITE)
	SetIconTexture(actionButton:GetNormalTexture(), isDefault and default.normal or icon, iconSize, offsetX, color, "BLEND")
	SetIconTexture(actionButton:GetPushedTexture(), isDefault and default.pushed or icon, iconSize, offsetX, pushedColor, "BLEND")
	SetIconTexture(highlight, isDefault and RSButtonStyles.DEFAULT_BUTTON_HIGHLIGHT or icon, iconSize, offsetX, highlightColor, "ADD")
end

local function ApplyActionButtons(button, style)
	local close, stop = style.close, style.stop
	SetElementPoint(button.CloseButton, close, button)
	ApplyActionButton(button.CloseButton, "close", close, close.width, close.height)
	SetElementPoint(button.FilterEntityButton, stop, button)
	ApplyActionButton(button.FilterEntityButton, "stop", stop, stop.width, stop.height, AL["STOP_BUTTON_TEXT"])
	SetElementPoint(button.UnFilterEntityButton, stop, button)
	ApplyActionButton(button.UnFilterEntityButton, "resume", style.resume, stop.width, stop.height, AL["RESUME_BUTTON_TEXT"])
end

---============================================================================
-- Panels, counter of alerts and timer
---============================================================================

local function ApplyPanels(button)
	for i, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local panel, spec = button.Panels[i], button.style[key]
		local level = math.max(button:GetFrameLevel() + SKIN_LEVEL + (spec.behind and i - NUM_PANELS - 1 or i + 1), 0)
		for _, frame in ipairs({ panel, panel.Backdrop, panel.NineSlice, panel.Slices }) do
			frame:SetFrameLevel(level)
		end
		panel:SetSize(spec.width, spec.height)
		SetElementPoint(panel, spec, button)
		ApplyBackground(panel, spec.background, spec.width, spec.height)
		ApplyBorder(panel, spec.border, spec.width, spec.height)
	end
end

local function HasAlerts(button)
	return button.style.arrows.show and (button.numAlerts or 0) > 1
end

local PANEL_CONDITIONS = {
	always = function() return true end,
	model = function(button) return button.Thumbnail:IsShown() end,
	loot = function(button) return button.style.loot.show and (button.numLootItems or 0) > 0 end,
	stop = function(button) return button.FilterEntityButton:IsShown() or button.UnFilterEntityButton:IsShown() end,
	alerts = HasAlerts,
}

-- It has to be called after showing or hiding the elements that can have panels
function RSButtonSkin.UpdatePanels(button)
	for i, key in ipairs(RSButtonStyles.PANEL_KEYS) do
		local spec = button.style[key]
		button.Panels[i]:SetShown(spec.show and PANEL_CONDITIONS[spec.visibility](button))
	end
end

function RSButtonSkin.SetAlertCounter(button, index, numAlerts)
	button.alertIndex = index
	button.numAlerts = numAlerts
	button.NavCounter:SetShown(button.style.navCounter.show and HasAlerts(button))
	button.NavCounter.Text:SetText(RSButtonSkin.GetPageText("short", index, numAlerts))
	RSButtonSkin.UpdatePanels(button)
end

local function SetTimerRatio(button, ratio)
	button.TimerBar.Fill:SetWidth(math.max(button.style.timer.width * ratio, 0.01))
end

function RSButtonSkin.UpdateTimer(button)
	if (button.timerEnd) then
		SetTimerRatio(button, math.max(button.timerEnd - GetTime(), 0) / button.timerDuration)
	end
end

function RSButtonSkin.SetTimer(button, duration)
	button.timerDuration = duration
	button.timerEnd = duration and GetTime() + duration
	button.TimerBar:SetShown(button.style.timer.show and duration ~= nil)
	RSButtonSkin.UpdateTimer(button)
end

function RSButtonSkin.SetTimerPreview(button, ratio)
	button.TimerBar:SetShown(button.style.timer.show)
	SetTimerRatio(button, ratio)
end

local function ApplyTimer(button, timer)
	button.TimerBar:SetSize(timer.width, timer.height)
	SetElementPoint(button.TimerBar, timer, button)
	button.TimerBar.Background:SetColorTexture(unpack(timer.backgroundColor))
	button.TimerBar.Fill:SetColorTexture(unpack(timer.color))
	button.TimerBar:SetShown(timer.show and button.timerEnd ~= nil)
	RSButtonSkin.UpdateTimer(button)
end

---============================================================================
-- Tooltips
---============================================================================

function RSButtonSkin.SetTooltipOwner(tooltip, button)
	local scale = UIParent:GetEffectiveScale() * RSConfigDB.GetButtonTooltipsScale()
	tooltip:SetIgnoreParentScale(true)
	tooltip:SetScale(scale)
	for _, shoppingTooltip in ipairs(tooltip.shoppingTooltips or {}) do
		shoppingTooltip:SetIgnoreParentScale(true)
		shoppingTooltip:SetScale(scale)
	end
	tooltip:SetOwner(button, RSConfigDB:GetLootTooltipPosition())
end

function RSButtonSkin.ShowTooltip(tooltip, button, title, description)
	RSButtonSkin.SetTooltipOwner(tooltip, button)
	tooltip:SetMinimumWidth(description and 150 or 0)
	tooltip:SetText(title)
	if (description) then
		tooltip:AddLine(description, 1, 1, 1, true)
	end
	tooltip:Show()
end

---============================================================================
-- Loot bar
---============================================================================

-- The items over the button let the clicks pass, except the ones with modifiers (filters, dressing room).
-- Out of the button the click would go to the world
function RSButtonSkin.UpdateClickThrough(itemFrame, button)
	if (InCombatLockdown()) then
		return
	end

	local left, bottom, width, height = itemFrame:GetRect()
	local buttonLeft, buttonBottom, buttonWidth, buttonHeight = button:GetRect()
	local isOver = false
	if (left and buttonLeft) then
		local x, y = left + width / 2, bottom + height / 2
		isOver = x > buttonLeft and x < buttonLeft + buttonWidth and y > buttonBottom and y < buttonBottom + buttonHeight
	end
	itemFrame:SetPropagateMouseMotion(isOver)
	itemFrame:SetPropagateMouseClicks(isOver and not IsModifierKeyDown())
end

function RSButtonSkin.GetLootPageSize(style)
	return style.loot.layout == "pages" and style.loot.perRow or style.loot.max
end

local function LayoutLootCell(cellFrame, index, bar, style)
	local perRow = style.loot.perRow
	local cell = style.loot.iconSize + style.loot.spacing
	local row = math.floor((index - 1) / perRow)
	local column = (index - 1) % perRow
	cellFrame:SetSize(cell, cell)
	cellFrame:ClearAllPoints()
	cellFrame:SetPoint("TOPLEFT", bar, "TOPLEFT", column * cell, -row * cell)
	bar:SetSize(math.min(index, perRow) * cell, (row + 1) * cell)
end

local GLOW_SCALE = 1.6

local function ApplyIconStyle(itemFrame, loot)
	local icon = itemFrame.Icon
	if (not itemFrame.RarityBorder) then
		itemFrame.RarityGlow = itemFrame:CreateTexture(nil, "BACKGROUND")
		itemFrame.RarityGlow:SetPoint("CENTER", icon)
		itemFrame.RarityGlow:SetBlendMode("ADD")
		itemFrame.RarityBorder = itemFrame:CreateTexture(nil, "ARTWORK", nil, 2)
		itemFrame.RarityBorder:SetAllPoints(icon)
		itemFrame.IconMask = itemFrame:CreateMaskTexture()
		itemFrame.IconMask:SetAllPoints(icon)
	end

	local asset = RSButtonStyles.ICON_SHAPE_ASSETS[loot.iconShape]
	icon:RemoveMaskTexture(itemFrame.IconMask)
	if (asset.mask) then
		itemFrame.IconMask:SetTexture(asset.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		icon:AddMaskTexture(itemFrame.IconMask)
	end

	local quality = loot.rarityBorder and itemFrame.quality and ITEM_QUALITY_COLORS[itemFrame.quality] or nil
	itemFrame.RarityBorder:SetShown(quality ~= nil)
	itemFrame.RarityGlow:SetShown(quality ~= nil and loot.glow > 0)
	if (quality) then
		local atlas = RSButtonStyles.ICON_SHAPES_ATLAS
		itemFrame.RarityBorder:SetTexture(atlas.file)
		itemFrame.RarityBorder:SetTexCoord(RSButtonStyles.GetAtlasCoords(atlas, asset.atlasIndex + math.floor(loot.borderThickness + 0.5) - 1))
		itemFrame.RarityBorder:SetVertexColor(quality.r, quality.g, quality.b, 1)
		itemFrame.RarityGlow:SetTexture(atlas.file)
		itemFrame.RarityGlow:SetTexCoord(RSButtonStyles.GetAtlasCoords(atlas, asset.atlasIndex + 4))
		itemFrame.RarityGlow:SetVertexColor(quality.r, quality.g, quality.b, loot.glow)
		itemFrame.RarityGlow:SetSize(loot.iconSize * GLOW_SCALE, loot.iconSize * GLOW_SCALE)
	end

	local crop = (quality or asset.mask) and 0.07 or 0
	icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
end

function RSButtonSkin.LayoutLootItem(itemFrame, index)
	local bar = itemFrame:GetParent()
	local style = bar:GetParent().style
	local iconSize = style.loot.iconSize

	itemFrame.Icon:SetSize(iconSize, iconSize)
	if (itemFrame.Upgrade) then
		itemFrame.Upgrade:SetSize(iconSize / 2, iconSize / 2)
	end
	ApplyIconStyle(itemFrame, style.loot)
	LayoutLootCell(itemFrame, index, bar, style)
end

function RSButtonSkin.GetLootPage(style, total, page)
	local pageSize = RSButtonSkin.GetLootPageSize(style)
	if (style.loot.layout ~= "pages" or total <= pageSize) then
		return 1, math.min(total, pageSize), 1, 1
	end

	local numPages = math.ceil(total / pageSize)
	page = math.min(math.max(page or 1, 1), numPages)
	return (page - 1) * pageSize + 1, math.min(page * pageSize, total), page, numPages
end

function RSButtonSkin.GetPageText(pageFormat, page, numPages)
	return string.format(AL["LOOT_PAGE_"..string.upper(pageFormat)], page, numPages)
end

function RSButtonSkin.GetCounterText(counterFormat, numVisible, total, numHidden)
	if (counterFormat ~= "of") then
		return numHidden > 0 and string.format(AL["LOOT_COUNTER_"..string.upper(counterFormat)], numHidden) or ""
	end
	return string.format(AL["LOOT_COUNTER_OF"], numVisible, total)
end

local function UpdateLootPanel(bar, loot, total)
	bar.Panel:SetShown(total > 0)
	if (total > 0) then
		local width, height = bar:GetSize()
		width, height = width + loot.padding * 2, height + loot.padding * 2
		bar.Panel:SetSize(width, height)
		ApplyBackground(bar.Panel, loot.background, width, height)
		ApplyBorder(bar.Panel, loot.border, width, height)
	end
end

function RSButtonSkin.UpdateLootPager(button, total, page)
	local bar = button.LootBar
	local style = button.style
	local first, last, currentPage, numPages = RSButtonSkin.GetLootPage(style, total, page)
	local hasPages = numPages > 1
	bar.page = currentPage

	if (hasPages) then
		local cell = style.loot.iconSize + style.loot.spacing
		bar:SetSize(style.loot.perRow * cell, cell)
	end
	UpdateLootPanel(bar, style.loot, total)

	for arrow, enabled in pairs({ [button.LootPreviousButton] = currentPage > 1, [button.LootNextButton] = currentPage < numPages }) do
		arrow:SetShown(hasPages)
		arrow:SetEnabled(enabled)
		arrow:SetAlpha(enabled and 1 or 0.35)
	end

	button.LootPageText:SetShown(hasPages and style.lootPage.show)
	button.LootPageText:SetText(RSButtonSkin.GetPageText(style.lootPage.pageFormat, currentPage, numPages))

	local numVisible = last - first + 1
	local counterText = RSButtonSkin.GetCounterText(style.lootCounter.counterFormat, numVisible, total, total - last)
	button.LootCounter:SetShown(style.lootCounter.show and total > numVisible and counterText ~= "")
	button.LootCounter.Text:SetText(counterText)

	button.numLootItems = total
	RSButtonSkin.UpdatePanels(button)
end

---============================================================================
-- Model
---============================================================================

function RSButtonSkin.AdjustModel(modelView)
	local adjust = modelView.displayID and private.MODEL_ADJUST[modelView.displayID]
	if (adjust) then
		modelView:SetPosition(adjust[1], adjust[2], adjust[3])
	else
		modelView:SetPosition(0, 0, 0)
	end
end

-- The image of the game of the treasures and the events, as big as it fits in the thumbnail
local function ShowEntityImage(button)
	local model = button.style.model
	local atlas = model.entityShow and model.entityAtlas ~= "" and C_Texture.GetAtlasInfo(model.entityAtlas)
	button.Thumbnail:SetShown(atlas and true or false)
	if (not atlas) then
		return
	end

	local inset = math.max(model.background.inset, 0)
	local scale = math.min((model.width - inset * 2) / atlas.width, (model.height - inset * 2) / atlas.height) * ENTITY_ICON_RATIO
	local image = button.Thumbnail.EntityIcon
	image:SetAtlas(model.entityAtlas)
	image:SetSize(math.max(atlas.width * scale, 1), math.max(atlas.height * scale, 1))
	image:Show()
end

function RSButtonSkin.SetModel(button, displayID)
	local thumbnail = button.Thumbnail
	local modelView = button.ModelView
	button.displayedModelID = displayID
	thumbnail.EntityIcon:Hide()
	if (not displayID) then
		modelView:ClearModel()
		modelView:Hide()
		thumbnail.Portrait:Hide()
		ShowEntityImage(button)
		RSButtonSkin.UpdatePanels(button)
		return
	end

	thumbnail:Show()
	if (button.style.model.mode == "portrait") then
		modelView:ClearModel()
		modelView:Hide()
		local isLoaded = pcall(SetPortraitTextureFromCreatureDisplayID, thumbnail.Portrait, displayID)
		thumbnail.Portrait:SetShown(isLoaded)
	else
		thumbnail.Portrait:Hide()
		modelView.displayID = displayID
		modelView:ClearModel()
		modelView:SetDisplayInfo(displayID)
		RSButtonSkin.AdjustModel(modelView)
		modelView:Show()
	end
	RSButtonSkin.UpdatePanels(button)
end

---============================================================================
-- Apply a style
---============================================================================

local pendingButtons = {}
local combatFrame

local function ApplyWhenOutOfCombat(button, style)
	pendingButtons[button] = style
	if (not combatFrame) then
		combatFrame = CreateFrame("Frame")
		combatFrame:SetScript("OnEvent", function(self)
			self:UnregisterEvent("PLAYER_REGEN_ENABLED")
			for pendingButton, pendingStyle in pairs(pendingButtons) do
				pendingButtons[pendingButton] = nil
				RSButtonSkin.Apply(pendingButton, pendingStyle)
			end
		end)
	end
	combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

-- The game loads the file of a font the first time it's used, and a text that was already there isn't drawn again
-- when it's ready (the title of the theme Parchment). So the fonts of the themes are loaded before, and the texts
-- are written again a moment later
local FONT_RETRY_DELAYS = { 0, 0.3 }
local preloadedFonts = {}

function RSButtonSkin.PreloadFonts()
	if (RSButtonSkin.fontLoader) then
		return
	end

	local loader = CreateFrame("Frame", nil, UIParent)
	RSButtonSkin.fontLoader = loader
	loader:SetAlpha(0)
	for _, preset in pairs(RSButtonStyles.PRESETS) do
		for _, font in ipairs(RSButtonStyles.GetUsedFonts(RSButtonStyles.Sanitize(preset))) do
			if (not preloadedFonts[font]) then
				preloadedFonts[font] = loader:CreateFontString(nil, "ARTWORK")
				if (not preloadedFonts[font]:SetFont(GetFontPath(font), 12, "")) then
					preloadedFonts[font]:SetFont(STANDARD_TEXT_FONT, 12, "")
				end
				preloadedFonts[font]:SetText(FONT_SAMPLE)
			end
		end
	end
end

local function RewriteText(fontString)
	local text = fontString:GetText()
	if (text) then
		fontString:SetText("")
		fontString:SetText(text)
	end
end

local function RefreshTextsLater(button)
	for _, delay in ipairs(FONT_RETRY_DELAYS) do
		C_Timer.After(delay, function()
			if (not (button:IsProtected() and InCombatLockdown())) then
				RewriteText(button.Title)
				RewriteText(button.Description_text)
				RSButtonSkin.UpdateTexts(button)
			end
		end)
	end
end

function RSButtonSkin.Apply(button, style)
	button.style = style
	if (button:IsProtected() and InCombatLockdown()) then
		ApplyWhenOutOfCombat(button, style)
		return
	end

	local width, height = style.frame.width, style.frame.height
	button:SetSize(width, height)
	ApplyFrameArt(button)

	ApplyText(button.Title, style.title, button)
	button.TitleBackground:SetHeight(style.title.bar.height)
	ApplyTextureArt(button.TitleBackground, style.title.bar, RSButtonStyles.BARS, RSButtonStyles.BARS.header, style.title.width, style.title.bar.height)
	ApplyText(button.Description_text, style.subtitle, button)
	ApplyFont(button.TitleSeparator, style.subtitle)
	button.TitleSeparator:SetWidth(0)
	button.TitleSeparator:SetText("\226\128\162")
	UpdateTextVisibility(button)
	RSButtonSkin.UpdateTexts(button)

	ApplyThumbnail(button, style.model)
	ApplyOverlay(button.Thumbnail, style.model)
	if (button.displayedModelID and button.appliedModelMode ~= style.model.mode) then
		RSButtonSkin.SetModel(button, button.displayedModelID)
	elseif (not button.displayedModelID) then
		RSButtonSkin.SetModel(button, nil)
	end
	button.appliedModelMode = style.model.mode

	ApplyActionButtons(button, style)
	ApplyArrows(button.NextButton, button.PreviousButton, button, style.arrows)
	if (not style.arrows.show) then
		button.NextButton:Hide()
		button.PreviousButton:Hide()
	end

	SetElementPoint(button.LootBar, style.loot, button)
	ApplyArrows(button.LootNextButton, button.LootPreviousButton, button.LootBar, style.lootArrows)
	ApplyText(button.LootPageText, style.lootPage, button.LootBar)
	ApplyTextBox(button.LootCounter, style.lootCounter, button.LootBar)
	ApplyTextBox(button.NavCounter, style.navCounter, button)
	ApplyTimer(button, style.timer)
	ApplyPanels(button)
	RSButtonSkin.SetAlertCounter(button, button.alertIndex or 1, button.numAlerts or 1)
	if (button.OnStyleApplied) then
		button:OnStyleApplied()
	end
	RefreshTextsLater(button)
end
