-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSIcons = private.NewLib("RareScannerIcons")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner general libraries
local RSConstants = private.ImportLib("RareScannerConstants")

local texCoordsCache = {}

---============================================================================
-- Atlas with the icons of the entities (columns: icons, rows: styles)
---============================================================================

local function GetTexCoords(column, style)
	local key = style * RSConstants.ICONS_ATLAS_SIZE + column
	if (not texCoordsCache[key]) then
		local cell = RSConstants.ICONS_ATLAS_CELL_SIZE / RSConstants.ICONS_ATLAS_SIZE
		texCoordsCache[key] = { column * cell, (column + 1) * cell, style * cell, (style + 1) * cell }
	end

	return texCoordsCache[key]
end

local function GetIconText(column, style, size)
	local cell = RSConstants.ICONS_ATLAS_CELL_SIZE
	local atlasSize = RSConstants.ICONS_ATLAS_SIZE
	size = size or 18
	return string.format("|T%s:%d:%d:0:0:%d:%d:%d:%d:%d:%d|t", RSConstants.ICONS_ATLAS, size, size, atlasSize, atlasSize, column * cell, (column + 1) * cell, style * cell, (style + 1) * cell)
end

-- Icon of a style, not the one chosen by the player
function RSIcons.GetStyleIcon(column, style)
	return RSConstants.ICONS_ATLAS, GetTexCoords(column, style)
end

function RSIcons.GetNpcIcon(column)
	return RSConstants.ICONS_ATLAS, GetTexCoords(column, RSConfigDB.GetNpcIconStyle())
end

function RSIcons.GetContainerIcon(column)
	return RSConstants.ICONS_ATLAS, GetTexCoords(column, RSConfigDB.GetContainerIconStyle())
end

function RSIcons.GetEventIcon(column)
	return RSConstants.ICONS_ATLAS, GetTexCoords(column, RSConfigDB.GetEventIconStyle())
end

function RSIcons.GetNpcIconText(column, style, size)
	return GetIconText(column, style or RSConfigDB.GetNpcIconStyle(), size)
end

function RSIcons.GetContainerIconText(column, style, size)
	return GetIconText(column, style or RSConfigDB.GetContainerIconStyle(), size)
end

function RSIcons.GetEventIconText(column, style, size)
	return GetIconText(column, style or RSConfigDB.GetEventIconStyle(), size)
end

function RSIcons.SetTexture(texture, POI)
	texture:SetTexture(POI.Texture)
	if (POI.TexCoords) then
		texture:SetTexCoord(unpack(POI.TexCoords))
	else
		texture:SetTexCoord(0, 1, 0, 1)
	end
end
