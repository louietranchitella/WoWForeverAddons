-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- RareScanner other addons integration services
local RSWaypoints = private.ImportLib("RareScannerWaypoints")
local RSButtonHandler = private.ImportLib("RareScannerButtonHandler")

-- Navigation cache
local navigationCache = {}
local currentIndex = 1

RSNavigationMixin = { };

function RSNavigationMixin:OnLoad()
-- Nothing to do
end

function RSNavigationMixin:OnNextEnter()
	self.ShowAnim:Play();
	self:GetParent():ShowTooltip(AL["NAVIGATION_SHOW_NEXT"])
end

function RSNavigationMixin:OnNextLeave()
	self.ShowAnim:Stop();
	self:GetParent().Tooltip:Hide()
end

function RSNavigationMixin:OnPreviousEnter()
	self.ShowAnim:Play();
	self:GetParent():ShowTooltip(AL["NAVIGATION_SHOW_PREVIOUS"])
end

function RSNavigationMixin:OnPreviousLeave()
	self.ShowAnim:Stop();
	self:GetParent().Tooltip:Hide()
end

function RSNavigationMixin:EnableNextButton()
	if (#navigationCache > currentIndex) then
		return true
	end

	return false
end

function RSNavigationMixin:EnablePreviousButton()
	if (currentIndex > 1) then
		return true
	end

	return false
end

function RSNavigationMixin:GetPosition()
	return currentIndex, #navigationCache
end

function RSNavigationMixin:AddNext(mapID, x, y, name, atlasName, objectGUID)
	-- Skip if already in the pool in the last position (the wanted alerts don't count)
	local lastIndex
	for index = #navigationCache, 1, -1 do
		if (not navigationCache[index].wantedOffer) then
			lastIndex = index
			break
		end
	end
	local lastVignetteInfo = lastIndex and navigationCache[lastIndex]

	local vignetteInfo = {}
	vignetteInfo.mapID = mapID
	vignetteInfo.x = x
	vignetteInfo.y = y
	vignetteInfo.name = name
	vignetteInfo.atlasName = atlasName
	vignetteInfo.objectGUID = objectGUID

	local entryIndex = lastIndex
	if (not lastVignetteInfo or lastVignetteInfo.objectGUID ~= objectGUID) then
		table.insert(navigationCache, vignetteInfo)
		entryIndex = #navigationCache
	end

	self.ShowAnim:Play();

	-- If its not locking (or the button is hidden) then we have to move the index to this entity, because it will be the one displayed
	if (not private.db.display.navigationLockEntity or not self:GetParent():IsShown()) then
		currentIndex = entryIndex

		-- Refresh waypoint
		RSWaypoints.AddAutomaticWaypoint(mapID, x, y, name)
	-- If the navigation cache only contains one item, adds waypoint
	elseif (#navigationCache == 1) then
		RSWaypoints.AddAutomaticWaypoint(mapID, x, y, name)
	end
end

-- Wanted alerts: they are entries of the list with their own life time
function RSNavigationMixin:AddWanted(offer)
	table.insert(navigationCache, { wantedOffer = offer })
	self.ShowAnim:Play();
end

function RSNavigationMixin:SelectWanted(offer)
	for index, entry in ipairs(navigationCache) do
		if (entry.wantedOffer == offer) then
			currentIndex = index
			return
		end
	end
end

function RSNavigationMixin:RemoveWanted(offer)
	for index, entry in ipairs(navigationCache) do
		if (entry.wantedOffer == offer) then
			table.remove(navigationCache, index)
			if (index < currentIndex) then
				currentIndex = currentIndex - 1
			end
			break
		end
	end

	currentIndex = math.max(1, math.min(currentIndex, #navigationCache))
end

function RSNavigationMixin:OnNextMouseDown(button)
	if (not InCombatLockdown()) then
		if (self:NavigateTest(1)) then
			return
		end
		currentIndex = currentIndex + 1
		self:Navigate()
	end
end

function RSNavigationMixin:OnPreviousMouseDown(button)
	if (not InCombatLockdown()) then
		if (self:NavigateTest(-1)) then
			return
		end
		currentIndex = currentIndex - 1
		self:Navigate()
	end
end

-- From a test it goes to the real alerts. Without them only the counter changes
function RSNavigationMixin:NavigateTest(direction)
	local button = self:GetParent()
	if (not button.testIndex) then
		return false
	end

	if (not self:Navigate()) then
		button.testIndex = button.testIndex + direction
		button:UpdateNavigationArrows()
	end
	return true
end

-- Returns false if there is nothing to show
function RSNavigationMixin:Navigate()
	local vignetteInfo = navigationCache[currentIndex];
	if (not vignetteInfo) then
		return false
	end

	-- The button looks and works different with a wanted alert
	if (vignetteInfo.wantedOffer) then
		self:GetParent():ShowWantedOffer(vignetteInfo.wantedOffer)
		return true
	end

	-- Refresh button
	RSButtonHandler.AddAlert(self:GetParent(), vignetteInfo, true)

	-- Adds waypoint
	RSWaypoints.AddAutomaticWaypoint(vignetteInfo.mapID, vignetteInfo.x, vignetteInfo.y, vignetteInfo.name)
	return true
end

function RSNavigationMixin:Reset()
	-- The wanted alerts expire by themselves
	local wantedEntries = {}
	for _, entry in ipairs(navigationCache) do
		if (entry.wantedOffer) then
			table.insert(wantedEntries, entry)
		end
	end

	navigationCache = wantedEntries
	currentIndex = 1
	self:Hide()
end
