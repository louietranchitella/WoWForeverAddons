-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSOverlayZone = private.NewLib("RareScannerOverlayZone")

-- RareScanner libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSWorldMap = private.ImportLib("RareScannerWorldMap")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- Contour of a grid square. Corners inside: 8 top-left, 4 top-right, 2 bottom-right, 1 bottom-left
-- Edges: 0 top, 1 right, 2 bottom, 3 left
local CONTOUR_CASES = {
	[1] = { { 3, 2 } }, [2] = { { 2, 1 } }, [3] = { { 3, 1 } }, [4] = { { 0, 1 } },
	[5] = { { 3, 0 }, { 2, 1 } }, [6] = { { 0, 2 } }, [7] = { { 3, 0 } }, [8] = { { 3, 0 } },
	[9] = { { 0, 2 } }, [10] = { { 0, 1 }, { 3, 2 } }, [11] = { { 0, 1 } }, [12] = { { 3, 1 } },
	[13] = { { 2, 1 } }, [14] = { { 3, 2 } },
}

local zones = setmetatable({}, { __mode = "k" })

---============================================================================
-- Spots in map widths, so the distances are the same in both axis
---============================================================================

local function GetSpots(overlay, aspect)
	local spots = {}
	for _, coordinates in ipairs(overlay) do
		local x, y = strsplit("-", coordinates)
		tinsert(spots, { RSUtils.FixCoord(x), RSUtils.FixCoord(y) * aspect })
	end
	return spots
end

-- Groups of spots joined by distances shorter than the join distance
local function GetClusters(spots)
	local joinDistance = RSConstants.OVERLAY_ZONE_JOIN_DISTANCE
	local clusterOf = {}
	local clusters = {}
	for i, spot in ipairs(spots) do
		if (not clusterOf[i]) then
			local cluster = { spot }
			clusterOf[i] = cluster
			local pending = { i }
			while (#pending > 0) do
				local current = spots[tremove(pending)]
				for j, other in ipairs(spots) do
					if (not clusterOf[j] and (other[1] - current[1]) ^ 2 + (other[2] - current[2]) ^ 2 < joinDistance ^ 2) then
						clusterOf[j] = cluster
						tinsert(cluster, other)
						tinsert(pending, j)
					end
				end
			end
			tinsert(clusters, cluster)
		end
	end
	return clusters
end

---============================================================================
-- Value of every cell of the grid: positive inside the zone, negative outside.
-- In every cluster the spots are joined and the border is OVERLAY_ZONE_PADDING
-- away from the outer spots (dilation and erosion)
---============================================================================

-- Radius that joins two spots at the join distance after the erosion
local function GetDilationRadius()
	local padding = RSConstants.OVERLAY_ZONE_PADDING
	local halfJoin = RSConstants.OVERLAY_ZONE_JOIN_DISTANCE / 2
	return (halfJoin * halfJoin + padding * padding) / (2 * padding)
end

local function AddCircle(grid, spot, radius)
	local cell = grid.cell
	local reach = math.ceil(radius / cell) + 1
	local col = math.floor((spot[1] - grid.minX) / cell + 0.5)
	local row = math.floor((spot[2] - grid.minY) / cell + 0.5)
	for r = row - reach, row + reach do
		for c = col - reach, col + reach do
			local i = r * grid.cols + c + 1
			local distance = math.sqrt((grid.minX + c * cell - spot[1]) ^ 2 + (grid.minY + r * cell - spot[2]) ^ 2)
			grid.values[i] = math.max(grid.values[i], radius - distance)
		end
	end
end

local function AddCluster(grid, cluster)
	local cell = grid.cell
	local radius = GetDilationRadius()
	local reach = math.ceil(radius / cell) + 2

	-- Part of the grid around the cluster
	local minCol, minRow, maxCol, maxRow = math.huge, math.huge, -math.huge, -math.huge
	for _, spot in ipairs(cluster) do
		local col = math.floor((spot[1] - grid.minX) / cell + 0.5)
		local row = math.floor((spot[2] - grid.minY) / cell + 0.5)
		minCol, maxCol = math.min(minCol, col), math.max(maxCol, col)
		minRow, maxRow = math.min(minRow, row), math.max(maxRow, row)
	end
	minCol, minRow, maxCol, maxRow = minCol - reach, minRow - reach, maxCol + reach, maxRow + reach
	local cols = maxCol - minCol + 1
	local rows = maxRow - minRow + 1

	-- Dilation: cells closer than the radius to any spot
	local values = {}
	for i = 1, cols * rows do
		values[i] = 0
	end
	for _, spot in ipairs(cluster) do
		local col = math.floor((spot[1] - grid.minX) / cell + 0.5) - minCol
		local row = math.floor((spot[2] - grid.minY) / cell + 0.5) - minRow
		for r = row - reach + 2, row + reach - 2 do
			local dy = grid.minY + (r + minRow) * cell - spot[2]
			for c = col - reach + 2, col + reach - 2 do
				local dx = grid.minX + (c + minCol) * cell - spot[1]
				if (dx * dx + dy * dy <= radius * radius) then
					values[r * cols + c + 1] = math.huge
				end
			end
		end
	end

	-- Distance in cells to the nearest cell outside (chamfer, two passes)
	local diagonal = math.sqrt(2)
	for r = 1, rows - 2 do
		for c = 1, cols - 2 do
			local i = r * cols + c + 1
			if (values[i] > 0) then
				local d = math.min(values[i], values[i - 1] + 1, values[i - cols] + 1)
				values[i] = math.min(d, values[i - cols - 1] + diagonal, values[i - cols + 1] + diagonal)
			end
		end
	end
	for r = rows - 2, 1, -1 do
		for c = cols - 2, 1, -1 do
			local i = r * cols + c + 1
			if (values[i] > 0) then
				local d = math.min(values[i], values[i + 1] + 1, values[i + cols] + 1)
				values[i] = math.min(d, values[i + cols + 1] + diagonal, values[i + cols - 1] + diagonal)
			end
		end
	end

	-- Erosion, joined with the other clusters
	local padding = RSConstants.OVERLAY_ZONE_PADDING
	local erosion = radius - padding
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local i = (r + minRow) * grid.cols + (c + minCol) + 1
			grid.values[i] = math.max(grid.values[i], (values[r * cols + c + 1] - 0.5) * cell - erosion)
		end
	end

	-- Exact circles around the spots (the chamfer distance makes octagons)
	for _, spot in ipairs(cluster) do
		AddCircle(grid, spot, padding)
	end
end

-- With separated spots every spot is a circle, without joining it to the others
local function GetGrid(spots, separated)
	local cell = RSConstants.OVERLAY_ZONE_CELL
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, spot in ipairs(spots) do
		minX, maxX = math.min(minX, spot[1]), math.max(maxX, spot[1])
		minY, maxY = math.min(minY, spot[2]), math.max(maxY, spot[2])
	end

	local margin = GetDilationRadius() + 4 * cell
	local grid = { minX = minX - margin, minY = minY - margin, cell = cell, values = {} }
	grid.cols = math.ceil((maxX - minX + 2 * margin) / cell) + 1
	grid.rows = math.ceil((maxY - minY + 2 * margin) / cell) + 1
	-- Far from the zone (out of the glow)
	for i = 1, grid.cols * grid.rows do
		grid.values[i] = -1
	end

	if (separated) then
		for _, spot in ipairs(spots) do
			AddCircle(grid, spot, RSConstants.OVERLAY_ZONE_SPOT_RADIUS)
		end
	else
		for _, cluster in ipairs(GetClusters(spots)) do
			AddCluster(grid, cluster)
		end
	end
	return grid
end

---============================================================================
-- Fill of the zone. The rows of the grid are split in runs (the parts inside
-- of the zone), and the runs of consecutive rows that follow a straight line
-- are joined in trapezoids { yTop, xTopLeft, xTopRight, yBottom, xBottomLeft,
-- xBottomRight }. They don't overlap, so the alpha is the same everywhere
---============================================================================

-- Runs of every row { x1, x2 }
local function GetRuns(grid)
	local rows = {}
	local cols, cell, values = grid.cols, grid.cell, grid.values
	for r = 0, grid.rows - 1 do
		local runs = {}
		local startX
		for c = 0, cols - 2 do
			local v1, v2 = values[r * cols + c + 1], values[r * cols + c + 2]
			if ((v1 > 0) ~= (v2 > 0)) then
				local x = grid.minX + (c + v1 / (v1 - v2)) * cell
				if (v2 > 0) then
					startX = x
				else
					tinsert(runs, { startX, x })
				end
			end
		end
		rows[r] = runs
	end
	return rows
end

local function Overlaps(run1, run2)
	return run1[1] < run2[2] and run2[1] < run1[2]
end

-- Only overlapping run in the other row
local function GetSingleOverlap(run, otherRuns)
	local found
	for _, other in ipairs(otherRuns) do
		if (Overlaps(run, other)) then
			if (found) then
				return nil
			end
			found = other
		end
	end
	return found
end

-- Chains of runs, one per row, that only overlap each other
local function GetChains(rows, numRows)
	local chains = {}
	local chainOf = {}
	for r = 0, numRows - 1 do
		for _, run in ipairs(rows[r]) do
			local above = r > 0 and GetSingleOverlap(run, rows[r - 1])
			local chain = above and GetSingleOverlap(above, rows[r]) == run and chainOf[above]
			if (chain) then
				tinsert(chain.runs, run)
			else
				chain = { firstRow = r, runs = { run } }
				tinsert(chains, chain)
			end
			chainOf[run] = chain
		end
	end
	return chains
end

local function GetFill(grid, rows, aspect)
	local fill = {}
	local cell = grid.cell
	local tolerance = cell * 0.25

	-- The runs between both runs are close to the line that joins them
	local function IsStraight(runs, from, to)
		for k = from + 1, to - 1 do
			local t = (k - from) / (to - from)
			for side = 1, 2 do
				local expected = runs[from][side] + t * (runs[to][side] - runs[from][side])
				if (math.abs(runs[k][side] - expected) > tolerance) then
					return false
				end
			end
		end
		return true
	end

	for _, chain in ipairs(GetChains(rows, grid.rows)) do
		local runs = chain.runs
		local function GetY(index)
			return (grid.minY + (chain.firstRow + index - 1) * cell) / aspect
		end
		local halfCell = cell / 2 / aspect

		if (#runs == 1) then
			local y = GetY(1)
			tinsert(fill, { y - halfCell, runs[1][1], runs[1][2], y + halfCell, runs[1][1], runs[1][2] })
		else
			local anchor = 1
			for i = 2, #runs do
				if (i == #runs or not IsStraight(runs, anchor, i + 1)) then
					local top, bottom = runs[anchor], runs[i]
					local yTop, yBottom = GetY(anchor), GetY(i)
					local xTL, xTR, xBL, xBR = top[1], top[2], bottom[1], bottom[2]

					-- The first and the last rows cover half cell more, following the slope
					local slope = 0.5 / (i - anchor)
					if (anchor == 1) then
						xTL, xTR, yTop = xTL - (xBL - xTL) * slope, xTR - (xBR - xTR) * slope, yTop - halfCell
					end
					if (i == #runs) then
						xBL, xBR, yBottom = xBL + (xBL - top[1]) * slope, xBR + (xBR - top[2]) * slope, yBottom + halfCell
					end
					tinsert(fill, { yTop, xTL, xTR, yBottom, xBL, xBR })
					anchor = i
				end
			end
		end
	end
	return fill
end

---============================================================================
-- Border of the zone (marching squares). The pieces are chained in closed
-- lines and simplified, so there are few joints between the lines
---============================================================================

-- Identifier of the edge of the grid crossed by the border, shared by the two squares of the edge
local function GetEdgeId(r, c, edge, cols)
	if (edge == 0) then
		return 2 * (r * cols + c)
	elseif (edge == 1) then
		return 2 * (r * cols + c + 1) + 1
	elseif (edge == 2) then
		return 2 * ((r + 1) * cols + c)
	else
		return 2 * (r * cols + c) + 1
	end
end

-- Keeps only the points where the line changes its direction
local function GetSimplifiedLine(line, tolerance)
	local function IsStraight(from, to)
		local x1, y1, x2, y2 = line[from][1], line[from][2], line[to][1], line[to][2]
		local length = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		if (length == 0) then
			return false
		end
		for k = from + 1, to - 1 do
			local distance = math.abs((x2 - x1) * (y1 - line[k][2]) - (x1 - line[k][1]) * (y2 - y1)) / length
			if (distance > tolerance) then
				return false
			end
		end
		return true
	end

	local simplified = { line[1] }
	local anchor = 1
	for i = 3, #line do
		if (not IsStraight(anchor, i)) then
			tinsert(simplified, line[i - 1])
			anchor = i - 1
		end
	end
	tinsert(simplified, line[#line])
	return simplified
end

-- Closed lines of the border in grid coordinates (the last point is the first one)
local function GetBorderLines(grid)
	local cols, cell, values = grid.cols, grid.cell, grid.values
	local points = {}
	local links = {}

	local function AddPoint(r, c, edge)
		local id = GetEdgeId(r, c, edge, cols)
		if (not points[id]) then
			local tl, tr = values[r * cols + c + 1], values[r * cols + c + 2]
			local bl, br = values[(r + 1) * cols + c + 1], values[(r + 1) * cols + c + 2]
			local x, y = grid.minX + c * cell, grid.minY + r * cell
			if (edge == 0) then
				x = x + tl / (tl - tr) * cell
			elseif (edge == 1) then
				x, y = x + cell, y + tr / (tr - br) * cell
			elseif (edge == 2) then
				x, y = x + bl / (bl - br) * cell, y + cell
			else
				y = y + tl / (tl - bl) * cell
			end
			points[id] = { x, y }
			links[id] = {}
		end
		return id
	end

	for r = 0, grid.rows - 2 do
		for c = 0, cols - 2 do
			local case = (values[r * cols + c + 1] > 0 and 8 or 0) + (values[r * cols + c + 2] > 0 and 4 or 0)
				+ (values[(r + 1) * cols + c + 2] > 0 and 2 or 0) + (values[(r + 1) * cols + c + 1] > 0 and 1 or 0)
			for _, edges in ipairs(CONTOUR_CASES[case] or {}) do
				local id1, id2 = AddPoint(r, c, edges[1]), AddPoint(r, c, edges[2])
				tinsert(links[id1], id2)
				tinsert(links[id2], id1)
			end
		end
	end

	-- Every point has two links, so the border is made of closed lines
	local lines = {}
	local visited = {}
	for id in pairs(points) do
		if (not visited[id]) then
			local line = {}
			local previous, current = nil, id
			while (current and not visited[current]) do
				visited[current] = true
				tinsert(line, points[current])
				local nextId = links[current][1] ~= previous and links[current][1] or links[current][2]
				previous, current = current, nextId
			end
			tinsert(line, points[id])
			if (#line > 3) then
				tinsert(lines, GetSimplifiedLine(line, cell * 0.1))
			end
		end
	end
	return lines
end

local function GetValue(grid, x, y)
	local col = math.floor((x - grid.minX) / grid.cell + 0.5)
	local row = math.floor((y - grid.minY) / grid.cell + 0.5)
	if (col < 0 or row < 0 or col >= grid.cols or row >= grid.rows) then
		return -1
	end
	return grid.values[row * grid.cols + col + 1]
end

-- Direction to the outside of the zone of every point of a closed line { x, y, length }: the
-- miter of both segments, where the corners of the quads of both segments meet. The length
-- is the distance to move for each unit of width (limited in the sharp corners)
local function GetMiters(grid, line)
	local numPoints = #line - 1

	-- Normal of every segment
	local normals = {}
	for i = 1, numPoints do
		local dx, dy = line[i + 1][1] - line[i][1], line[i + 1][2] - line[i][2]
		local length = math.max(math.sqrt(dx * dx + dy * dy), 1e-9)
		normals[i] = { -dy / length, dx / length }
	end

	-- The normals point outside of the zone or inside (the same for the whole line). Checked in the longest segment
	local longest = 1
	for i = 2, numPoints do
		if ((line[i + 1][1] - line[i][1]) ^ 2 + (line[i + 1][2] - line[i][2]) ^ 2 > (line[longest + 1][1] - line[longest][1]) ^ 2 + (line[longest + 1][2] - line[longest][2]) ^ 2) then
			longest = i
		end
	end
	local mx = (line[longest][1] + line[longest + 1][1]) / 2 + normals[longest][1] * grid.cell * 1.5
	local my = (line[longest][2] + line[longest + 1][2]) / 2 + normals[longest][2] * grid.cell * 1.5
	local side = GetValue(grid, mx, my) < 0 and 1 or -1

	local miters = {}
	for i = 1, numPoints do
		local previous, current = normals[i == 1 and numPoints or i - 1], normals[i]
		local nx, ny = (previous[1] + current[1]) * side, (previous[2] + current[2]) * side
		local length = math.sqrt(nx * nx + ny * ny)
		if (length < 1e-6) then
			nx, ny, length = current[1] * side, current[2] * side, 1
		end
		nx, ny = nx / length, ny / length
		miters[i] = { nx, ny, 1 / math.max(nx * current[1] * side + ny * current[2] * side, 0.5) }
	end
	miters[numPoints + 1] = miters[1]
	return miters
end

-- Glow outside of the border: one quad per segment { x1, y1, x2, y2, x3, y3, x4, y4 } with
-- the border (1, 2) and the outer side (3, 4). The quads of a line share their corners
local function GetGlow(lines, miters, aspect)
	local glow = {}
	local width = RSConstants.OVERLAY_ZONE_GLOW_WIDTH
	for l, line in ipairs(lines) do
		local corners = {}
		for i, miter in ipairs(miters[l]) do
			corners[i] = { line[i][1] + miter[1] * miter[3] * width, line[i][2] + miter[2] * miter[3] * width }
		end
		for i = 1, #line - 1 do
			tinsert(glow, { line[i][1], line[i][2] / aspect, line[i + 1][1], line[i + 1][2] / aspect,
				corners[i + 1][1], corners[i + 1][2] / aspect, corners[i][1], corners[i][2] / aspect })
		end
	end
	return glow
end

-- Points of the border { x, y, miterX, miterY, miterLength } for the world map, where the border is drawn
-- with quads that share their corners. Its width is in pixels, so the corners are calculated when drawing
local function GetBorderPoints(lines, miters, aspect)
	local borderLines = {}
	for l, line in ipairs(lines) do
		local points = {}
		for i, miter in ipairs(miters[l]) do
			points[i] = { line[i][1], line[i][2] / aspect, miter[1], miter[2], miter[3] }
		end
		tinsert(borderLines, points)
	end
	return borderLines
end

---============================================================================
-- Zone of an overlay in map coordinates (0-1), cached per overlay.
-- The aspect is the one of the world map, so the zones are round there
---============================================================================

local function GetMapAspect()
	local mapFrame = RSWorldMap:GetMapFrame()
	return mapFrame:GetWidth() > 0 and mapFrame:GetHeight() / mapFrame:GetWidth() or 2 / 3
end

-- The spots of the containers are separated, because they appear exactly in them
function RSOverlayZone.GetZone(overlay, aspect, separated)
	aspect = aspect or GetMapAspect()
	separated = separated or false
	local zone = zones[overlay]
	if (not zone or zone.aspect ~= aspect or zone.separated ~= separated) then
		local grid = GetGrid(GetSpots(overlay, aspect), separated)
		local lines = GetBorderLines(grid)
		local miters = {}
		for l, line in ipairs(lines) do
			miters[l] = GetMiters(grid, line)
		end
		-- The grid is not kept (it is big), the runs of its rows are enough to know if a point is inside
		local rows = GetRuns(grid)
		zone = { aspect = aspect, separated = separated, fill = GetFill(grid, rows, aspect), glow = GetGlow(lines, miters, aspect),
			borderLines = GetBorderPoints(lines, miters, aspect), rows = rows, numRows = grid.rows, minY = grid.minY, cell = grid.cell }
		zone.numBorderQuads = #zone.glow
		zone.left = grid.minX
		zone.top = grid.minY / aspect
		zone.right = grid.minX + (grid.cols - 1) * grid.cell
		zone.bottom = (grid.minY + (grid.rows - 1) * grid.cell) / aspect
		zones[overlay] = zone
	end
	return zone
end

function RSOverlayZone.IsInside(zone, x, y)
	local row = math.floor((y * zone.aspect - zone.minY) / zone.cell + 0.5)
	if (row < 0 or row >= zone.numRows) then
		return false
	end

	for _, run in ipairs(zone.rows[row]) do
		if (x >= run[1] and x <= run[2]) then
			return true
		end
	end
	return false
end

---============================================================================
-- Drawing, in pixels from a point of a frame (y up)
---============================================================================

-- Texture deformed into a quad. The texture is placed in the box of the quad and its corners moved
function RSOverlayZone.SetQuadPoints(texture, frame, point, upperLeftX, upperLeftY, lowerLeftX, lowerLeftY, upperRightX, upperRightY, lowerRightX, lowerRightY)
	local left = math.min(upperLeftX, lowerLeftX, upperRightX, lowerRightX)
	local right = math.max(upperLeftX, lowerLeftX, upperRightX, lowerRightX)
	local bottom = math.min(upperLeftY, lowerLeftY, upperRightY, lowerRightY)
	local top = math.max(upperLeftY, lowerLeftY, upperRightY, lowerRightY)
	texture:SetPoint("TOPLEFT", frame, point, left, top)
	texture:SetSize(math.max(right - left, 0.01), math.max(top - bottom, 0.01))
	texture:SetVertexOffset(UPPER_LEFT_VERTEX, upperLeftX - left, upperLeftY - top)
	texture:SetVertexOffset(LOWER_LEFT_VERTEX, lowerLeftX - left, lowerLeftY - bottom)
	texture:SetVertexOffset(UPPER_RIGHT_VERTEX, upperRightX - right, upperRightY - top)
	texture:SetVertexOffset(LOWER_RIGHT_VERTEX, lowerRightX - right, lowerRightY - bottom)
end

---============================================================================
-- Drawing of a zone in a frame. Its textures are kept in regions { fill = {}, glow = {}, border = {} },
-- and getX and getY convert the coordinates of the map (0-1) to pixels from the top left corner of the frame
---============================================================================

local function ShowTextures(frame, textures, count, subLevel)
	for i = 1, count do
		if (not textures[i]) then
			textures[i] = frame:CreateTexture(nil, "ARTWORK", nil, subLevel)
			textures[i]:SetColorTexture(1, 1, 1)
		end
		textures[i]:Show()
	end
	for i = count + 1, #textures do
		textures[i]:Hide()
	end
end

-- Shows the textures of the zone with its colour. Without border if the player chose a width of 0
function RSOverlayZone.ShowZone(frame, regions, zone, r, g, b)
	ShowTextures(frame, regions.fill, #zone.fill, 0)
	for i = 1, #zone.fill do
		regions.fill[i]:SetVertexColor(r, g, b, RSConstants.OVERLAY_ZONE_FILL_ALPHA)
	end

	-- Glow outside of the border, from the colour of the zone to transparent
	ShowTextures(frame, regions.glow, #zone.glow, 1)
	for i = 1, #zone.glow do
		regions.glow[i]:SetGradient("HORIZONTAL", CreateColor(r, g, b, RSConstants.OVERLAY_ZONE_GLOW_ALPHA), CreateColor(r, g, b, 0))
	end

	regions.numBorders = RSConfigDB.GetWorldMapOverlayBorderThickness() > 0 and zone.numBorderQuads or 0
	ShowTextures(frame, regions.border, regions.numBorders, 2)
	for i = 1, regions.numBorders do
		regions.border[i]:SetVertexColor(r, g, b, RSConstants.OVERLAY_ZONE_BORDER_ALPHA)
	end
end

function RSOverlayZone.HideZone(regions)
	for _, textures in pairs(regions) do
		if (type(textures) == "table") then
			for _, texture in ipairs(textures) do
				texture:Hide()
			end
		end
	end
	regions.numBorders = 0
end

-- Places the fill and the glow
function RSOverlayZone.PlaceZone(frame, regions, zone, getX, getY)
	for i, quad in ipairs(zone.fill) do
		RSOverlayZone.SetQuadPoints(regions.fill[i], frame, "TOPLEFT", getX(quad[2]), getY(quad[1]), getX(quad[5]), getY(quad[4]), getX(quad[3]), getY(quad[1]), getX(quad[6]), getY(quad[4]))
	end

	for i, quad in ipairs(zone.glow) do
		RSOverlayZone.SetQuadPoints(regions.glow[i], frame, "TOPLEFT", getX(quad[1]), getY(quad[2]), getX(quad[3]), getY(quad[4]), getX(quad[7]), getY(quad[8]), getX(quad[5]), getY(quad[6]))
	end
end

-- Places the border with quads that share their corners, half of the width (pixels) to each side of the line
function RSOverlayZone.PlaceBorder(frame, regions, zone, getX, getY, thickness)
	if (regions.numBorders == 0) then
		return
	end

	local index = 0
	for _, points in ipairs(zone.borderLines) do
		local innerX, innerY, outerX, outerY
		for i, point in ipairs(points) do
			local x, y = getX(point[1]), getY(point[2])
			local dx, dy = point[3] * point[5] * thickness / 2, -point[4] * point[5] * thickness / 2
			if (i > 1) then
				index = index + 1
				RSOverlayZone.SetQuadPoints(regions.border[index], frame, "TOPLEFT", innerX, innerY, x - dx, y - dy, outerX, outerY, x + dx, y + dy)
			end
			innerX, innerY, outerX, outerY = x - dx, y - dy, x + dx, y + dy
		end
	end
end
