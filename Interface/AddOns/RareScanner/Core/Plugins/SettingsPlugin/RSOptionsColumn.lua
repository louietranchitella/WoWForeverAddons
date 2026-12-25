-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AceGUI = LibStub("AceGUI-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

local RSOptionsColumn = private.NewLib("RareScannerOptionsColumn")

-- Options of AceConfig inside of a frame. GetArgs(): the options. onHeightChanged(): called when they have a new height
function RSOptionsColumn.Create(parent, strata, appName, GetArgs, onHeightChanged)
	-- AceConfigDialog doesn't add its own scroll to a SimpleGroup
	local column = AceGUI:Create("SimpleGroup")
	column.appName = appName
	column.frame:SetParent(parent)
	column.frame:SetFrameStrata(strata)
	-- Only one layout when the options are opened again (AceConfigDialog resumes it), so the scroll doesn't move
	column.ReleaseChildren = function()
		column.base.ReleaseChildren(column)
		column:PauseLayout()
	end
	column.LayoutFinished = function(_, _, height)
		column:SetHeight(height or 0)
		onHeightChanged()
	end
	LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable(appName, function()
		return { type = "group", name = "", args = GetArgs() }
	end)
	return column
end

function RSOptionsColumn.Refresh(column)
	AceConfigDialog:Open(column.appName, column)
end
