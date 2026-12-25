-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local AceGUI = _G.LibStub("AceGUI-3.0")

local CHECK_SIZE = 24
local TEXT_MARGIN = 6

local function UpdateHeight(widget)
	local text = widget.text
	text:SetWidth((widget.frame.width or widget.frame:GetWidth()) - CHECK_SIZE)
	text:SetHeight(0)
	widget:SetHeight(math.max(CHECK_SIZE, text:GetStringHeight() + TEXT_MARGIN))
end

-- The check box of AceGUI, but the text uses more lines if it doesn't fit
AceGUI:RegisterWidgetType("RSSettingsCheckBox", function()
	local widget = AceGUI.WidgetRegistry["CheckBox"]()
	widget.type = "RSSettingsCheckBox"
	widget.checkbg:ClearAllPoints()
	widget.checkbg:SetPoint("LEFT")
	widget.text:SetWordWrap(true)

	local SetLabel = widget.SetLabel
	widget.SetLabel = function(self, label)
		SetLabel(self, label)
		UpdateHeight(self)
	end
	widget.OnWidthSet = UpdateHeight
	return widget
end, 1)
