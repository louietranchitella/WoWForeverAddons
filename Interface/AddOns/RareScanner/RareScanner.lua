-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local LibStub = _G.LibStub
local RareScanner = LibStub("AceAddon-3.0"):NewAddon("RareScanner", "AceConsole-3.0")

local ADDON_NAME, private = ...

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- LibAbout frames

-- RareScanner database libraries
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSContainerDB = private.ImportLib("RareScannerContainerDB")
local RSEventDB = private.ImportLib("RareScannerEventDB")
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSMapDB = private.ImportLib("RareScannerMapDB")
local RSCollectionsDB = private.ImportLib("RareScannerCollectionsDB")
local RSDataBaseFixes = private.ImportLib("RareScannerDataBaseFixes")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSTimeUtils = private.ImportLib("RareScannerTimeUtils")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSQuestTracker = private.ImportLib("RareScannerQuestTracker")
local RSRoutines = private.ImportLib("RareScannerRoutines")
local RSTelemetry = private.ImportLib("RareScannerTelemetry")
local RSProvider = private.ImportLib("RareScannerProvider")
local RSHyperlinks = private.ImportLib("RareScannerHyperlinks")
local RSWorldMap = private.ImportLib("RareScannerWorldMap")
local RSMacro = private.ImportLib("RareScannerMacro")

-- RareScanner services
local RSButtonHandler = private.ImportLib("RareScannerButtonHandler")
local RSRespawnTracker = private.ImportLib("RareScannerRespawnTracker")
local RSMap = private.ImportLib("RareScannerMap")
local RSMinimap = private.ImportLib("RareScannerMinimap")
local RSLoot = private.ImportLib("RareScannerLoot")
local RSAudioAlerts = private.ImportLib("RareScannerAudioAlerts")
local RSEventHandler = private.ImportLib("RareScannerEventHandler")
local RSEntityStateHandler = private.ImportLib("RareScannerEntityStateHandler")
local RSCommandLine = private.ImportLib("RareScannerCommandLine")
local RSRecentlySeenTracker = private.ImportLib("RareScannerRecentlySeenTracker")
local RSWaypoints = private.ImportLib("RareScannerWaypoints")
local RSWantedPopup = private.ImportLib("RareScannerWantedPopup")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")
local RSButtonStyleDB = private.ImportLib("RareScannerButtonStyleDB")
local RSButtonStyles = private.ImportLib("RareScannerButtonStyles")

if (RSConstants.DEBUG_MODE) then
	RareScanner.private = private
end

-- Main button
local scanner_button = CreateFrame("Button", RSConstants.RS_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
scanner_button:Hide();
scanner_button:SetClampedToScreen(true)
scanner_button:SetIgnoreParentScale(true)
scanner_button:SetFrameStrata("MEDIUM")
scanner_button:SetFrameLevel(200)
scanner_button:SetScale(0.8)
scanner_button:RegisterForClicks("AnyUp","AnyDown")
scanner_button:SetAttribute("type1", "macro")
scanner_button:SetAttribute("type2", "closebutton")
scanner_button:SetScript("PostClick", function(self, button, down)
	if (button == "RightButton") then
		return
	end
	
	-- Just in case they click too fast and the OnHide event is also triggered
	if (not self.entityID) then
		return
	end

	if (self.wantedOffer) then
		if (not down) then
			RSWantedPopup.OnButtonClick()
		end
		return
	end
	
	-- Set animation on npcs
	if (RSConstants.IsNpcAtlas(self.atlasName) and RSConfigDB.IsShowingAnimationForNpcs() and RSConfigDB.GetAnimationForNpcs() ~= RSConstants.MAP_ANIMATIONS_ON_FOUND) then
		RSRecentlySeenTracker.AddPendingAnimation(tonumber(self.entityID), self.mapID, self.x, self.y, true)
	-- Set animation on containers
	elseif (RSConstants.IsContainerAtlas(self.atlasName) and RSConfigDB.IsShowingAnimationForContainers() and RSConfigDB.GetAnimationForContainers() ~= RSConstants.MAP_ANIMATIONS_ON_FOUND) then
		RSRecentlySeenTracker.AddPendingAnimation(tonumber(self.entityID), self.mapID, self.x, self.y, true)
	-- Set animation on events
	elseif (RSConstants.IsEventAtlas(self.atlasName) and RSConfigDB.IsShowingAnimationForEvents() and RSConfigDB.GetAnimationForEvents() ~= RSConstants.MAP_ANIMATIONS_ON_FOUND) then
		RSRecentlySeenTracker.AddPendingAnimation(tonumber(self.entityID), self.mapID, self.x, self.y, true)
	end
	
	-- Add waypoints
	RSWaypoints.AddWaypoint(self.mapID, self.x, self.y, self.name)
end)
scanner_button.closebutton = function(self)
	if (not InCombatLockdown()) then
		self.CloseButton:Click()
	end
end
scanner_button:SetPoint("BOTTOM", UIParent, 0, 128)
scanner_button:SetMovable(true)
scanner_button:SetUserPlaced(true)
scanner_button:SetClampedToScreen(true)
scanner_button:RegisterForDrag("LeftButton")

scanner_button:SetScript("OnDragStart", function(self)
	if (not RSConfigDB.IsLockingPosition() and not InCombatLockdown()) then
		self:StartMoving()
	end
end)
scanner_button:SetScript("OnDragStop", function(self)
	if (not InCombatLockdown()) then
		self:StopMovingOrSizing()
		RSGeneralDB.SetButtonPositionCoordinates(self:GetLeft(), self:GetBottom())
	end
end)
scanner_button:SetScript("OnEnter", function(self)
	RSButtonSkin.SetHighlighted(self, true)
end)
scanner_button:SetScript("OnLeave", function(self)
	RSButtonSkin.SetHighlighted(self, false)
end)
scanner_button:SetScript("OnHide", function(self)
	local offer = self.wantedOffer
	if (offer) then
		self.wantedOffer = nil
	end

	self.entityID = nil
	self.name = nil
	self.testIndex = nil
	self.NextButton:Reset()
	self.PreviousButton:Reset()
	RSWantedPopup.OnButtonHidden(offer)
end)

-- The style is applied in OnInitialize
RSButtonSkin.CreateComponents(scanner_button)

-- Close button
scanner_button.CloseButton:HookScript("OnClick", function(self)
	-- Closing the button (also with the right click) discards the wanted alerts that were waiting
	RSWantedPopup.Reset()

	if (not scanner_button.isWantedMode) then
		RSWaypoints.RemoveCurrentWaypoints()
	end
end)

scanner_button.Tooltip = CreateFrame("GameTooltip", "RSButtonTooltip", scanner_button, "GameTooltipTemplate")
function scanner_button:ShowTooltip(title, description)
	RSButtonSkin.ShowTooltip(self.Tooltip, self, title, description)
end

-- Filtering buttons
scanner_button.FilterEntityButton:SetScript("OnClick", function(self)
	if (scanner_button.testIndex) then
		scanner_button:SetTestFiltered(true)
		return
	end

	local entityID = self:GetParent().entityID
	if (entityID) then
		if (RSConstants.IsNpcAtlas(self:GetParent().atlasName)) then
			if (RSConfigDB.GetDefaultNpcFilter() == RSConstants.ENTITY_FILTER_WORLDMAP) then
				RSConfigDB.SetNpcFiltered(entityID, RSConstants.ENTITY_FILTER_ALL)
			else
				RSConfigDB.SetNpcFiltered(entityID)
			end
		elseif (RSConstants.IsContainerAtlas(self:GetParent().atlasName)) then
			-- Filter every container with the same name
			local containerName = RSContainerDB.GetContainerName(entityID)
			if (containerName) then
				for containerID, _ in pairs(RSContainerDB.GetAllInternalContainerInfo()) do
					local name = RSContainerDB.GetContainerName(containerID)
					if (name and name == containerName) then
						if (RSConfigDB.GetDefaultContainerFilter() == RSConstants.ENTITY_FILTER_WORLDMAP) then
							RSConfigDB.SetContainerFiltered(containerID, RSConstants.ENTITY_FILTER_ALL)
						else
							RSConfigDB.SetContainerFiltered(containerID)
						end
					end
				end
			-- Filter only this container
			else			
				if (RSConfigDB.GetDefaultContainerFilter() == RSConstants.ENTITY_FILTER_WORLDMAP) then
					RSConfigDB.SetContainerFiltered(entityID, RSConstants.ENTITY_FILTER_ALL)
				else
					RSConfigDB.SetContainerFiltered(entityID)
				end
			end
		else
			-- Filter every event with the same name
			local eventName = RSEventDB.GetEventName(entityID)
			if (eventName) then
				for eventID, name in pairs(RSEventDB.GetAllEventNames()) do
					if (name == eventName) then
						if (RSConfigDB.GetDefaultEventFilter() == RSConstants.ENTITY_FILTER_WORLDMAP) then
							RSConfigDB.SetEventFiltered(eventID, RSConstants.ENTITY_FILTER_ALL)
						else
							RSConfigDB.SetEventFiltered(eventID)
						end
					end
				end
			end
		end
		
		RSLogger:PrintMessage(string.format(AL["ENTITY_FILTERED"], self:GetParent().Title:GetText()))
		scanner_button.UnFilterEntityButton:Show()
		scanner_button.FilterEntityButton:Hide()
		
		-- Refresh minimap
		RSMinimap.RefreshAllData(true)
	end
end)
scanner_button.FilterEntityButton:SetScript("OnEnter", function(self)
	scanner_button:ShowTooltip(AL["DISABLE_SEARCHING_TOOLTIP"], AL["DISABLE_SEARCHING_TOOLTIP_DESC"])
end)
scanner_button.FilterEntityButton:SetScript("OnLeave", function(self)
	scanner_button.Tooltip:Hide()
end)

scanner_button.UnFilterEntityButton:SetScript("OnClick", function(self)
	if (scanner_button.testIndex) then
		scanner_button:SetTestFiltered(false)
		return
	end

	local entityID = self:GetParent().entityID
	if (entityID) then
		if (RSConstants.IsNpcAtlas(self:GetParent().atlasName)) then
			RSConfigDB.DeleteNpcFiltered(entityID)
		elseif (RSConstants.IsContainerAtlas(self:GetParent().atlasName)) then
			RSConfigDB.DeleteContainerFiltered(entityID)
		elseif (RSConstants.IsEventAtlas(self:GetParent().atlasName)) then
			RSConfigDB.DeleteEventFiltered(entityID)
		end
		
		scanner_button.UnFilterEntityButton:Hide()
		scanner_button.FilterEntityButton:Show()
	end
end)
scanner_button.UnFilterEntityButton:SetScript("OnEnter", function(self)
	scanner_button:ShowTooltip(AL["ENABLE_SEARCHING_TOOLTIP"], AL["ENABLE_SEARCHING_TOOLTIP_DESC"])
end)
scanner_button.UnFilterEntityButton:SetScript("OnLeave", function(self)
	scanner_button.Tooltip:Hide()
end)

-- Loot bar
local lootQueryID = 0
scanner_button.LootBar.itemFramesPool = CreateFramePool("FRAME", scanner_button.LootBar, "RSLootTemplate");
scanner_button.LootBar.itemFramesPool.InitItemList = function(self, atlasName, entityID)
	self:ReleaseAll()
	self.sortedItems = nil
	RSButtonSkin.UpdateLootPager(scanner_button, 0)
	
	-- Cancels previous requests
	scanner_button.LootBar:SetScript("OnUpdate", nil)
	lootQueryID = lootQueryID + 1
	local currentQueryID = lootQueryID
	
	if (not atlasName or not entityID) then
		return
	end
	
	local parent = self
	if (not parent.items) then
		parent.items = {}
	else
		wipe(parent.items)
	end
	parent.totalLoaded = 0
	parent.totalProcessed = 0
	parent.isScheduledForRender = false

	-- Extract entity loot
	local lootTable = nil
	parent.chances = {}
	if (RSConstants.IsNpcAtlas(atlasName) and RSNpcDB.GetNpcLoot(entityID)) then
		parent.chances = RSNpcDB.GetNpcLootChance(entityID) or {}
		if (RSConfigDB.IsFilteringByExplorerResults()) then
			lootTable = RSCollectionsDB.GetEntityCollectionsLoot(entityID, RSConstants.ITEM_SOURCE.NPC)
		else
			lootTable = RSNpcDB.GetNpcLoot(entityID)
		end
	elseif (RSConstants.IsContainerAtlas(atlasName) and RSContainerDB.GetContainerLoot(entityID)) then
		parent.chances = RSContainerDB.GetContainerLootChance(entityID) or {}
		if (RSConfigDB.IsFilteringByExplorerResults()) then
			lootTable = RSCollectionsDB.GetEntityCollectionsLoot(entityID, RSConstants.ITEM_SOURCE.CONTAINER)
		else
			lootTable = RSContainerDB.GetContainerLoot(entityID)
		end
	end

	if (not lootTable or type(lootTable) ~= "table") then
		return
	end

	parent.totalToProcess = RSUtils.GetTableLength(lootTable)
	if (parent.totalToProcess == 0) then
		return
	end

	local updateCacheItemRoutine = RSRoutines.LoopRoutineNew()
	updateCacheItemRoutine:Init(function() return lootTable end)
	
	scanner_button.LootBar:SetScript("OnUpdate", function()
		-- If a new request arrived, stop OnUpdate
		if (currentQueryID ~= lootQueryID) then
			scanner_button.LootBar:SetScript("OnUpdate", nil)
			return
		end

		local finished = updateCacheItemRoutine:Run(function(context, _, itemID)
			if (C_Item.DoesItemExistByID(itemID)) then
				parent:UpdateCacheItem(itemID, entityID, currentQueryID)
			else
				parent.totalProcessed = parent.totalProcessed + 1
				RSLogger:PrintDebugMessage(string.format("Detectado ITEM [%s] para la entidad [%s] que no existe!.", itemID, entityID))
				-- Show loot bar if finished and items available
				if (parent.totalProcessed >= parent.totalToProcess and parent.totalLoaded > 0 and not parent.isScheduledForRender and parent:GetNumActive() == 0) then
					parent:ShowIfReady()
				end
			end
		end)

		if (finished) then
			scanner_button.LootBar:SetScript("OnUpdate", nil)

			-- Items that never load don't block the loot bar
			C_Timer.After(1, function()
				if (currentQueryID == lootQueryID and parent.totalLoaded > 0 and not parent.isScheduledForRender and parent:GetNumActive() == 0) then
					parent:ShowIfReady()
				end
			end)
		end
	end)
end
scanner_button.LootBar.itemFramesPool.UpdateCacheItem = function(self, itemID, entityID, queryID)
	if (not itemID or not self.items or queryID ~= lootQueryID) then
		return
	end
	
	-- Set as pending (false) without allocating extra tables for GC
	self.items[itemID] = false
	
	local item = Item:CreateFromItemID(itemID)
	if (not item) then
		self.totalProcessed = self.totalProcessed + 1
		return
	end
	
	item:ContinueOnItemLoad(function()
		-- If query changed or is stale, abort immediately
		if (queryID ~= lootQueryID) then
			return
		end

		self.totalProcessed = self.totalProcessed + 1

		-- Items without data are discarded like the filtered ones (there is no quality if the load failed)
		local itemIDr, _, _, itemEquipLoc, _, itemClassID, itemSubClassID = C_Item.GetItemInfoInstant(itemID)
		local itemQuality = itemIDr and item:GetItemQuality()
		
		-- Apply loot filters
		if (not itemQuality or RSLoot.IsFiltered(entityID, itemID, item:GetItemLink(), itemQuality, itemEquipLoc, itemClassID, itemSubClassID)) then
			self.items[itemID] = nil
		elseif (self.items[itemID] ~= nil) then
			self.items[itemID] = true
			self.totalLoaded = self.totalLoaded + 1
		end
		
		-- Show loot bar once all items are evaluated, so the sort includes all of them
		if (self.totalProcessed >= self.totalToProcess and self.totalLoaded > 0 and self:GetNumActive() == 0 and not self.isScheduledForRender) then
			self.isScheduledForRender = true
			
			-- Avoids FPS drop and bundles render into next cycle
			C_Timer.After(0.05, function()
				self.isScheduledForRender = false
				if (queryID == lootQueryID and self:GetNumActive() == 0) then
					self:ShowIfReady()
				end
			end)
		end
	end)
end
scanner_button.LootBar.itemFramesPool.ShowIfReady = function(self)
	if (not self.items) then
		return
	end
	
	local chances = self.chances or {}
	local sortedItems = {}
	for itemID, loaded in pairs (self.items) do
		if (loaded == true) then
			local itemLink, itemRarity = RSGeneralDB.GetItemInfo(itemID)
			tinsert(sortedItems, { itemID, itemRarity, itemLink ~= nil and RSLoot.IsUpgrade(itemID, itemLink) })
		end
	end

	table.sort(sortedItems, function(a, b)
		return RSLoot.CompareItems(chances, a[1], a[2], a[3], b[1], b[2], b[3])
	end)

	self.sortedItems = sortedItems
	self:ShowPage(1)
end
scanner_button.LootBar.itemFramesPool.ShowPage = function(self, page)
	if (not self.sortedItems) then
		return
	end

	self:ReleaseAll()
	local chances = self.chances or {}
	local first, last = RSButtonSkin.GetLootPage(scanner_button.style, #self.sortedItems, page)
	for i = first, last do
		local itemInfo = self.sortedItems[i]
		local itemFrame = self:Acquire()
		itemFrame:AddItem(itemInfo[1], self:GetNumActive(), tonumber(chances[itemInfo[1]]), itemInfo[3])
	end
	RSButtonSkin.UpdateLootPager(scanner_button, #self.sortedItems, page)
end
scanner_button.LootBar.OnPageChanged = function(page)
	scanner_button.LootBar.itemFramesPool:ShowPage(page)
end
scanner_button.LootBar.LootBarToolTip = CreateFrame("GameTooltip", "LootBarToolTip", scanner_button, "GameTooltipTemplate")
scanner_button.LootBar.LootBarToolTipComp1 = CreateFrame("GameTooltip", "LootBarToolTipComp1", nil, "ShoppingTooltipTemplate")
scanner_button.LootBar.LootBarToolTipComp2 = CreateFrame("GameTooltip", "LootBarToolTipComp2", nil, "ShoppingTooltipTemplate")
scanner_button.LootBar.LootBarToolTip.shoppingTooltips = { scanner_button.LootBar.LootBarToolTipComp1, scanner_button.LootBar.LootBarToolTipComp2 }

-- Register events
RSEventHandler.RegisterEvents(scanner_button, RareScanner)

function scanner_button:SimulateRareFound(npcID, objectGUID, name, x, y, atlasName, trackingSystem, isNavigating)
	local vignetteInfo = {}
	vignetteInfo.atlasName = atlasName
	vignetteInfo.id = npcID
	vignetteInfo.name = name
	vignetteInfo.objectGUID = objectGUID or string.format("a-a-a-a-a-%s-%s", npcID, time())
	vignetteInfo.x = x
	vignetteInfo.y = y
	vignetteInfo.simulated = true
	vignetteInfo.trackingSystem = trackingSystem
	RSButtonHandler.AddAlert(self, vignetteInfo, isNavigating)
end

-- message and chatMessage are optional (wanted alerts)
function scanner_button:DisplayMessages(entityID, name, message, chatMessage)
	if (name) then
		if (RSConfigDB.IsDisplayingRaidWarning()) then
			-- Avoids using RaidWarningFrame directly to avoid taint
			if (not scanner_button.raidWarningFrame) then
				local frame = CreateFrame("Frame", "RareScannerRaidWarningFrame", UIParent, "RaidWarningFrameTemplate")
				frame:UnregisterAllEvents()
				frame:SetPoint("TOP", RaidWarningFrame, "TOP")
				scanner_button.raidWarningFrame = frame
			end

			scanner_button.raidWarningFrame:AddMessage(message or string.format(AL["ALARM_MESSAGE"], name), ChatTypeInfo["RAID_WARNING"], RSConstants.RAID_WARNING_SHOWING_TIME)
		end

		-- Print message in chat if user wants
		if (RSConfigDB.IsDisplayingChatMessages()) then
			local hyperlink = RSHyperlinks.GetEntityHyperLink(entityID, name)
			RSLogger:PrintMessage(chatMessage or string.format(AL["ALARM_MESSAGE"], hyperlink and hyperlink or name))
		end
	end
end

-- Hide action
function scanner_button:HideButton()
	if (not InCombatLockdown()) then
		RSButtonSkin.SetModel(scanner_button, nil)
		scanner_button:Hide()
	else
		scanner_button.pendingToHide = true
	end
end

function scanner_button:LoadLootBar()
	if (self.style.loot.show) then
		self.LootBar.itemFramesPool:InitItemList(self.atlasName, self.entityID)
	else
		self.LootBar.itemFramesPool:InitItemList()
	end
end

-- The style changed while the button was shown: its items and arrows still have the previous one
function scanner_button:OnStyleApplied()
	if (not self:IsShown() or not self.entityID) then
		return
	end

	if (self.style.loot.show and self.LootBar.itemFramesPool.sortedItems) then
		self.LootBar.itemFramesPool:ShowPage(1)
	else
		self:LoadLootBar()
	end
	self:UpdateNavigationArrows()
end

function scanner_button:UpdateNavigationArrows()
	if (self.testIndex) then
		RSButtonSkin.SetAlertCounter(self, self.testIndex, RSConstants.TEST_NUM_ALERTS)
		self.NextButton:SetShown(self.style.arrows.show and self.testIndex < RSConstants.TEST_NUM_ALERTS)
		self.PreviousButton:SetShown(self.style.arrows.show and self.testIndex > 1)
		return
	end

	RSButtonSkin.SetAlertCounter(self, self.NextButton:GetPosition())
	if (not RSConfigDB.IsDisplayingNavigationArrows()) then
		self.NextButton:Hide()
		self.PreviousButton:Hide()
		return
	end

	self.NextButton:SetShown(self.NextButton:EnableNextButton())
	self.PreviousButton:SetShown(self.PreviousButton:EnablePreviousButton())
end

-- Show action
-- The theme can have its own design for the treasures and the events. During combat it's applied after it
function scanner_button:ApplyKindStyle(atlasName)
	local kind = RSConstants.IsContainerAtlas(atlasName) and "container" or (RSConstants.IsEventAtlas(atlasName) and "event" or "npc")
	self.kind = kind
	local style = RSButtonStyles.GetKindStyle(self.theme or self.style, kind)
	if (style ~= self.style) then
		RSButtonSkin.Apply(self, style)
	end
end

function scanner_button:SetButtonScale(scale)
	self:SetScale(scale)
	RSButtonSkin.RefreshModelSize(self)
end

function scanner_button:ShowButton()
	if (not self.entityID) then
		return
	end

	self.testIndex = nil
	self:ApplyKindStyle(self.atlasName)
	self:SetWantedMode(false)

	-- Resizes the button
	self:SetButtonScale(self.style.scale)

	-- Sets the name
	self.Title:SetText(self.preEvent and string.format(AL["PRE_EVENT"], self.name) or self.name)

	-- show loot bar
	self:LoadLootBar()

	self:UpdateNavigationArrows()

	-- Show button, model and loot panel
	if (RSConstants.IsNpcAtlas(self.atlasName)) then
		self.Description_text:SetText(AL["CLICK_TARGET"])

		-- show model
		if (self.displayID and RSConfigDB.IsDisplayingModel()) then
			RSButtonSkin.SetModel(self, self.displayID)
		else
			RSButtonSkin.SetModel(self, nil)
		end
	else
		self.Description_text:SetText(AL["NOT_TARGETEABLE"])

		-- the image of the theme in the place of the model
		RSButtonSkin.SetModel(self, nil)
	end
	RSButtonSkin.UpdateTexts(self)
		
	-- Config the macro
	local macrotext = "/cleartarget\n/targetexact "..self.name
	if (RSConfigDB.IsDisplayingMarkerOnTarget()) then
		macrotext = string.format("%s\n/tm 0\n/tm %s", macrotext, RSConfigDB.GetMarkerOnTarget())
	end
	if (RSConstants.IsNpcAtlas(self.atlasName) and RSConfigDB.IsPingingTarget()) then
		local pingCmd = SLASH_PING1 or "/ping"
		macrotext = string.format("%s\n%s [@target]", macrotext, pingCmd)
	end
	
	self:SetAttribute("macrotext", macrotext);
		
	-- Toggle filter buttons
	if ((RSConstants.IsNpcAtlas(self.atlasName) and (RSConfigDB.GetNpcFiltered(self.entityID) == nil or RSConfigDB.GetNpcFiltered(self.entityID) == RSConstants.ENTITY_FILTER_WORLDMAP))
		or (RSConstants.IsContainerAtlas(self.atlasName) and (RSConfigDB.GetContainerFiltered(self.entityID) == nil or RSConfigDB.GetContainerFiltered(self.entityID) == RSConstants.ENTITY_FILTER_WORLDMAP))
		or (RSConstants.IsEventAtlas(self.atlasName) and (RSConfigDB.GetEventFiltered(self.entityID) == nil or RSConfigDB.GetEventFiltered(self.entityID) == RSConstants.ENTITY_FILTER_WORLDMAP))) then
		self.FilterEntityButton:Show()
		self.UnFilterEntityButton:Hide()
	else
		self.UnFilterEntityButton:Show()
		self.FilterEntityButton:Hide()
	end
	RSButtonSkin.UpdatePanels(self)
	
	-- show button
	self:Show()

	-- set the time to auto hide
	self:StartHideTimer()
end

local AUTOHIDING_TIMER
function scanner_button:StartHideTimer()
	if (RSConfigDB.GetAutoHideButtonTime() > 0) then
		if (AUTOHIDING_TIMER) then
			AUTOHIDING_TIMER:Cancel()
		end
		AUTOHIDING_TIMER = C_Timer.NewTimer(RSConfigDB.GetAutoHideButtonTime(), function()
			scanner_button:HideButton()
		end)
		RSButtonSkin.SetTimer(self, RSConfigDB.GetAutoHideButtonTime())
	else
		RSButtonSkin.SetTimer(self, nil)
	end
end

----------------------------------------------
-- Wanted alert: it only shows the button, nothing is saved
----------------------------------------------
function scanner_button:SetWantedMode(enabled)
	RSButtonSkin.SetWantedMode(self, enabled)
	if (not enabled) then
		self.wantedOffer = nil
	end
end

function scanner_button:SetWantedText(text)
	self.Description_text:SetText(text)
	RSButtonSkin.UpdateTexts(self)
end

-- Not during combat (protected button)
function scanner_button:ShowWantedOffer(offer)
	if (InCombatLockdown()) then
		return
	end

	if (AUTOHIDING_TIMER) then
		AUTOHIDING_TIMER:Cancel()
		AUTOHIDING_TIMER = nil
	end
	self:ApplyKindStyle()
	RSButtonSkin.SetTimer(self, nil)

	local npcInfo = RSNpcDB.GetInternalNpcInfo(offer.npcID)
	self.entityID = offer.npcID
	self.name = RSNpcDB.GetNpcName(offer.npcID) or tostring(offer.npcID)
	self.mapID = offer.mapID
	self.x = offer.x
	self.y = offer.y
	self.preEvent = nil
	self.atlasName = RSConstants.NPC_VIGNETTE
	self.displayID = npcInfo and npcInfo.displayID or nil
	self.pendingToShow = nil
	self.pendingToHide = nil
	self.testIndex = nil

	self:SetButtonScale(self.style.scale)
	self.Title:SetText(self.name)

	self:LoadLootBar()

	self:UpdateNavigationArrows()
	self.FilterEntityButton:Hide()
	self.UnFilterEntityButton:Hide()
	RSButtonSkin.UpdatePanels(self)

	if (self.displayID and RSConfigDB.IsDisplayingModel()) then
		RSButtonSkin.SetModel(self, self.displayID)
	else
		RSButtonSkin.SetModel(self, nil)
	end

	self:SetAttribute("macrotext", "")

	self.wantedOffer = offer
	self:SetWantedMode(true)
	self:SetWantedText(RSWantedPopup.GetText(offer))
	self:Show()
end

----------------------------------------------
-- Testing
----------------------------------------------

-- The test shows every element of the button, but the filter buttons and the arrows only change how it looks
function scanner_button:SetTestFiltered(filtered)
	self.FilterEntityButton:SetShown(not filtered)
	self.UnFilterEntityButton:SetShown(filtered)
	RSButtonSkin.UpdatePanels(self)
end

-- kind: optional, "container" or "event" to test their alerts (the designer)
function RareScanner:Test(kind)
	local npcTestName = RSNpcDB.GetNpcName(RSConstants.TEST_NPC_ID) or RSConstants.TEST_NPC_NAME
	local npcTestID = RSConstants.TEST_NPC_ID
	local npcTestDisplayID = RSConstants.TEST_NPC_DISPLAY_ID
	local atlasName = RSConstants.NPC_VIGNETTE
	if (kind == "container" or kind == "event") then
		npcTestName = AL["DESIGNER_ALERT_KIND_"..string.upper(kind).."_NAME"]
		npcTestID = kind == "container" and RSConstants.TEST_CONTAINER_ID or RSConstants.TEST_NPC_ID
		npcTestDisplayID = nil
		atlasName = kind == "container" and RSConstants.CONTAINER_VIGNETTE or RSConstants.EVENT_VIGNETTE
	end

	scanner_button.entityID = npcTestID
	scanner_button.name = npcTestName
	scanner_button.displayID = npcTestDisplayID
	scanner_button.mapID = RSConstants.TEST_NPC_MAP_ID
	scanner_button.x = 3660
	scanner_button.y = 6840
	scanner_button.atlasName = atlasName
	scanner_button.Title:SetText(npcTestName)
	scanner_button:DisplayMessages(npcTestID, npcTestName)
	RSAudioAlerts.PlaySoundAlert(atlasName)
	scanner_button.Description_text:SetText(atlasName == RSConstants.NPC_VIGNETTE and AL["CLICK_TARGET"] or AL["NOT_TARGETEABLE"])

	if (not InCombatLockdown()) then
		scanner_button:ShowButton()
		scanner_button.testIndex = 2
		scanner_button:UpdateNavigationArrows()
		scanner_button:SetTestFiltered(false)
	end

	RSLogger:PrintMessage("test launched")
end

function RareScanner:ApplyButtonStyle()
	local style = RSButtonStyleDB.GetActiveStyle()
	scanner_button.theme = style
	-- An alert that is shown keeps the design of its kind
	RSButtonSkin.Apply(scanner_button, scanner_button:IsShown() and RSButtonStyles.GetKindStyle(style, scanner_button.kind or "npc") or style)
	if (not InCombatLockdown()) then
		scanner_button:SetButtonScale(style.scale)
	end
end

function RareScanner:ResetPosition()
	scanner_button:ClearAllPoints()
	scanner_button:SetPoint("BOTTOM", UIParent, 0, 128)
	RSGeneralDB.SetButtonPositionCoordinates(scanner_button:GetLeft(), scanner_button:GetBottom())
end

----------------------------------------------
-- Loading addon methods
----------------------------------------------
function RareScanner:OnInitialize()
	-- Init database
	self:InitializeDataBase()
	
	-- Style of the main button
	self:ApplyButtonStyle()
	
	-- Store providers for refreshing
	private.mapProviders = {}
	
	-- Initialize setup panels
	self:SetupOptions()

	-- Setup our map provider
	RSWorldMap:OnLoad()
	
	-- Add map dataproviver
	local function OnMapSetCallback(_, mapID)
		RSWorldMap:WaitForCanvasReady(function(isReady)
			RSProvider.AddDataProvider(RareScannerDataProviderMixin)
		end)
	    
	    EventRegistry:UnregisterCallback("MapCanvas.MapSet", OnMapSetCallback)
	end
	EventRegistry:RegisterCallback("MapCanvas.MapSet", OnMapSetCallback)

	-- Add search inputbox
	local searchFrame = CreateFrame("FRAME", nil, WorldMapFrame, "WorldMapRSSearchTemplate");
	searchFrame:SetPoint("CENTER", WorldMapFrame:GetCanvasContainer(), "TOP", 0, 0);

	-- Add options button to the world map
	RSMap.LoadWorldMapButton()
	
	-- Add minimap icon
	RSMinimap.LoadMinimapButton()

	-- Load completed quests
	RSQuestTracker.CacheAllCompletedQuestIDs()

	-- Initialize special events
	self:InitializeSpecialEvents()
	
	-- Hook hyperlink
	RSHyperlinks.HookHyperLinks()
	
	-- Initialize special events
	RareScanner:MidnightPrePatch_Initialize()

	-- Refresh minimap
	C_Timer.NewTicker(2, function()
		RSMinimap.RefreshAllData()
	end)
	
	-- Initialize command line
	RSCommandLine.Initialize(self)

	RSLogger:PrintDebugMessage("Cargado")
end

function RareScanner:InitializeSpecialEvents()
	RareScanner:ShadowlandsPrePatch_Initialize()
end

local function RefreshDatabaseData(previousDbVersion)
	RareScanner.db:RegisterDefaults(RSConstants.PROFILE_DEFAULTS)
		
	-- Creates a chain of routines to execute in order
	local routines = {}
		
	-- Checks again if the rare names DB is totally updated
	local currentDbVersion = RSGeneralDB.GetDbVersion()
	if (not currentDbVersion.sync) then
		local recheckRareNamesRoutine = RSRoutines.LoopRoutineNew()
		recheckRareNamesRoutine:Init(
			RSNpcDB.GetAllInternalNpcInfo,
			function(context, npcID, _)
				if (not RSNpcDB.GetNpcName(npcID)) then
					RSLogger:PrintDebugMessage(string.format("NPC [%s]. Sin nombre, reintentando obtenerlo.", npcID))
					context.sync = false
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage(string.format("Version sincronizada: [%s]", (context.sync == nil and 'true' or 'false')))
				currentDbVersion.sync = context.sync == nil
			end
		)
		table.insert(routines, recheckRareNamesRoutine)
	end
	
	-- Sync loot found with internal database and remove duplicates
	local lootDbVersion = RSGeneralDB.GetLootDbVersion()
	if (not lootDbVersion or lootDbVersion < RSConstants.CURRENT_LOOT_DB_VERSION) then
		RSGeneralDB.SetLootDbVersion(RSConstants.CURRENT_LOOT_DB_VERSION)
		
		local syncLocalNpcLootRoutine = RSRoutines.LoopRoutineNew()
		syncLocalNpcLootRoutine:Init(
			RSNpcDB.GetAllNpcsLootFound,
			function(context, npcID, npcLootFound)
				local cleanItemsList = RSUtils.FilterRepeated(npcLootFound, RSNpcDB.GetInteralNpcLoot(npcID))
				if (cleanItemsList) then
					RSNpcDB.SetNpcLootFound(npcID, cleanItemsList)
				else
					RSNpcDB.RemoveNpcLootFound(npcID)
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage("Sincronizado loot de NPCs local con interno")
			end
		)
		table.insert(routines, syncLocalNpcLootRoutine)
		
		local syncLocalContainercLootRoutine = RSRoutines.LoopRoutineNew()
		syncLocalContainercLootRoutine:Init(
			RSContainerDB.GetAllContainersLootFound,
			function(context, containerID, containerLootFound)
				local cleanItemsList = RSUtils.FilterRepeated(containerLootFound, RSNpcDB.GetInteralNpcLoot(containerID))
				if (cleanItemsList) then
					RSContainerDB.SetContainerLootFound(containerID, cleanItemsList)
				else
					RSContainerDB.RemoveContainerLootFound(containerID)
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage("Sincronizado loot de Contenedores local con interno")
			end
		)
		table.insert(routines, syncLocalContainercLootRoutine)
	end

	-- Set already killed NPCs checking questID
	local setKilledNpcsByQuestIdRoutine = RSRoutines.LoopRoutineNew()
	setKilledNpcsByQuestIdRoutine:Init(
		RSNpcDB.GetAllInternalNpcInfo,
		function(context, npcID, npcInfo)
			if (npcInfo.questID) then
				for _, questID in ipairs(npcInfo.questID) do
					if (C_QuestLog.IsQuestFlaggedCompleted(questID) and not RSNpcDB.IsNpcKilled(npcID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El NPC[%s] no esta marcado como muerto, pero su mision esta completada", npcID))
						RSEntityStateHandler.SetDeadNpc(npcID, true)
						break
					end
					
					if (npcInfo.onlyWb and C_QuestLog.IsQuestFlaggedCompletedOnAccount(questID) and not RSNpcDB.IsNpcKilled(npcID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El NPC[%s] no esta marcado como muerto, pero su mision esta completada en la WB", npcID))
						RSEntityStateHandler.SetDeadNpc(npcID, true)
						break
					end
				end
			elseif (npcInfo.reset and RSNpcDB.IsNpcKilled(npcID)) then
				RSNpcDB.DeleteNpcKilled(npcID)
			end
		end, 
		function(context)			
			RSLogger:PrintDebugMessage("Identificados NPCs muertos por questID (local)")
		end
	)
	table.insert(routines, setKilledNpcsByQuestIdRoutine)

	-- Set already completed events checking questID
	local setCompletedEventsByQuestIdRoutine = RSRoutines.LoopRoutineNew()
	setCompletedEventsByQuestIdRoutine:Init(
		RSEventDB.GetAllInternalEventInfo,
		function(context, eventID, eventInfo)
			if (eventInfo.questID) then
				for _, questID in ipairs(eventInfo.questID) do
					if (C_QuestLog.IsQuestFlaggedCompleted(questID) and not RSEventDB.IsEventCompleted(eventID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El Evento[%s] no esta marcado como completado, pero su mision esta completada", eventID))
						RSEntityStateHandler.SetEventCompleted(eventID, true)
						break
					end
					
					if (eventInfo.onlyWb and C_QuestLog.IsQuestFlaggedCompletedOnAccount(questID) and not RSEventDB.IsEventCompleted(eventID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El Evento[%s] no esta marcado como muerto, pero su mision esta completada en la WB", eventID))
						RSEntityStateHandler.SetEventCompleted(eventID, true)
						break
					end
				end
			end
		end, 
		function(context)			
			RSLogger:PrintDebugMessage("Identificados eventos completados por questID (local)")
		end
	)
	table.insert(routines, setCompletedEventsByQuestIdRoutine)

	-- Set already completed container checking questID
	local setContainersOpenedByQuestIdRoutine = RSRoutines.LoopRoutineNew()
	setContainersOpenedByQuestIdRoutine:Init(
		RSContainerDB.GetAllInternalContainerInfo,
		function(context, containerID, containerInfo)
			if (containerInfo.questID) then
				for _, questID in ipairs(containerInfo.questID) do
					if (C_QuestLog.IsQuestFlaggedCompleted(questID) and not RSContainerDB.IsContainerOpened(containerID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El Contenedor[%s] no esta marcado como cerrado, pero su mision esta completada", containerID))
						RSEntityStateHandler.SetContainerOpen(containerID, true)
						break
					end
					
					if (containerInfo.onlyWb and C_QuestLog.IsQuestFlaggedCompletedOnAccount(questID) and not RSContainerDB.IsContainerOpened(containerID)) then
						RSLogger:PrintDebugMessage(string.format("RefreshDatabaseData. El Contenedor[%s] no esta marcado como muerto, pero su mision esta completada en la WB", containerID))
						RSEntityStateHandler.SetContainerOpen(containerID, true)
						break
					end
				end
			elseif (containerInfo.reset and RSContainerDB.IsContainerOpened(containerID)) then
				RSContainerDB.DeleteContainerOpened(containerID)
			end
		end, 
		function(context)			
			RSLogger:PrintDebugMessage("Identificados contenedores abiertos por questID (local)")
		end
	)
	table.insert(routines, setContainersOpenedByQuestIdRoutine)
	
	-- Clean already killed/collected/completed entities that arent in the database
	if (not RSGeneralDB.GetLastCleanDb()) then
		local cleanKilledNpcs = RSRoutines.LoopRoutineNew()
		cleanKilledNpcs:Init(
			RSNpcDB.GetAllNpcsKilledRespawnTimes,
			function(context, npcID, respawnTimer)
				if (not RSNpcDB.GetInternalNpcInfo(npcID) and not RSGeneralDB.GetAlreadyFoundEntity(npcID, RSConstants.NPC_VIGNETTE)) then
					RSNpcDB.DeleteNpcKilled(npcID)
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage("Limpiada la base de datos de NPCs matados")
			end
		)
		table.insert(routines, cleanKilledNpcs)
		
		local cleanOpenedContainers = RSRoutines.LoopRoutineNew()
		cleanOpenedContainers:Init(
			RSContainerDB.GetAllContainersOpenedRespawnTimes,
			function(context, containerID, respawnTimer)
				if (not RSContainerDB.GetInternalContainerInfo(containerID) and not RSGeneralDB.GetAlreadyFoundEntity(containerID, RSConstants.CONTAINER_VIGNETTE)) then
					RSContainerDB.DeleteContainerOpened(containerID)
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage("Limpiada la base de datos de contenedores abiertos")
			end
		)
		table.insert(routines, cleanOpenedContainers)
		
		local cleanCompletedEvents = RSRoutines.LoopRoutineNew()
		cleanCompletedEvents:Init(
			RSEventDB.GetAllEventsCompletedRespawnTimes,
			function(context, eventID, respawnTimer)
				if (not RSEventDB.GetInternalEventInfo(eventID) and not RSGeneralDB.GetAlreadyFoundEntity(eventID, RSConstants.EVENT_VIGNETTE)) then
					RSEventDB.DeleteEventCompleted(eventID)
				end
			end, 
			function(context)			
				RSLogger:PrintDebugMessage("Limpiada la base de datos de eventos completos")
			end
		)
		table.insert(routines, cleanCompletedEvents)
		RSGeneralDB.SetLastCleanDb()
	end
	
	-- Clean the telemetry data and prepare the proposals for the spawn info database
	if (RSConfigDB.IsTelemetryEnabled()) then
		table.insert(routines, RSTelemetry.CreateMaintenanceRoutine())
	end

	-- Update entities state that are part of an achievement with criteria
	local achievementCriteriaRoutine = RSRoutines.LoopRoutineNew()
	achievementCriteriaRoutine:Init(
		function() return private.ACHIEVEMENT_WITH_CRITERIA end,
		function(context, _, achievementID)
			for i=1, GetAchievementNumCriteria(achievementID) do
				local _, _, completed = GetAchievementCriteriaInfo(achievementID, i)
				if (completed) then
					for _, entityID in ipairs(private.ACHIEVEMENT_TARGET_IDS[achievementID]) do
						local containerInfo = RSContainerDB.GetInternalContainerInfo(entityID)
						if (containerInfo) then
							if (containerInfo.criteria == i and not RSContainerDB.IsContainerOpened(entityID)) then
								RSContainerDB.SetContainerOpened(entityID)
							end
						else
							local npcInfo = RSNpcDB.GetInternalNpcInfo(entityID)
							if (npcInfo) then
								if (npcInfo.criteria == i and not RSNpcDB.IsNpcKilled(entityID)) then
									RSNpcDB.SetNpcKilled(entityID)
								end
							end
						end
					end
				end
			end
		end, 
		function(context)			
			RSLogger:PrintDebugMessage("Actualizado el estado de entidades que son parte de un logro con criteria")
		end
	)
	table.insert(routines, achievementCriteriaRoutine)
	
	-- Database fixes and migrations
	RSDataBaseFixes.FixDataBase(routines, previousDbVersion)
	
	-- Launches a forced vignette scan
	local firstScanRoutine = RSRoutines.LoopRoutineNew()
	firstScanRoutine:Init(
		function() return C_VignetteInfo.GetVignettes() end,
		function(context, index, vignetteGUID)
			local vignetteInfo = C_VignetteInfo.GetVignetteInfo(vignetteGUID);
			if (vignetteInfo) then
				if (vignetteInfo.onWorldMap and RSConfigDB.IsScanningWorldMapVignettes()) then
					vignetteInfo.id = vignetteGUID
					RSButtonHandler.AddAlert(scanner_button, vignetteInfo)	
				elseif (vignetteInfo.onMinimap) then
					vignetteInfo.id = vignetteGUID
					RSButtonHandler.AddAlert(scanner_button, vignetteInfo)	
				end
			end
		end, 
		function(context)
			RSLogger:PrintDebugMessage("Lanzado primer scan de vignettes")
		end
	)
	table.insert(routines, firstScanRoutine)
		
	-- Launch all the routines in order
	local chainRoutines = RSRoutines.ChainLoopRoutineNew()
	chainRoutines:Init(routines)
	chainRoutines:Run(function(context)
		-- Initialize respawning tracker and scan the first time
		RSRespawnTracker.Init()
		
		-- Set default filters
		if (not previousDbVersion or previousDbVersion < RSConstants.DEFAULT_FILTERED_ENTITIES.version) then
			for _, containerID in ipairs(RSConstants.DEFAULT_FILTERED_ENTITIES.containers) do
				RSConfigDB.SetContainerFiltered(containerID, RSConstants.ENTITY_FILTER_ALL)
			end
			RSLogger:PrintDebugMessage("Filtradas entidades predeterminadas")
		end
		
		-- Refresh minimap
		RSMinimap.RefreshAllData(true)
		
		RSLogger:PrintDebugMessage("Base de datos refrescada.")
	end)
	
	-- Clear already found entities not in the database that maybe now are included
	RSGeneralDB.RefreshAlreadyFoundEntitiesNoDB()
	
	-- Clear previous overlay if active when closed the game
	RSGeneralDB.RemoveAllOverlayActive()
	
	-- The dragon glyphs are not available in this version, so the data saved by previous versions is removed
	private.dbchar.dragon_glyphs_collected = nil
	private.dbglobal.dragon_glyphs_collected = nil
	private.dbglobal.dragon_glyphs_names = nil
end

local function UpdateRareNamesDB(currentDbVersion)
	RSGeneralDB.AddDbVersion(RSConstants.CURRENT_DB_VERSION)

	local npcNameScannerRoutine = RSRoutines.LoopRoutineNew()
	npcNameScannerRoutine:Init(
		RSNpcDB.GetAllInternalNpcInfo,
		function(context, npcID, _)
			-- Internally it will try to recall the server if name is not in the cache
			RSNpcDB.GetNpcName(npcID, true)
		end,
		function(context)			
			-- Sets already found NPCs as NPCs if they were found as events
			for _, npcID in ipairs (RSConstants.NPCS_WITH_EVENT_VIGNETTE) do
				local eventInfo = RSGeneralDB.GetAlreadyFoundEntity(npcID, RSConstants.EVENT_VIGNETTE)
				if (eventInfo and eventInfo.atlasName ~= RSConstants.NPC_VIGNETTE) then
					eventInfo.atlasName = RSConstants.NPC_VIGNETTE
					private.dbglobal.rares_found[npcID] = eventInfo
					private.dbglobal.events_found[npcID] = nil
					RSLogger:PrintDebugMessage(string.format("NPC [%s]. Estaba marcado como un evento, Corregido!.", npcID))
				end
			end
			
			-- Sets already found Events as Events if they were found as NPCs
			for _, eventID in ipairs (RSConstants.EVENTS_WITH_NPC_VIGNETTE) do
				local eventInfo = RSGeneralDB.GetAlreadyFoundEntity(eventID, RSConstants.NPC_VIGNETTE)
				if (eventInfo and eventInfo.atlasName ~= RSConstants.EVENT_VIGNETTE) then
					eventInfo.atlasName = RSConstants.EVENT_VIGNETTE
					private.dbglobal.events_found[eventID] = eventInfo
					private.dbglobal.rares_found[eventID] = nil
					RSLogger:PrintDebugMessage(string.format("Evento [%s]. Estaba marcado como un rare, Corregido!.", eventID))
				end
				
				-- Also clean the names database just in case it was saved as a rare NPC
				if (private.dbglobal.rare_names[GetLocale()][eventID]) then
					RSNpcDB.SetNpcName(eventID, nil)
				end
			end
			
			-- Sets already found Containers as Containers if they were found as NPCs
			for _, containerID in ipairs (RSConstants.CONTAINER_WITH_NPC_VIGNETTE) do
				local containerInfo = RSGeneralDB.GetAlreadyFoundEntity(containerID, RSConstants.NPC_VIGNETTE)
				if (containerInfo and containerInfo.atlasName ~= RSConstants.CONTAINER_VIGNETTE) then
					containerInfo.atlasName = RSConstants.CONTAINER_VIGNETTE
					private.dbglobal.containers_found[containerID] = containerInfo
					private.dbglobal.rares_found[containerID] = nil
					RSLogger:PrintDebugMessage(string.format("Contenedor [%s]. Estaba marcado como un rare, Corregido!.", containerID))
				end
			end
			
			-- Remove already found entities that might be a pre event
			for preEntityID, _ in pairs (RSConstants.NPCS_WITH_PRE_EVENT) do
				RSGeneralDB.RemoveAlreadyFoundEntity(preEntityID, RSConstants.NPC_VIGNETTE)
			end
			for preEntityID, _ in pairs (RSConstants.CONTAINERS_WITH_PRE_EVENT) do
				RSGeneralDB.RemoveAlreadyFoundEntity(preEntityID, RSConstants.CONTAINER_VIGNETTE)
			end
			
			-- Remove ignored entities
			for _, entityID in ipairs (RSConstants.IGNORED_VIGNETTES_NPCS) do
				RSGeneralDB.RemoveAlreadyFoundEntity(entityID, RSConstants.NPC_VIGNETTE)
			end
			for _, entityID in ipairs (RSConstants.IGNORED_VIGNETTES_CONTAINERS) do
				RSGeneralDB.RemoveAlreadyFoundEntity(entityID, RSConstants.CONTAINER_VIGNETTE)
			end
			
			-- Clean database after update 11.0.2
			private.dbchar.not_colleted_appearances_item_ids = nil
			
			-- Reset current collections database because it isn't compatible anymore
			if (private.dbglobal.lastCollectionsScanVersion and private.dbglobal.entity_collections_loot) then
				if (type(private.dbglobal.lastCollectionsScanVersion) == "table") then
					private.dbglobal.entity_collections_loot = {}
				end
			end			
			
			-- Reset cached questIDs
			RSGeneralDB.ResetCompletedQuestDB()
			RSEventDB.ResetEventQuestIdFoundDB()
			RSNpcDB.ResetNpcQuestIdFoundDB()
			RSContainerDB.ResetContainerQuestIdFoundDB()
			
			-- Refresh Macro
			RSMacro.UpdateMacro(true)
			
			-- Continue refreshing the rest of the database
			RefreshDatabaseData(currentDbVersion)
			
			RSLogger:PrintDebugMessage("Nueva version del addon inicializada.")
		end
	)
	
	npcNameScannerRoutine:Run()
end

function RareScanner:InitializeDataBase()
	--============================================
	-- Initialize default profiles
	--============================================

	-- Initialize loot filter list
	for categoryID, subcategories in pairs(private.ITEM_CLASSES) do
		for _, subcategoryID in ipairs(subcategories) do
			if (not RSConstants.PROFILE_DEFAULTS.profile.loot.filteredLootCategories[categoryID]) then
				RSConstants.PROFILE_DEFAULTS.profile.loot.filteredLootCategories[categoryID] = {}
			end

			RSConstants.PROFILE_DEFAULTS.profile.loot.filteredLootCategories[categoryID][subcategoryID] = true
		end
	end

	--============================================
	-- Initialize database
	--============================================

	self.db = LibStub("AceDB-3.0"):New("RareScannerDB", RSConstants.PROFILE_DEFAULTS, true)
	self.db.RegisterCallback(self, "OnProfileChanged", "RefreshOptions")
	self.db.RegisterCallback(self, "OnProfileCopied", "RefreshOptions")
	self.db.RegisterCallback(self, "OnProfileReset", "RefreshOptions")
	private.dbm = self.db
	private.db = self.db.profile
	private.dbchar = self.db.char
	private.dbglobal = self.db.global

	-- The option of the telemetry is already available, so it can be enabled or disabled
	RSEventHandler.RefreshTelemetry()
	RSEventHandler.RefreshWanted()

	-- Initialize char database
	RSGeneralDB.InitCompletedQuestDB()
	RSNpcDB.InitNpcKilledDB()
	RSContainerDB.InitContainerOpenedDB()
	RSEventDB.InitEventCompletedDB()

	-- Initialize global database
	RSGeneralDB.InitItemInfoDB()
	RSGeneralDB.InitAlreadyFoundEntitiesDB()
	RSGeneralDB.InitRecentlySeenDB()
	RSGeneralDB.InitDbVersionDB()
	RSNpcDB.InitNpcNamesDB()
	RSNpcDB.InitNpcLootFoundDB()
	RSNpcDB.InitNpcQuestIdFoundDB()
	RSNpcDB.InitCustomNpcDB()
	RSContainerDB.InitContainerNamesDB()
	RSContainerDB.InitContainerLootFoundDB()
	RSContainerDB.InitContainerQuestIdFoundDB()
	RSContainerDB.InitReseteableContainersDB()
	RSEventDB.InitEventNamesDB()
	RSEventDB.InitEventQuestIdFoundDB()

	-- Check if rare NPC names database is updated
	local currentDbVersion = RSGeneralDB.GetDbVersion()
	local version = nil
	local databaseUpdated = false
	if (currentDbVersion) then
		version = currentDbVersion.version
		databaseUpdated = currentDbVersion.version == RSConstants.CURRENT_DB_VERSION
	
		-- Refresh list while working on the addon
		if (RSConstants.DEBUG_MODE) then
			RSGeneralDB.RefreshAlreadyFoundEntitiesNoDB()
		end
	end
	if (not databaseUpdated) then
		UpdateRareNamesDB(version); -- Internally calls to RefreshDatabaseData once its done
	else
		RefreshDatabaseData(version)
	end
end

function RareScanner:GetOptionsTable()
	return LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db, RSConstants.PROFILE_DEFAULTS)
end