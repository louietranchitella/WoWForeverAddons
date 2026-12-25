-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

-- RareScanner libraries
local RSConstants = private.ImportLib("RareScannerConstants")

-- RareScanner database libraries
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")

-- RareScanner general libraries
local RSUtils = private.ImportLib("RareScannerUtils")
local RSTooltip = private.ImportLib("RareScannerTooltip")
local RSOverlayZone = private.ImportLib("RareScannerOverlayZone")

RSOverlayMixin = CreateFromMixins(RSPinMixin);

-- Above the pins of the game (MapCanvas MAX_FRAME_LEVEL)
local OVERLAY_FRAME_LEVEL = 9000

-- Width of the border, like the size of the icons: the width chosen by the player with the minimum zoom
-- (from half of it to 1.5 times depending on the size of the map in the screen) and growing with the zoom
local function GetBorderThickness(mapFrame)
	local scrollContainer = WorldMapFrame.ScrollContainer
	local minZoomScale = scrollContainer.zoomLevels and scrollContainer:GetScaleForMinZoom() or WorldMapFrame:GetCanvasScale()

	-- Width of the map in the screen with the minimum zoom
	local minZoomWidth = mapFrame:GetWidth() * mapFrame:GetEffectiveScale() / UIParent:GetEffectiveScale() * minZoomScale / WorldMapFrame:GetCanvasScale()
	local factor = math.max(0.5, math.min(minZoomWidth / RSConstants.OVERLAY_ZONE_BORDER_MAP_WIDTH, 1.5))
	local zoomScale = Lerp(1, RSConstants.OVERLAY_ZONE_BORDER_MAX_ZOOM_SCALE, Saturate(WorldMapFrame:GetCanvasZoomPercent()))
	return RSConfigDB.GetWorldMapOverlayBorderThickness() * factor * zoomScale / WorldMapFrame:GetCanvasScale()
end

function RSOverlayMixin:OnLoad()
	RSPinMixin.OnLoad(self)
	self.regions = { fill = {}, glow = {}, border = {} }
	self:RegisterEvent("PLAYER_REGEN_DISABLED")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
end

-- The propagation can't change in combat
function RSOverlayMixin:OnEvent(event)
	self:SetPropagateMouseClicks(event == "PLAYER_REGEN_DISABLED" or not self.inside)
end

-- One pin per overlay, as big as its zone
function RSOverlayMixin:OnAcquired(overlay, r, g, b, poi, groupPin)
	-- In the world map the frame level doesn't always keep them below the entity pins (HIGH), the strata does
	self:SetFrameStrata(self:GetParent():GetFrameStrata())
	self:SetFrameLevel(OVERLAY_FRAME_LEVEL)

	-- Set attributes
	-- Group pins pass the child POI and the group pin itself
	self.pin = groupPin or poi
	self.childPOI = groupPin and poi or nil
	local entityPOI = groupPin and poi or poi.POI
	self.zone = RSOverlayZone.GetZone(overlay, nil, entityPOI.isContainer)
	self.layoutWidth, self.layoutHeight, self.borderThickness = nil, nil, nil
	self.x = (self.zone.left + self.zone.right) / 2
	self.y = (self.zone.top + self.zone.bottom) / 2

	self.inside = false

	RSOverlayZone.ShowZone(self, self.regions, self.zone, r, g, b)
	self:UpdateScale()
end

function RSOverlayMixin:UpdateScale()
	RSPinMixin.UpdateScale(self)
	if (not self.zone) then
		return
	end

	local mapFrame = self:GetMap():GetMapFrame()
	local width, height = mapFrame:GetWidth(), mapFrame:GetHeight()
	local left, top = self.zone.left, self.zone.top

	-- Pixels from the top left corner of the pin (y up)
	local function GetX(x)
		return (x - left) * width
	end
	local function GetY(y)
		return -(y - top) * height
	end

	-- The zone is inside of the map, so it only moves when the size of the map changes (not with the zoom)
	local resized = self.layoutWidth ~= width or self.layoutHeight ~= height
	if (resized) then
		self.layoutWidth, self.layoutHeight = width, height
		self:SetSize((self.zone.right - left) * width, (self.zone.bottom - top) * height)
		RSOverlayZone.PlaceZone(self, self.regions, self.zone, GetX, GetY)
	end

	-- The width of the border is in the screen, so it is only placed again when its width changes a lot
	local thickness = GetBorderThickness(mapFrame)
	local placed = self.borderThickness
	if (resized or not placed or math.abs(thickness - placed) > placed * 0.15) then
		self.borderThickness = thickness
		RSOverlayZone.PlaceBorder(self, self.regions, self.zone, GetX, GetY, thickness)
	end
end

function RSOverlayMixin:OnReleased()
	self:SetScript("OnUpdate", nil)
	if (self.inside) then
		self:SetInside(false)
	end
	self.zone = nil
	RSPinMixin.OnReleased(self)
end

function RSOverlayMixin:OnMouseEnter()
	self:SetScript("OnUpdate", self.OnUpdate)
end

function RSOverlayMixin:OnMouseLeave()
	self:SetScript("OnUpdate", nil)
	self:SetInside(false)
end

function RSOverlayMixin:OnUpdate()
	self:SetInside(RSOverlayZone.IsInside(self.zone, WorldMapFrame:GetNormalizedCursorPosition()))
end

function RSOverlayMixin:SetInside(inside)
	if (self.inside == inside) then
		return
	end

	self.inside = inside
	if (not InCombatLockdown()) then
		self:SetPropagateMouseClicks(not inside)
	end
	if (inside) then
		if (not self.pin.ShowPingAnim:IsPlaying() and not self.pin:IsReputationHighlight()) then
			self.pin.ShowPingAnim:Play()
		end

		RSTooltip.Tooltip:SetOwner(self, "ANCHOR_CURSOR")
		if (self.childPOI) then
			RSTooltip.Tooltip:SetText(self.childPOI.name)
		elseif (self.pin.POI) then
			RSTooltip.Tooltip:SetText(self.pin.POI.name)
		else
			RSTooltip.Tooltip:SetText(self.pin.name)
		end
		RSTooltip.Tooltip:Show()
	else
		if (self.pin.ShowPingAnim and self.pin.ShowPingAnim:IsPlaying()) then
			self.pin.ShowPingAnim:Stop();
		end
		RSTooltip.Tooltip:Hide()
	end
end

function RSOverlayMixin:OnMouseDown(button)
	if (button == "RightButton" and self.inside) then
		for pin in self:GetMap():EnumeratePinsByTemplate("RSOverlayTemplate") do
			if (pin ~= self and pin:GetEntityID() == self:GetEntityID()) then
				self:GetMap():RemovePin(pin)
			end
		end

		self:GetMap():RemovePin(self)
		RSGeneralDB.RemoveOverlayActive(self:GetEntityID())

		-- Refresh minimap
		RSMinimap.RefreshAllData(true)
	end
end

function RSOverlayMixin:GetEntityID()
	if (self.childPOI) then
		return self.childPOI.entityID
	elseif (self.pin.POI) then
		return self.pin.POI.entityID
	else
		return self.pin.entityID
	end
end