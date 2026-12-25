-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSScrollList = private.NewLib("RareScannerScrollList")

local SCROLL_STEP = 3

-- GetItems(): elements of the list. CreateRow(row): adds the controls of a row. UpdateRow(row, item): shows an element
function RSScrollList.Create(parent, rowHeight, GetItems, CreateRow, UpdateRow)
	local list = CreateFrame("Frame", nil, parent)
	list.rows = {}
	list.offset = 0
	list.maxOffset = 0

	local function GetNumRows()
		return math.max(math.floor(list:GetHeight() / rowHeight), 1)
	end

	local function GetRow(index)
		if (not list.rows[index]) then
			local row = CreateFrame("Frame", nil, list)
			row:SetHeight(rowHeight)
			row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(index - 1) * rowHeight)
			row:SetPoint("RIGHT", list, "RIGHT", -14, 0)
			row.Background = row:CreateTexture(nil, "BACKGROUND")
			row.Background:SetAllPoints(row)
			row.Background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.06 or 0.02)
			CreateRow(row)
			list.rows[index] = row
		end
		return list.rows[index]
	end

	local function RefreshRows()
		local items, numRows = list.items, GetNumRows()
		for i = 1, math.max(numRows, #list.rows) do
			local row = GetRow(i)
			local item = i <= numRows and items[i + list.offset] or nil
			row:SetShown(item ~= nil)
			if (item) then
				UpdateRow(row, item)
			end
		end
	end

	function list:Refresh()
		self.items = GetItems()
		local numItems, numRows = #self.items, GetNumRows()
		self.maxOffset = math.max(numItems - numRows, 0)
		self.offset = math.min(self.offset, self.maxOffset)
		RefreshRows()

		local hasScroll = self.maxOffset > 0
		self.ScrollBar:SetVisibleExtentPercentage(hasScroll and numRows / numItems or 1)
		self.ScrollBar:SetPanExtentPercentage(hasScroll and SCROLL_STEP / self.maxOffset or 0)
		self.ScrollBar:SetScrollPercentage(hasScroll and self.offset / self.maxOffset or 0, true)
	end

	list.ScrollBar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
	list.ScrollBar:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -2)
	list.ScrollBar:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", 0, 2)
	list.ScrollBar:SetHideIfUnscrollable(true)
	list.ScrollBar:RegisterCallback(BaseScrollBoxEvents.OnScroll, function(_, percentage)
		local offset = math.floor(percentage * list.maxOffset + 0.5)
		if (offset ~= list.offset) then
			list.offset = offset
			RefreshRows()
		end
	end, list)
	return list
end
