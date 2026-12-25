-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSButtonStyleDB = private.NewLib("RareScannerButtonStyleDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")

---============================================================================
-- Style of the main button (profile). These values are also options of the profile: the scale, the visibility of the
-- arrows and the loot, and the number of items
---============================================================================

function RSButtonStyleDB.GetActiveStyle()
	if (not private.db) then
		return RSButtonStyles.GetDefaultStyle()
	end

	local display = private.db.display
	local style = display.buttonStyle and RSButtonStyles.Sanitize(display.buttonStyle) or RSButtonStyles.GetDefaultStyle()
	style.scale = display.scale or style.scale
	if (display.enableNavigation ~= nil) then
		style.arrows.show = display.enableNavigation
	end
	if (private.db.loot.displayLoot ~= nil) then
		style.loot.show = private.db.loot.displayLoot
	end
	style.loot.perRow = private.db.loot.numItemsPerRow or style.loot.perRow
	style.loot.max = private.db.loot.numItems or style.loot.max
	return style
end

function RSButtonStyleDB.SetActiveStyle(style)
	local activeStyle = RSButtonStyles.Sanitize(style)
	private.db.display.buttonStyle = activeStyle
	private.db.display.scale = activeStyle.scale
	private.db.display.enableNavigation = activeStyle.arrows.show
	private.db.loot.displayLoot = activeStyle.loot.show
	private.db.loot.numItemsPerRow = activeStyle.loot.perRow
	private.db.loot.numItems = activeStyle.loot.max
end

---============================================================================
-- Styles saved by the player (account)
---============================================================================

local function GetSavedStylesTable()
	if (not private.dbglobal.button_styles) then
		private.dbglobal.button_styles = {}
	end

	return private.dbglobal.button_styles
end

function RSButtonStyleDB.GetSavedStyleNames()
	local names = {}
	for name, _ in pairs(GetSavedStylesTable()) do
		tinsert(names, name)
	end
	table.sort(names)
	return names
end

function RSButtonStyleDB.GetSavedStyle(name)
	local style = name and GetSavedStylesTable()[name]
	if (not style) then
		return
	end

	return RSButtonStyles.Sanitize(style)
end

function RSButtonStyleDB.ExistsSavedStyle(name)
	return name and GetSavedStylesTable()[name] ~= nil
end

function RSButtonStyleDB.SaveStyle(style)
	local styles = GetSavedStylesTable()
	local saved = RSButtonStyles.Sanitize(style)
	if (not styles[saved.name] and #RSButtonStyleDB.GetSavedStyleNames() >= RSConstants.BUTTON_STYLE_MAX_SAVED) then
		return false
	end

	styles[saved.name] = saved
	return true
end

function RSButtonStyleDB.DeleteSavedStyle(name)
	GetSavedStylesTable()[name] = nil
end
