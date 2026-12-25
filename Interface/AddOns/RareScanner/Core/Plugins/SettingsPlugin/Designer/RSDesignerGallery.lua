-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

local RSDesignerGallery = private.NewLib("RareScannerDesignerGallery")

-- RareScanner internal libraries
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")

local GRID = { columns = 4, rows = 5, width = 138, height = 36 }
local SQUARE_GRID = { columns = 7, rows = 3, width = 75, height = 72 }
local MAX_CELLS = math.max(GRID.columns * GRID.rows, SQUARE_GRID.columns * SQUARE_GRID.rows)
local CELL_SPACING = 7
local LABEL_HEIGHT = 12
local HEADER_HEIGHT = 34

local BACKGROUND_WORDS = { "background", "bg", "parchment", "backplate", "banner", "card", "header", "panel", "texture", "plate" }
local EXCLUDED_WORDS = { "mask", "glow", "highlight", "shadow" }
local PORTRAIT_FRAME_WORDS = { "portrait", "icon", "item", "follower", "slot", "spell", "avatar" }
local PORTRAIT_EXCLUDED_WORDS = { "mask", "glow", "highlight", "shadow", "background", "bg", "disable", "hover", "pressed", "down", "fx", "shine", "swipe",
	"empty", "spinner", "animation", "corner", "edge", "nineslice", "9slice", "header", "divider", "devider", "topframe", "darken", "gamepad", "focus", "rays", "search",
	"raidframe", "unitframe", "scrollframe", "classicon", "minimap", "mouseover", "flash", "backplate", "questtracker", "glw", "minimize" }

local ARROW_EXCLUDED_WORDS = { "narrow", "sparrow", "marrow", "disable", "down", "hover", "press", "highlight", "glow", "mouseover", "shadow", "mask", "focus", "over",
	"torghast", "hotkey", "profession" }
local HORIZONTAL_ARROWS = { ["arrow-long"] = true, ["arrow-short"] = true, ["shop-header-arrow"] = true, ["covenantsanctum-renown-arrow"] = true,
	["covenantsanctum-renown-doublearrow"] = true, ["services-yellowarrow"] = true }
local ARROW_ICON_SIZE = 48
local BUTTON_ICONS = tInvert({
	"128-redbutton-exit", "128-redbutton-delete", "128-redbutton-refresh", "128-redbutton-visibilityoff", "128-redbutton-visibilityon",
	"adventureguide-redx", "auctionhouse-ui-filter-redx", "common-icon-redx", "communities-icon-redx", "uitools-icon-close", "transmog-icon-remove",
	"gm-raidmarker-remove", "gm-raidmarker-reset", "ui-character-info-icon-delete", "ui-lfg-declinemark", "ui-lfg-roleicon-decline",
	"raid-icon-summondeclined", "gamepad-radial-icon-cancel", "gamepad-close-button-up", "radial_wheel_icon_close", "simplecheckout-close-normal-2x",
	"decor-controls-exit-default", "charactercreate-customize-stopbutton", "charactercreate-customize-playbutton", 
	"creditsscreen-assets-buttons-pause", "creditsscreen-assets-buttons-play", "streamcinematic-playbutton",
	"questsharing-stop-dialogicon", "questsharing-questlog-buttonstop", "questsharing-replayicon", "common-icon-undo", "common-icon-checkmark",
	"common-icon-checkmark-yellow", "uitools-icon-checkmark", "uitools-icon-refresh", "ui-refreshbutton", "ui-questtrackerbutton-filter",
	"friends-icon-eye", "gm-icon-visible", "groupfinder-eye-single", "socialqueuing-icon-eye", "voicechat-icon-speaker-mute", "voicechat-icon-mic-mute",
	"voicechat-icon-stt-mute", "gamepad-ps-mute-normal", "bags-padlock-authenticator", "communities-icon-lock", "greatvault-lock",
	"weeklyrewards-icon-unlocked", "ui-panel-hidebutton-up", "characterundelete-restorebutton", "event-scheduler-green-checkmark",
})
local BUTTON_ICON_SIZE = 44

---============================================================================
-- Textures of the game available in this client
---============================================================================

local function ContainsAny(text, words)
	for _, word in ipairs(words) do
		if (string.find(text, word, 1, true)) then
			return true
		end
	end
	return false
end

local function IsBackground(name)
	local lowerName = string.lower(name)
	if (not ContainsAny(lowerName, BACKGROUND_WORDS) or ContainsAny(lowerName, EXCLUDED_WORDS)) then
		return false
	end

	local info = C_Texture.GetAtlasInfo(name)
	if (not info) then
		return false
	elseif (info.tilesHorizontally and info.tilesVertically) then
		return true
	end
	local ratio = info.width / math.max(info.height, 1)
	return info.width >= 100 and info.height >= 24 and ratio >= 1.4 and ratio <= 12
end

local function IsBorder(name)
	local lowerName = string.lower(name)
	return (string.find(lowerName, "cornertopleft$") or string.find(lowerName, "nineslice%-corner$")) and RSButtonStyles.GetGameBorder(name) ~= nil
end

local function IsPortraitFrame(name)
	local lowerName = string.lower(name)
	local isRing = string.find(name, "Ring") or string.find(lowerName, "[-_ ]ring") or string.find(lowerName, "portraitring")
	local isFrame = ContainsAny(lowerName, { "frame", "border" }) and ContainsAny(lowerName, PORTRAIT_FRAME_WORDS)
	if (not (isRing or isFrame) or ContainsAny(lowerName, PORTRAIT_EXCLUDED_WORDS)) then
		return false
	end

	local info = C_Texture.GetAtlasInfo(name)
	if (not info or info.tilesHorizontally or info.tilesVertically) then
		return false
	end
	local ratio = info.width / math.max(info.height, 1)
	return info.width >= 40 and info.height >= 40 and ratio >= 0.75 and ratio <= 1.35
end

local function IsArrow(name)
	local lowerName = string.lower(name)
	if (not ContainsAny(lowerName, { "arrow", "chevron", "btnforward" }) or ContainsAny(lowerName, ARROW_EXCLUDED_WORDS)) then
		return false
	elseif (not ContainsAny(lowerName, { "left", "right", "forward", "backarrow", "next" }) and not HORIZONTAL_ARROWS[lowerName]) then
		return false
	end

	local pointsLeft, oppositeAtlas = RSButtonStyles.GetArrowDirection(name)
	return not (pointsLeft and oppositeAtlas)
end

local function IsAnyTexture(name)
	local info = C_Texture.GetAtlasInfo(name)
	return info and info.width >= 24 and info.height >= 16
end

local function IsButtonIcon(name)
	return BUTTON_ICONS[string.lower(name)] ~= nil and C_Texture.GetAtlasInfo(name) ~= nil
end

local function IsNotVerticalArrow(name)
	local lowerName = string.lower(name)
	return IsAnyTexture(name) and not (ContainsAny(lowerName, { "arrow", "chevron" }) and ContainsAny(lowerName, { "up", "down", "top", "bottom" }))
end

local atlasLists = {}

local function GetAtlasList(listName, filter)
	if (not atlasLists[listName]) then
		local list = {}
		for _, name in ipairs(C_Texture.GetAtlasElements and C_Texture.GetAtlasElements() or {}) do
			if (filter(name)) then
				tinsert(list, name)
			end
		end
		table.sort(list, function(a, b) return string.lower(a) < string.lower(b) end)
		atlasLists[listName] = list
	end
	return atlasLists[listName]
end

function RSDesignerGallery.ReleaseLists()
	wipe(atlasLists)
end

local function GetKeys(request, showAll, search)
	local atlases
	if (request.isBorder) then
		atlases = GetAtlasList("borders", IsBorder)
	elseif (showAll and request.isArrow) then
		atlases = GetAtlasList("allArrows", IsNotVerticalArrow)
	elseif (showAll) then
		atlases = GetAtlasList("all", IsAnyTexture)
	elseif (request.isPortrait) then
		atlases = GetAtlasList("portraits", IsPortraitFrame)
	elseif (request.isArrow) then
		atlases = GetAtlasList("arrows", IsArrow)
	elseif (request.isButtonIcon) then
		atlases = GetAtlasList("buttonIcons", IsButtonIcon)
	else
		atlases = GetAtlasList("backgrounds", IsBackground)
	end

	local keys = {}
	local function AddKey(key, label)
		if (search == "" or string.find(string.lower(label), search, 1, true)) then
			tinsert(keys, key)
		end
	end

	local namedKeys = request.order or {}
	if (not request.order) then
		for key, _ in pairs(request.labels) do
			tinsert(namedKeys, key)
		end
		table.sort(namedKeys)
	end

	local namedAtlases = {}
	for _, key in ipairs(namedKeys) do
		AddKey(key, request.labels[key])
		local atlas = request.assets and request.assets[key] and request.assets[key].atlas
		if (atlas) then
			namedAtlases[string.lower(atlas)] = true
		end
	end
	for _, atlas in ipairs(atlases) do
		if (not namedAtlases[string.lower(atlas)]) then
			AddKey(atlas, atlas)
		end
	end
	return keys
end

---============================================================================
-- Window at the bottom of the canvas
---============================================================================

local RSGalleryMethods = {}

function RSGalleryMethods:LayoutCells(grid)
	self.grid = grid
	self.pageSize = grid.columns * grid.rows
	for i, cell in ipairs(self.cells) do
		local column = (i - 1) % grid.columns
		local row = math.floor((i - 1) / grid.columns)
		cell:SetSize(grid.width, grid.height + LABEL_HEIGHT)
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", self, "TOPLEFT", 10 + column * (grid.width + CELL_SPACING), -HEADER_HEIGHT - 4 - row * (grid.height + LABEL_HEIGHT + CELL_SPACING))
		cell.Art:SetSize(grid.width, grid.height)
		if (i > self.pageSize) then
			cell:Hide()
		end
	end
end

-- request: isBorder, isPortrait, isArrow or isButtonIcon, assets, labels, order, get and set
function RSGalleryMethods:Open(request)
	self.request = request
	self:LayoutCells((request.isPortrait or request.isArrow or request.isButtonIcon) and SQUARE_GRID or GRID)
	self.ShowAll:SetShown(not request.isBorder)
	self.Search:SetText("")
	self:Show()
	self.designer:UpdateCanvasSize()
	self:RefreshKeys()

	for i, key in ipairs(self.keys) do
		if (key == request.get()) then
			self.page = math.ceil(i / self.pageSize)
		end
	end
	self:RefreshPage()
end

function RSGalleryMethods:RefreshKeys()
	if (self.request) then
		self.keys = GetKeys(self.request, self.ShowAll:GetChecked(), string.lower(self.Search:GetText() or ""))
		self.page = 1
	end
end

function RSGalleryMethods:GetNumPages()
	return math.max(math.ceil(#self.keys / self.pageSize), 1)
end

function RSGalleryMethods:SetPage(page)
	self.page = math.min(math.max(page, 1), self:GetNumPages())
	self:RefreshPage()
end

function RSGalleryMethods:RefreshCell(cell, key)
	local request = self.request
	local background, border
	cell.Icon:Hide()
	if (self.grid == SQUARE_GRID) then
		background = RSButtonStyles.CreateArt("none")
		border = background
		if (request.isArrow) then
			RSButtonSkin.ApplyArrowIcon(cell.Icon, key, ARROW_ICON_SIZE)
		elseif (request.isButtonIcon) then
			RSButtonSkin.ApplyButtonIcon(cell.Icon, key, BUTTON_ICON_SIZE)
		else
			RSButtonSkin.ApplyOverlayIcon(cell.Icon, key, self.grid.height)
		end
	elseif (request.isBorder) then
		background = RSButtonStyles.CreateArt("color", nil, { 0.12, 0.13, 0.16, 1 })
		border = RSButtonStyles.CreateArt("game", key, key == "pixel" and { 0.8, 0.8, 0.8, 1 } or nil, {
			size = key == "pixel" and 1 or 12,
			scale = RSButtonStyles.GetFittingScale(key, self.grid.height),
		})
	else
		background = RSButtonStyles.CreateArt("game", key)
		border = RSButtonStyles.CreateArt("none")
	end
	RSButtonSkin.ApplyArt(cell.Art, background, border, self.grid.width, self.grid.height, not request.isBorder and request.assets or nil)
	cell.Label:SetText(request.labels[key] or key)
	cell.Selected:SetShown(key == request.get())
end

function RSGalleryMethods:RefreshPage()
	if (not self.request) then
		return
	end

	for i = 1, self.pageSize do
		local cell = self.cells[i]
		cell.key = self.keys[(self.page - 1) * self.pageSize + i]
		cell:SetShown(cell.key ~= nil)
		if (cell.key) then
			self:RefreshCell(cell, cell.key)
		end
	end

	self.Empty:SetShown(#self.keys == 0)
	self.PageText:SetText(string.format("%d / %d", self.page, self:GetNumPages()))
	self.Previous:SetEnabled(self.page > 1)
	self.Next:SetEnabled(self.page < self:GetNumPages())
end

local function CreateCell(gallery)
	local cell = CreateFrame("Button", nil, gallery)

	cell.Selected = cell:CreateTexture(nil, "BACKGROUND")
	cell.Selected:SetPoint("TOPLEFT", cell, "TOPLEFT", -3, 3)
	cell.Selected:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 3, -1)
	cell.Selected:SetColorTexture(1, 0.82, 0, 0.45)

	cell.Art = CreateFrame("Frame", nil, cell)
	cell.Art:SetPoint("TOP")
	RSButtonSkin.CreateArt(cell.Art)
	cell.Icon = cell.Art:CreateTexture(nil, "ARTWORK")
	cell.Icon:SetPoint("CENTER")

	cell.Label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	cell.Label:SetPoint("BOTTOMLEFT")
	cell.Label:SetPoint("BOTTOMRIGHT")
	cell.Label:SetHeight(LABEL_HEIGHT)
	cell.Label:SetWordWrap(false)

	cell:SetScript("OnClick", function()
		gallery.request.set(cell.key)
		gallery.designer:RefreshOptions()
		gallery:RefreshPage()
	end)
	cell:SetScript("OnEnter", function()
		GameTooltip:SetOwner(cell, "ANCHOR_TOP")
		GameTooltip:SetText(gallery.request.labels[cell.key] or cell.key)
		GameTooltip:Show()
	end)
	cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return cell
end

local function CreateTextButton(gallery, text, width, onClick)
	local button = CreateFrame("Button", nil, gallery, "UIPanelButtonTemplate")
	button:SetText(text)
	button:SetSize(math.max(width, button:GetTextWidth() + 24), 22)
	button:SetScript("OnClick", onClick)
	return button
end

function RSDesignerGallery.Create(designer)
	local gallery = CreateFrame("Frame", nil, designer)
	for name, method in pairs(RSGalleryMethods) do
		gallery[name] = method
	end
	gallery:Hide()
	gallery.designer = designer
	gallery.keys = {}
	gallery.page = 1
	gallery:SetHeight(HEADER_HEIGHT + 6 + GRID.rows * (GRID.height + LABEL_HEIGHT + CELL_SPACING))
	gallery:SetPoint("BOTTOMLEFT", designer.Options, "BOTTOMRIGHT", 10, 0)
	gallery:SetPoint("BOTTOMRIGHT", designer, "BOTTOMRIGHT", -14, 48)
	gallery:EnableMouse(true)

	local background = gallery:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints(gallery)
	background:SetColorTexture(0.03, 0.03, 0.04, 0.95)

	local function RefreshList()
		gallery:RefreshKeys()
		gallery:RefreshPage()
	end

	gallery.Search = CreateFrame("EditBox", nil, gallery, "SearchBoxTemplate")
	gallery.Search:SetSize(170, 22)
	gallery.Search:SetPoint("TOPLEFT", gallery, "TOPLEFT", 16, -7)
	gallery.Search:HookScript("OnTextChanged", RefreshList)

	gallery.ShowAll = CreateFrame("CheckButton", nil, gallery, "UICheckButtonTemplate")
	gallery.ShowAll:SetSize(24, 24)
	gallery.ShowAll:SetPoint("LEFT", gallery.Search, "RIGHT", 8, 0)
	gallery.ShowAll.Text:SetText(AL["DESIGNER_GALLERY_ALL"])
	gallery.ShowAll.Text:SetFontObject("GameFontHighlightSmall")
	gallery.ShowAll:SetScript("OnClick", RefreshList)

	gallery.Close = CreateTextButton(gallery, AL["DESIGNER_GALLERY_CLOSE"], 70, function() gallery:Hide() end)
	gallery.Close:SetPoint("TOPRIGHT", gallery, "TOPRIGHT", -8, -7)
	gallery.Next = CreateTextButton(gallery, ">", 24, function() gallery:SetPage(gallery.page + 1) end)
	gallery.Next:SetPoint("RIGHT", gallery.Close, "LEFT", -10, 0)
	gallery.PageText = gallery:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	gallery.PageText:SetPoint("RIGHT", gallery.Next, "LEFT", -4, 0)
	gallery.PageText:SetWidth(62)
	gallery.Previous = CreateTextButton(gallery, "<", 24, function() gallery:SetPage(gallery.page - 1) end)
	gallery.Previous:SetPoint("RIGHT", gallery.PageText, "LEFT", -4, 0)

	gallery.Empty = gallery:CreateFontString(nil, "ARTWORK", "GameFontDisable")
	gallery.Empty:SetPoint("CENTER")
	gallery.Empty:SetText(AL["DESIGNER_GALLERY_EMPTY"])

	gallery.cells = {}
	for i = 1, MAX_CELLS do
		gallery.cells[i] = CreateCell(gallery)
	end
	gallery:LayoutCells(GRID)

	gallery:EnableMouseWheel(true)
	gallery:SetScript("OnMouseWheel", function(_, delta) gallery:SetPage(gallery.page - delta) end)
	gallery:SetScript("OnHide", function()
		gallery.request = nil
		if (designer:IsShown()) then
			designer:UpdateCanvasSize()
		end
	end)
	return gallery
end
