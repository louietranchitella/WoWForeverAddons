-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSOptionsPanel = private.NewLib("RareScannerOptionsPanel")

-- RareScanner internal libraries
local RSOptionsColumn = private.ImportLib("RareScannerOptionsColumn")

local MARGIN = 10
local SCROLL_BAR_WIDTH = 14

-- Panel with options and its own scroll, to edit something that was selected in the preview
function RSOptionsPanel.Create(parent, appName, GetArgs)
	local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	panel:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	panel:SetBackdropColor(0.03, 0.03, 0.04, 0.95)
	panel:SetBackdropBorderColor(0.3, 0.3, 0.32, 1)
	panel:EnableMouse(true)

	panel.Scroll = CreateFrame("ScrollFrame", nil, panel)
	panel.Scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", MARGIN, -MARGIN)
	panel.Scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN - SCROLL_BAR_WIDTH, MARGIN)
	panel.Scroll.Content = CreateFrame("Frame", nil, panel.Scroll)
	panel.Scroll.Content:SetSize(1, 1)
	panel.Scroll:SetScrollChild(panel.Scroll.Content)
	panel.ScrollBar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
	panel.ScrollBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -MARGIN + 2, -MARGIN)
	panel.ScrollBar:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN + 2, MARGIN)
	ScrollUtil.InitScrollFrameWithScrollBar(panel.Scroll, panel.ScrollBar)
	panel.ScrollBar:SetHideIfUnscrollable(true)
	panel.Scroll:HookScript("OnScrollRangeChanged", function(scroll, _, range)
		if (scroll:GetVerticalScroll() > range) then
			scroll:SetVerticalScroll(range)
		end
	end)

	function panel:Refresh()
		local width = self:GetWidth() - MARGIN * 2 - SCROLL_BAR_WIDTH
		if (width <= 0) then
			return
		end
		if (not self.column) then
			self.column = RSOptionsColumn.Create(self.Scroll.Content, self:GetFrameStrata(), appName, GetArgs, function()
				self.Scroll.Content:SetHeight(math.max(self.column.frame:GetHeight(), 1))
			end)
			self.column.frame:SetPoint("TOPLEFT", self.Scroll.Content, "TOPLEFT", 0, 0)
			self.column.frame:Show()
		end
		self.Scroll.Content:SetWidth(width)
		self.column:SetWidth(width)
		RSOptionsColumn.Refresh(self.column)
	end
	return panel
end
