-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local LibStub = _G.LibStub
local ADDON_NAME, private = ...

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- Minimap pins
local HBD_Pins = LibStub("HereBeDragons-Pins-2.0")
local HBD = LibStub("HereBeDragons-2.0")

-- Minimap icon
local ldi = LibStub("LibDBIcon-1.0")

local RSMinimap = private.NewLib("RareScannerMinimap")

-- RareScanner database libraries
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSContainerDB = private.ImportLib("RareScannerContainerDB")
local RSEventDB = private.ImportLib("RareScannerEventDB")
local RSGuideDB = private.ImportLib("RareScannerGuideDB")

-- RareScanner services
local RSMap = private.ImportLib("RareScannerMap")
local RSRecentlySeenTracker = private.ImportLib("RareScannerRecentlySeenTracker")
local RSNpcPOI = private.ImportLib("RareScannerNpcPOI")
local RSContainerPOI = private.ImportLib("RareScannerContainerPOI")
local RSEventPOI = private.ImportLib("RareScannerEventPOI")
local RSGuidePOI = private.ImportLib("RareScannerGuidePOI")

-- RareScanner general libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSOverlayZone = private.ImportLib("RareScannerOverlayZone")

---============================================================================
-- Minimap button
---============================================================================

local MINIMAP_BUTTON_NAME = "RareScannerMinimapIcon"
local OVERLAY_FRAME_LEVEL = 1001
local ENTITY_FRAME_LEVEL = 1002
local GUIDE_FRAME_LEVEL = 1004

function RSMinimap.LoadMinimapButton()
	local RareScannerMinimapLDB = LibStub("LibDataBroker-1.1"):NewDataObject("RareScannerLDB", {
		type = "data source",
		text = "RareScanner",
		label = "RareScanner",
		icon = RSConstants.ADDON_ICON_TEXTURE,
		iconCoords = { 0, 0.9, 0.0, 0.9 },
		OnClick = function(self, button) 
			if (not InCombatLockdown()) then
				if (button == "LeftButton") then
					RSExplorerFrame:Show()
				elseif (button == "RightButton") then
					RSSettingsFrame:Open()
				end
			end
		end,
		OnTooltipShow = function(tooltip)
			tooltip:SetText("RareScanner")
			tooltip:AddLine(AL["MINIMAP_ICON_TOOLTIP1"], 1, 1, 1)
			tooltip:AddLine(AL["MINIMAP_ICON_TOOLTIP2"], 1, 1, 1)
		end
	})
	
	ldi:Register(MINIMAP_BUTTON_NAME, RareScannerMinimapLDB, RSConfigDB.GetMMinimapButtonDB()) 
end

function RSMinimap.ToggleMinimapButton() 
	if (RSConfigDB.IsShowingMinimapButton()) then 
		ldi:Show(MINIMAP_BUTTON_NAME) 
	else 
		ldi:Hide(MINIMAP_BUTTON_NAME) 
	end 
end

---============================================================================
-- All layerers
---============================================================================

local previousMapID
local pinFramesPool
local guideFramesPool

function RSMinimap.RemoveAllData()
	HBD_Pins:RemoveAllMinimapIcons(RSMinimap)
	
	if (pinFramesPool) then
		pinFramesPool:ReleaseAll()
	end
	
	RSMinimap.RemoveAllOverlays()
	
	if (guideFramesPool) then
		guideFramesPool:ReleaseAll()
	end
end

---============================================================================
-- Entities layer
---============================================================================

local function AddMinimapPin(POI)
	if (not POI) then
		return
	end
	
	local pin = pinFramesPool:Acquire()
	pin.POI = POI
		
	-- Ignore POIs from worldmap
	if (not POI.worldmap) then
		RSIcons.SetTexture(pin.Texture, POI)
		pin.Texture:SetScale(RSConfigDB.GetIconsMinimapScale())
		pin:SetFrameLevel(ENTITY_FRAME_LEVEL)
		pin.IconTexture:SetAtlas(POI.iconAtlas)
		if (type(POI.mapID) == "number" and type(RSUtils.FixCoord(POI.x)) == "number" and type(RSUtils.FixCoord(POI.y)) == "number") then
			HBD_Pins:AddMinimapIconMap(RSMinimap, pin, POI.mapID, RSUtils.FixCoord(POI.x), RSUtils.FixCoord(POI.y), false, false)
		end
	end
end

function RSMinimap.RefreshAllData(forzed)
	-- Ignore if minimap not available
	if (not Minimap:IsVisible()) then
		RSMinimap.RemoveAllData()
		return
	end
	
	-- Ignore if not showing icons in the minimap
	if (not RSConfigDB:IsShowingMinimapIcons()) then
		RSMinimap.RemoveAllData()
		return
	end

	-- Gets MAPID from players position
	local mapID = C_Map.GetBestMapForUnit("player")
	if (not mapID or mapID == 0) then
		return
	end

	-- If same zone ignore it
	if (not forzed and previousMapID and previousMapID == mapID) then
		return
	end

	-- Initialize pool
	if (not pinFramesPool) then
		pinFramesPool = CreateFramePool("FRAME", Minimap, "RSMinimapPinTemplate");
	end

	-- Release current pins
	RSMinimap.RemoveAllData()

	-- Otherwise refresh data
	previousMapID = mapID

	-- Loads new pins
	local POIs = RSMap.GetMapPOIs(mapID, false, true)
	if (not POIs) then
		return
	end

	for _, POI in ipairs (POIs) do
		AddMinimapPin(POI)
	end
	
	-- Adds overlay if active
	for entityID, _ in pairs (RSGeneralDB.GetAllOverlayActive()) do
		RSMinimap.AddOverlay(entityID)
	end
	
	-- Adds guide if active
	if (RSGeneralDB.GetGuideActive()) then
		RSMinimap.AddGuide(RSGeneralDB.GetGuideActive())
	end
end

-- Copy of the found info with the coordinates of the pin, without changing the database
local function GetPinFoundInfo(alreadyFoundInfo, POI)
	local pinFoundInfo = {}
	RSUtils.CloneTable(alreadyFoundInfo, pinFoundInfo)
	pinFoundInfo.mapID = POI.mapID
	pinFoundInfo.coordX = POI.x
	pinFoundInfo.coordY = POI.y
	return pinFoundInfo
end

function RSMinimap.RefreshEntityState(entityID)
	if (pinFramesPool) then
		local pinExists = false
		for pin in pinFramesPool:EnumerateActive() do
			local POI = pin.POI
			if (POI.entityID == entityID) then
				pinExists = true
				HBD_Pins:RemoveMinimapIcon(RSMinimap, pin)
				local isRecentlySeenSpot = POI.isRecentlySeenSpot
				
				local isFiltered = false
				if (POI.isNpc) then
					-- If it is one of the spots of an entity that spawns in multiple places use the POIs coordinates
					local alreadyFoundInfo = RSGeneralDB.GetAlreadyFoundEntity(entityID, RSConstants.NPC_VIGNETTE)
					if (alreadyFoundInfo and isRecentlySeenSpot) then
						alreadyFoundInfo = GetPinFoundInfo(alreadyFoundInfo, POI)
					end
					
					POI = RSNpcPOI.GetNpcPOI(entityID, POI.mapID, RSNpcDB.GetInternalNpcInfo(entityID), alreadyFoundInfo)
					if (POI.isDead and not RSConfigDB.IsShowingAlreadyKilledNpcs()) then
						isFiltered = true
					end
				elseif (POI.isContainer) then
					-- If it is one of the spots of an entity that spawns in multiple places use the POIs coordinates
					local alreadyFoundInfo = RSGeneralDB.GetAlreadyFoundEntity(entityID, RSConstants.CONTAINER_VIGNETTE)
					if (alreadyFoundInfo and isRecentlySeenSpot) then
						alreadyFoundInfo = GetPinFoundInfo(alreadyFoundInfo, POI)
					end
					
					POI = RSContainerPOI.GetContainerPOI(entityID, POI.mapID, RSContainerDB.GetInternalContainerInfo(entityID), alreadyFoundInfo)
					if (POI.isOpened and not RSConfigDB.IsShowingAlreadyOpenedContainers()) then
						isFiltered = true
					end
				elseif (POI.isEvent) then
					local alreadyFoundInfo = RSGeneralDB.GetAlreadyFoundEntity(entityID, RSConstants.EVENT_VIGNETTE)
					POI = RSEventPOI.GetEventPOI(entityID, POI.mapID, RSEventDB.GetInternalEventInfo(entityID), alreadyFoundInfo)
					if (POI.isCompleted and not RSConfigDB.IsShowingCompletedEvents()) then
						isFiltered = true
					end
				end
				
				-- The spots of the entities that spawn in multiple places are only shown while they are recently seen, like in the world map
				if (isRecentlySeenSpot and not RSRecentlySeenTracker.IsRecentlySeen(entityID, POI.x, POI.y)) then
					isFiltered = true
				-- Without coordinates in the map of the pin it can't be shown
				elseif (not POI.x or not POI.y) then
					isFiltered = true
				end
				
				if (isFiltered) then
					RSLogger:PrintDebugMessage(string.format("RSMinimap.RefreshEntityState[RELEASED][%s,x=%s,y=%s]", entityID, tostring(POI.x), tostring(POI.y)))
					pinFramesPool:Release(pin)
				else
					RSLogger:PrintDebugMessage(string.format("RSMinimap.RefreshEntityState[ADDED][%s,x=%s,y=%s]", entityID, tostring(POI.x), tostring(POI.y)))
					RSIcons.SetTexture(pin.Texture, POI)
					pin.Texture:SetScale(RSConfigDB.GetIconsMinimapScale())
					pin.IconTexture:SetAtlas(POI.iconAtlas)
					pin:SetFrameLevel(ENTITY_FRAME_LEVEL)
					if (type(POI.mapID) == "number" and type(RSUtils.FixCoord(POI.x)) == "number" and type(RSUtils.FixCoord(POI.y)) == "number") then
						HBD_Pins:AddMinimapIconMap(RSMinimap, pin, POI.mapID, RSUtils.FixCoord(POI.x), RSUtils.FixCoord(POI.y), false, false)
					end
				end
				
				-- If the entity spawns in multiple places keep checking the rest of entities in the list
				if (not RSNpcDB.IsMultiZoneSpawn(entityID) and not RSContainerDB.IsRepeatable(entityID)) then
					break
				end
			end
		end
		
		if (not pinExists) then
			-- Avoid adding the pin if it doesn't belong to the current player's map
			if (not previousMapID) then
				return
			else
				local mapID = C_Map.GetBestMapForUnit("player")
				if (not mapID or mapID ~= previousMapID) then
					return
				end
			end
	
			-- Same filters as when the minimap is refreshed
			AddMinimapPin(RSMap.GetMapEntityPOI(entityID, previousMapID, false, true))
		end
	end
end

function RSMinimap.HideIcon(entityID, x, y)
	if (pinFramesPool) then
		for pin in pinFramesPool:EnumerateActive() do
			local POI = pin.POI
			if (x ~= nil and y ~= nil) then
				if (POI.entityID == entityID and POI.x == x and POI.y == y) then
					HBD_Pins:RemoveMinimapIcon(RSMinimap, pin)
					pinFramesPool:Release(pin)
					break
				end
			elseif (POI.entityID == entityID) then
				HBD_Pins:RemoveMinimapIcon(RSMinimap, pin)
				pinFramesPool:Release(pin)
				break
			end
		end
	end
end

---============================================================================
-- Overlay layer
---============================================================================

local OVERLAY_UPDATE_SECONDS = 0.05

local MINIMAP_ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- Zones shown in the minimap by entityID, drawn with quads so they can rotate with the minimap
local overlayZones = {}
local overlayFrame
local overlayTextures = { fill = {}, borders = {} }
local lastOverlayState = {}

local function IsMinimapRound()
	return not GetMinimapShape or GetMinimapShape() == "ROUND"
end

-- Round minimaps use the mask, the square ones are clipped by the frame
local function GetOverlayFrame()
	if (not overlayFrame) then
		overlayFrame = CreateFrame("Frame", nil, Minimap)
		overlayFrame:SetAllPoints(Minimap)
		overlayFrame:SetFrameLevel(OVERLAY_FRAME_LEVEL)
		overlayFrame:SetClipsChildren(true)
		overlayFrame.mask = overlayFrame:CreateMaskTexture()
		overlayFrame.mask:SetTexture(MINIMAP_ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		overlayFrame.mask:SetAllPoints(Minimap)
		overlayFrame.round = false

		local elapsedTime = 0
		overlayFrame:SetScript("OnUpdate", function(self, elapsed)
			elapsedTime = elapsedTime + elapsed
			if (elapsedTime >= OVERLAY_UPDATE_SECONDS) then
				elapsedTime = 0
				RSMinimap.UpdateOverlays()
			end
		end)
	end
	return overlayFrame
end

local function RefreshOverlayMask()
	local frame = GetOverlayFrame()
	local round = IsMinimapRound()
	if (frame.round ~= round) then
		frame.round = round
		for _, textures in pairs(overlayTextures) do
			for _, texture in ipairs(textures) do
				if (round) then
					texture:AddMaskTexture(frame.mask)
				else
					texture:RemoveMaskTexture(frame.mask)
				end
			end
		end
	end
end

-- The textures are placed once in the center of the minimap (1x1) and then only their corners are moved
local function GetOverlayTexture(textures, index, layer, r, g, b, a)
	local texture = textures[index]
	if (not texture) then
		local frame = GetOverlayFrame()
		texture = frame:CreateTexture(nil, layer)
		texture:SetColorTexture(1, 1, 1)
		texture:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
		texture:SetSize(1, 1)
		if (frame.round) then
			texture:AddMaskTexture(frame.mask)
		end
		textures[index] = texture
	end
	texture:Show()

	-- The textures are shared by the zones, the colour only changes when it is different
	if (texture.r ~= r or texture.g ~= g or texture.b ~= b or texture.a ~= a) then
		texture.r, texture.g, texture.b, texture.a = r, g, b, a
		texture:SetVertexColor(r, g, b, a)
	end
	return texture
end

-- Corners of the quad in pixels from the center of the minimap (y up)
local function SetOverlayQuad(texture, upperLeftX, upperLeftY, lowerLeftX, lowerLeftY, upperRightX, upperRightY, lowerRightX, lowerRightY)
	texture:SetVertexOffset(UPPER_LEFT_VERTEX, upperLeftX + 0.5, upperLeftY - 0.5)
	texture:SetVertexOffset(LOWER_LEFT_VERTEX, lowerLeftX + 0.5, lowerLeftY + 0.5)
	texture:SetVertexOffset(UPPER_RIGHT_VERTEX, upperRightX - 0.5, upperRightY - 0.5)
	texture:SetVertexOffset(LOWER_RIGHT_VERTEX, lowerRightX - 0.5, lowerRightY + 0.5)
end

local function HideOverlayTextures(textures, from)
	for i = from, #textures do
		textures[i]:Hide()
	end
end

-- The quads out of the minimap aren't drawn
local function IsQuadVisible(halfWidth, halfHeight, x1, y1, x2, y2, x3, y3, x4, y4)
	return math.min(x1, x2, x3, x4) < halfWidth and math.max(x1, x2, x3, x4) > -halfWidth
		and math.min(y1, y2, y3, y4) < halfHeight and math.max(y1, y2, y3, y4) > -halfHeight
end

-- Something with this center and radius in yards can be in the minimap
local function IsNear(playerX, playerY, x, y, radius, reach)
	local distance = reach + radius
	return (x - playerX) ^ 2 + (y - playerY) ^ 2 <= distance * distance
end

function RSMinimap.UpdateOverlays(forced)
	local playerX, playerY, playerInstance = HBD:GetPlayerWorldPosition()
	local radius = C_Minimap.GetViewRadius()
	local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or nil
	if (not playerX or not radius or radius <= 0) then
		return
	end

	-- Only when something changed (movements under a quarter of pixel aren't visible)
	local halfWidth, halfHeight = Minimap:GetWidth() / 2, Minimap:GetHeight() / 2
	local state = lastOverlayState
	if (not forced and state.x and state.radius == radius and state.facing == facing
		and math.sqrt((state.x - playerX) ^ 2 + (state.y - playerY) ^ 2) / radius * halfWidth < 0.25) then
		return
	end
	state.x, state.y, state.radius, state.facing = playerX, playerY, radius, facing
	RefreshOverlayMask()

	local sin, cos = math.sin(facing or 0), math.cos(facing or 0)
	local scaleX, scaleY = halfWidth / radius, halfHeight / radius
	local halfThickness = RSConfigDB.GetWorldMapOverlayBorderThickness() * RSConstants.OVERLAY_ZONE_MINIMAP_BORDER_SCALE / 2
	local halfThicknessYards = halfThickness / scaleX
	local numFill, numBorders = 0, 0

	-- World coordinates to pixels from the center of the minimap
	local function Project(x, y)
		local dx, dy = playerX - x, playerY - y
		if (facing) then
			dx, dy = dx * cos - dy * sin, dx * sin + dy * cos
		end
		return dx * scaleX, -dy * scaleY
	end

	-- The zones far from the minimap are skipped
	local reach = radius * math.sqrt(2)
	for _, info in pairs(overlayZones) do
		local distanceX = math.max(info.minX - playerX, 0, playerX - info.maxX)
		local distanceY = math.max(info.minY - playerY, 0, playerY - info.maxY)
		if (info.instance == playerInstance and distanceX * distanceX + distanceY * distanceY <= reach * reach) then
			for _, quad in ipairs(info.fill) do
				if (IsNear(playerX, playerY, quad.x, quad.y, quad.radius, reach)) then
					local x1, y1 = Project(quad[1], quad[2])
					local x2, y2 = Project(quad[3], quad[4])
					local x3, y3 = Project(quad[5], quad[6])
					local x4, y4 = Project(quad[7], quad[8])
					if (IsQuadVisible(halfWidth, halfHeight, x1, y1, x2, y2, x3, y3, x4, y4)) then
						numFill = numFill + 1
						local texture = GetOverlayTexture(overlayTextures.fill, numFill, "ARTWORK", info.r, info.g, info.b, RSConstants.OVERLAY_ZONE_FILL_ALPHA)
						SetOverlayQuad(texture, x1, y1, x2, y2, x3, y3, x4, y4)
					end
				end
			end

			-- Border with quads that share their corners, half of the width to each side of the line
			if (halfThickness > 0) then
				for _, line in ipairs(info.borderLines) do
					if (IsNear(playerX, playerY, line.x, line.y, line.radius, reach)) then
						-- Every quad joins the corners of the previous point and the current one
						local innerX, innerY, outerX, outerY
						for i, point in ipairs(line) do
							local dx, dy = point[3] * halfThicknessYards, point[4] * halfThicknessYards
							local nextInnerX, nextInnerY = Project(point[1] - dx, point[2] - dy)
							local nextOuterX, nextOuterY = Project(point[1] + dx, point[2] + dy)
							if (i > 1 and IsQuadVisible(halfWidth, halfHeight, innerX, innerY, nextInnerX, nextInnerY, outerX, outerY, nextOuterX, nextOuterY)) then
								numBorders = numBorders + 1
								local texture = GetOverlayTexture(overlayTextures.borders, numBorders, "OVERLAY", info.r, info.g, info.b, RSConstants.OVERLAY_ZONE_BORDER_ALPHA)
								SetOverlayQuad(texture, innerX, innerY, nextInnerX, nextInnerY, outerX, outerY, nextOuterX, nextOuterY)
							end
							innerX, innerY, outerX, outerY = nextInnerX, nextInnerY, nextOuterX, nextOuterY
						end
					end
				end
			end
		end
	end

	HideOverlayTextures(overlayTextures.fill, numFill + 1)
	HideOverlayTextures(overlayTextures.borders, numBorders + 1)
end

function RSMinimap.AddOverlay(entityID)
	-- Gets MAPID from players position
	local mapID = C_Map.GetBestMapForUnit("player")
	if (not mapID or mapID == 0) then
		return
	end
	
	-- Check if the entity is actually active
	local overlayActive = RSGeneralDB.GetOverlayActive(entityID)
	if (not overlayActive) then
		return
	end
	
	-- Gets the information of the entity
	local isNpc = false
	local isContainer = false
	if (RSNpcDB.GetInternalNpcInfo(entityID)) then
		isNpc = true
	elseif (RSContainerDB.GetInternalContainerInfo(entityID)) then
		isContainer = true
	end
	
	-- Check if the entity belongs to that map
	if ((isNpc and not RSNpcDB.IsInternalNpcInMap(entityID, mapID)) or (isContainer and not RSContainerDB.IsInternalContainerInMap(entityID, mapID))) then
		return
	end

	local overlay = nil
	if (isNpc) then
		overlay = RSNpcDB.GetInternalNpcOverlay(entityID, mapID)
	elseif (isContainer) then
		overlay = RSContainerDB.GetInternalContainerOverlay(entityID, mapID)
	end

	if (overlay) then
		-- World coordinates of the corners of the map
		local worldX, worldY, instance = HBD:GetWorldCoordinatesFromZone(0, 0, mapID)
		local worldX2, worldY2 = HBD:GetWorldCoordinatesFromZone(1, 1, mapID)
		if (not worldX or not worldX2) then
			return
		end

		local r, g, b = RSConfigDB.GetWorldMapOverlayColour(overlayActive.colourID)
		local zone = RSOverlayZone.GetZone(overlay, nil, isContainer)
		local worldWidth, worldHeight = worldX2 - worldX, worldY2 - worldY
		local info = { r = r, g = g, b = b, instance = instance, fill = {}, borderLines = {} }

		-- Everything in world coordinates, so the minimap only has to move and rotate it
		local function GetWorld(x, y)
			return worldX + x * worldWidth, worldY + y * worldHeight
		end

		local left, top = GetWorld(zone.left, zone.top)
		local right, bottom = GetWorld(zone.right, zone.bottom)
		info.minX, info.maxX = math.min(left, right), math.max(left, right)
		info.minY, info.maxY = math.min(top, bottom), math.max(top, bottom)

		-- Center and radius of the points { x, y }, to skip them quickly when they are far from the minimap
		local function SetCircle(target, points)
			local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
			for _, point in ipairs(points) do
				minX, maxX = math.min(minX, point[1]), math.max(maxX, point[1])
				minY, maxY = math.min(minY, point[2]), math.max(maxY, point[2])
			end
			target.x, target.y = (minX + maxX) / 2, (minY + maxY) / 2
			target.radius = math.sqrt((maxX - minX) ^ 2 + (maxY - minY) ^ 2) / 2
		end

		-- Fill: corners upper left, lower left, upper right and lower right
		for _, quad in ipairs(zone.fill) do
			local x1, y1 = GetWorld(quad[2], quad[1])
			local x2, y2 = GetWorld(quad[5], quad[4])
			local x3, y3 = GetWorld(quad[3], quad[1])
			local x4, y4 = GetWorld(quad[6], quad[4])
			local corners = { x1, y1, x2, y2, x3, y3, x4, y4 }
			SetCircle(corners, { { x1, y1 }, { x2, y2 }, { x3, y3 }, { x4, y4 } })
			tinsert(info.fill, corners)
		end

		-- Border: points and their miter in yards for each yard of width
		local yardsPerMapWidth = math.abs(worldWidth)
		for _, points in ipairs(zone.borderLines) do
			local worldPoints = {}
			for i, point in ipairs(points) do
				local x, y = GetWorld(point[1], point[2])
				local miterX = point[3] * point[5] * worldWidth / yardsPerMapWidth
				local miterY = point[4] * point[5] / zone.aspect * worldHeight / yardsPerMapWidth
				worldPoints[i] = { x, y, miterX, miterY }
			end
			SetCircle(worldPoints, worldPoints)
			tinsert(info.borderLines, worldPoints)
		end

		overlayZones[entityID] = info
		GetOverlayFrame():Show()
		RSMinimap.UpdateOverlays(true)
	end
end

function RSMinimap.RemoveOverlay(entityID)
	if (overlayZones[entityID]) then
		overlayZones[entityID] = nil
		RSMinimap.UpdateOverlays(true)
		if (not next(overlayZones)) then
			overlayFrame:Hide()
		end
	end
end

function RSMinimap.RemoveAllOverlays()
	wipe(overlayZones)
	if (overlayFrame) then
		for _, textures in pairs(overlayTextures) do
			HideOverlayTextures(textures, 1)
		end
		overlayFrame:Hide()
	end
end

---============================================================================
-- Guide layer
---============================================================================

function RSMinimap.AddGuide(entityID)
	-- Gets MAPID from players position
	local mapID = C_Map.GetBestMapForUnit("player")
	if (not mapID or mapID == 0) then
		return
	end
	
	-- Check if the entity is actually active
	if (not RSGeneralDB.GetGuideActive() or RSGeneralDB.GetGuideActive() ~= entityID) then
		return
	end
	
	-- Initializes the pool
	if (not guideFramesPool) then
		guideFramesPool = CreateFramePool("FRAME", Minimap, "RSMinimapPinTemplate");
	end

	local guide = nil
	if (RSNpcDB.GetInternalNpcInfo(entityID)) then
		guide = RSGuideDB.GetNpcGuide(entityID, mapID)
	elseif (RSContainerDB.GetInternalContainerInfo(entityID)) then
		guide = RSGuideDB.GetContainerGuide(entityID, mapID)
	else
		guide = RSGuideDB.GetEventGuide(entityID, mapID)
	end

	if (guide) then
		for pinType, info in pairs (guide) do
			if (not info.questID or not C_QuestLog.IsQuestFlaggedCompleted(info.questID)) then
				local POI = RSGuidePOI.GetGuidePOI(entityID, pinType, info)
				local pin = guideFramesPool:Acquire()
				pin.POI = POI
				if (pin.POI.tooltip and pin.POI.tooltip.comment) then
					pin.POI.name = pin.POI.tooltip.comment
				end
				pin.Texture:SetTexture(POI.texture)
				pin.Texture:SetScale(RSConfigDB.GetIconsMinimapScale())
				pin.IconTexture:SetAtlas(POI.iconAtlas)
				pin:SetFrameLevel(GUIDE_FRAME_LEVEL)
				HBD_Pins:AddMinimapIconMap(RSMinimap, pin, mapID, POI.x, POI.y, false, false)
			end
		end
	end
end

function RSMinimap.RemoveGuide(entityID)
	if (guideFramesPool) then
		for pin in guideFramesPool:EnumerateActive() do
			if (pin.POI.entityID == entityID) then
				guideFramesPool:Release(pin)
				HBD_Pins:RemoveMinimapIcon(RSMinimap, pin)
			end
		end
	end
end
