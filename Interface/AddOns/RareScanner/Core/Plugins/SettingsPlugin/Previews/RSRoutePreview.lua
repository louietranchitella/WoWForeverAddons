-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSRoutePreview = private.NewLib("RareScannerRoutePreview")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSMapPreview = private.ImportLib("RareScannerMapPreview")

local ROUTE = { { 0.14, 0.74 }, { 0.27, 0.42 }, { 0.43, 0.6 }, { 0.52, 0.24 }, { 0.7, 0.36 }, { 0.64, 0.72 }, { 0.87, 0.6 } }
local ROUTE_PLAYER = { 0.36, 0.5 }
local ROUTE_PLAYER_NEXT = 3
local MINIMAP_ROUTE_THICKNESS = 2 -- the one of RSRoute, it has no option
local ROUTE_ARROW_LENGTH = 6
local ROUTE_ARROW_WIDTH = 4

local function DrawLine(owner, alpha, thickness, x1, y1, x2, y2)
	owner.numLines = owner.numLines + 1
	local line = owner.lines[owner.numLines]
	if (not line) then
		line = owner.Route:CreateLine(nil, "OVERLAY")
		line:SetTexture([[Interface\Buttons\WHITE8X8]])
		owner.lines[owner.numLines] = line
	end

	local r, g, b = RSConfigDB.GetRouteColour()
	line:SetThickness(thickness)
	line:SetVertexColor(r, g, b, alpha)
	line:SetStartPoint("TOPLEFT", owner.Route, x1, y1)
	line:SetEndPoint("TOPLEFT", owner.Route, x2, y2)
	line:Show()
end

local function HideLines(owner)
	for _, line in ipairs(owner.lines) do
		line:Hide()
	end
	owner.numLines = 0
end

local function ClipToMinimap(x1, y1, x2, y2)
	local radius = RSMapPreview.MINIMAP_SIZE / 2
	local dx, dy = x2 - x1, y2 - y1
	local a, b, c = dx * dx + dy * dy, 2 * (x1 * dx + y1 * dy), x1 * x1 + y1 * y1 - radius * radius
	local discriminant = b * b - 4 * a * c
	if (discriminant <= 0) then
		return
	end

	local root = math.sqrt(discriminant)
	local from, to = math.max((-b - root) / (2 * a), 0), math.min((-b + root) / (2 * a), 1)
	if (from < to) then
		return x1 + from * dx, y1 + from * dy, x1 + to * dx, y1 + to * dy
	end
end

local function DrawMinimapRoute(preview, isAlone)
	local minimap = RSMapPreview.ShowMinimap(preview, ROUTE_PLAYER[1], ROUTE_PLAYER[2], isAlone)
	HideLines(minimap)
	minimap.Player:Show()

	local half = RSMapPreview.MINIMAP_SIZE / 2
	local previousX, previousY = 0, 0
	for i = ROUTE_PLAYER_NEXT, #ROUTE do
		local x, y = (ROUTE[i][1] - ROUTE_PLAYER[1]) * RSMapPreview.MINIMAP_MAP_WIDTH, -(ROUTE[i][2] - ROUTE_PLAYER[2]) * RSMapPreview.MINIMAP_MAP_WIDTH * RSMapPreview.MAP_ASPECT
		local x1, y1, x2, y2 = ClipToMinimap(previousX, previousY, x, y)
		if (x1 and RSConfigDB.IsShowingMinimapRoute()) then
			DrawLine(minimap, 0.75, MINIMAP_ROUTE_THICKNESS, half + x1, y1 - half, half + x2, y2 - half)
		end
		if (x * x + y * y < half * half) then
			RSMapPreview.AddMinimapPin(minimap, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, 0.5 + x / RSMapPreview.MINIMAP_SIZE, 0.5 - y / RSMapPreview.MINIMAP_SIZE)
		end
		previousX, previousY = x, y
	end
end

function RSRoutePreview.Show(preview)
	local map = RSMapPreview.Show(preview)
	HideLines(map)
	local width, height = map:GetSize()
	local thickness = RSConfigDB.GetRouteLineThickness()
	for i, point in ipairs(ROUTE) do
		RSMapPreview.AddEntityPin(map, RSIcons.GetNpcIcon, RSConstants.NORMAL_NPC_ICON, point[1], point[2])
		local nextPoint = ROUTE[i + 1]
		if (nextPoint) then
			local x1, y1, x2, y2 = point[1] * width, -point[2] * height, nextPoint[1] * width, -nextPoint[2] * height
			DrawLine(map, 0.75, thickness, x1, y1, x2, y2)
			if (RSConfigDB.IsShowingRouteArrows()) then
				local distance = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
				local dx, dy = (x2 - x1) / distance, (y2 - y1) / distance
				local x, y = (x1 + x2) / 2, (y1 + y2) / 2
				for _, side in ipairs({ ROUTE_ARROW_WIDTH, -ROUTE_ARROW_WIDTH }) do
					DrawLine(map, 1, thickness, x, y, x - dx * ROUTE_ARROW_LENGTH - dy * side, y - dy * ROUTE_ARROW_LENGTH + dx * side)
				end
			end
		end
	end
	DrawMinimapRoute(preview)
end

function RSRoutePreview.ShowMinimap(preview)
	HideLines(RSMapPreview.Show(preview))
	DrawMinimapRoute(preview, true)
end

function RSRoutePreview.Hide(preview)
	HideLines(preview.Map)
	HideLines(preview.Minimap)
	preview.Minimap.Player:Hide()
	RSMapPreview.Hide(preview)
end
