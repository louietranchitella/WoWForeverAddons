-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local ADDON_NAME, private = ...

-- RareScanner libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSIcons = private.ImportLib("RareScannerIcons")
local RSTextTags = private.ImportLib("RareScannerTextTags")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSContainerDB = private.ImportLib("RareScannerContainerDB")
local RSAchievementDB =  private.ImportLib("RareScannerAchievementDB")
local RSEventDB = private.ImportLib("RareScannerEventDB")
local RSMapDB =  private.ImportLib("RareScannerMapDB")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")
local RSProvider = private.ImportLib("RareScannerProvider")
local RSTooltip = private.ImportLib("RareScannerTooltip")
local RSRoute = private.ImportLib("RareScannerRoute")

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

---============================================================================
-- Menu helpers
---============================================================================

local function GetMinieventMenuText(minieventData, textFormat)
	local eventText = string.format(textFormat, RSTextTags.ParseText(minieventData.text))
	if (minieventData.atlas) then
		return "|A:"..minieventData.atlas..":18:18::::|a "..eventText
	end

	return "|T"..minieventData.texture..":18:18::::|t "..eventText
end

local function CreateTitleWithTooltip(submenu, title, tooltipText)
	local titleDescription = submenu:CreateTitle(title)
	-- Tooltip at the right of the title (the menu hides it on leave)
	titleDescription:SetOnEnter(function(frame, elementDescription)
		local tooltip = elementDescription:GetTooltipFrame()
		tooltip:SetOwner(frame, "ANCHOR_NONE")
		tooltip:SetPoint("LEFT", frame, "RIGHT", 10, 0)
		tooltip:SetWindow(frame:GetWindow())
		GameTooltip_SetTitle(tooltip, title)
		GameTooltip_AddNormalLine(tooltip, tooltipText, true)
		tooltip:Show()
	end)
end

local function CreateShowTitle(submenu)
	CreateTitleWithTooltip(submenu, AL["MAP_MENU_SHOW"], AL["MAP_MENU_SHOW_DESC"])
end

local function CreateFilterTitle(submenu)
	CreateTitleWithTooltip(submenu, AL["MAP_MENU_FILTER"], AL["MAP_MENU_FILTER_DESC"])
end

-- Entities disabled in the list (isEnabled returns false) are ignored
local function CreateFilterAllButton(submenu, entityIDsWithNames, getFiltered, setFiltered, deleteFiltered, isEnabled)
	local desSel = submenu:CreateButton(AL["MAP_MENU_FILTER_ALL"])
	desSel:SetResponder(function(data, menuInputData, menu)
		local entityIDs = {}
		for entityID, _ in pairs (entityIDsWithNames) do
			if (not isEnabled or isEnabled(entityID)) then
				tinsert(entityIDs, entityID)
			end
		end

		local anySelected = true
		for _, entityID in ipairs (entityIDs) do
			if (not getFiltered(entityID)) then
				anySelected = false
				break
			end
		end

		for _, entityID in ipairs (entityIDs) do
			if (anySelected) then
				deleteFiltered(entityID)
			else
				setFiltered(entityID)
			end
		end

		return MenuResponse.Refresh;
	end)
end

RSWorldMapButtonMixin = CreateFromMixins(WowStyle2IconButtonMixin);

function RSWorldMapButtonMixin:OnLoad()
	if (not RSRoute) then
		RSRoute = private.ImportLib("RareScannerRoute")
	end
end

function RSWorldMapButtonMixin:OnShow()
	self:SetupMenu();
end

function RSWorldMapButtonMixin:OnMenuResponse(menu, description)
	self:NotifyUpdate(description);
end

function RSWorldMapButtonMixin:NotifyUpdate(description)
	RSMinimap.RefreshAllData(true)
	RSProvider.RefreshAllDataProviders()
	RSRoute.OnMapEntitiesChanged()
end

function RSWorldMapButtonMixin:OnMouseDown(button)
    self.Icon:SetPoint('TOPLEFT', self, "TOPLEFT", 7, -6)
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
end

function RSWorldMapButtonMixin:OnMouseUp()
	self.Icon:SetPoint('TOPLEFT', 7.2, -6)
end

function RSWorldMapButtonMixin:OnEnter()
    RSTooltip.Tooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip_SetTitle(RSTooltip.Tooltip, "RareScanner")
    RSTooltip.Tooltip:Show()
end

function RSWorldMapButtonMixin:OnLeave()
    RSTooltip.Tooltip:Hide()
end

function RSWorldMapButtonMixin:Refresh()
    self:SetupMenu()
end

function RSWorldMapButtonMixin:SetupMenu()
	if (self.mapID and self.mapID == self:GetParent():GetMapID()) then
		return
	end
	
	DropdownButtonMixin.SetupMenu(self, function(dropdown, rootDescription)
		rootDescription:SetTag("MENU_WORLD_MAP_RARESCANNER");

		local mapID = self:GetParent():GetMapID();

		-- Rare NPCs
		local npcsSubmenu =	rootDescription:CreateButton(RSIcons.GetNpcIconText(RSConstants.NORMAL_NPC_ICON).." "..AL["MAP_MENU_RARE_NPCS"]);		
    	CreateShowTitle(npcsSubmenu)
		npcsSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_RARE_NPCS"], function() return RSConfigDB.IsShowingNpcs() end, 
			function()
				if (RSConfigDB.IsShowingNpcs()) then
					RSConfigDB.SetShowingNpcs(false)
				else
					RSConfigDB.SetShowingNpcs(true)
				end
			end)

		-- Show Rare NPCs
    	local npcsLastSeen = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.NORMAL_NPC_ICON).." "..AL["MAP_MENU_DISABLE_LAST_SEEN_FILTER"], 
    		function() return not RSConfigDB.IsMaxSeenTimeFilterEnabled() end, 
			function()
				if (RSConfigDB.IsMaxSeenTimeFilterEnabled()) then
					RSConfigDB.DisableMaxSeenTimeFilter()
				else
					RSConfigDB.EnableMaxSeenTimeFilter()
				end
			end)
		npcsLastSeen:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)

		local mapInfo = C_Map.GetMapInfo(mapID)
		if (mapInfo and mapInfo.mapType ~= Enum.UIMapType.Dungeon) then
			if (not RSUtils.Contains(RSConstants.MAPS_WITHOUT_WARBAND_REPUTATION, mapID) and RSUtils.Contains(RSConstants.CONTINENTS_WARBAND_REPUTATION, RSMapDB.GetContinentOfMap(mapID))) then
		    	local npcsWeekly = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.NORMAL_NPC_ICON).." "..AL["MAP_MENU_DISABLE_WEEKLY_REP_FILTER"], 
		    		function() return RSConfigDB.IsShowingWeeklyRepFilterEnabled() end, 
					function()
						if (RSConfigDB.IsShowingWeeklyRepFilterEnabled()) then
							RSConfigDB.SetShowingWeeklyRepFilterEnabled(false)
						else
							RSConfigDB.SetShowingWeeklyRepFilterEnabled(true)
						end
					end)
				npcsWeekly:SetEnabled(function() return RSConfigDB.IsShowingNpcs() and not RSConfigDB.IsWeeklyRepNpcFilterEnabled() end)
			end
		end
		
    	local npcsDead = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.BLUE_NPC_ICON).." "..AL["MAP_MENU_SHOW_DEAD_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingAlreadyKilledNpcs() end, 
			function()
				if (RSConfigDB.IsShowingAlreadyKilledNpcs()) then
					RSConfigDB.SetShowingAlreadyKilledNpcs(false)
				else
					RSConfigDB.SetShowingAlreadyKilledNpcs(true)
				end
			end)
		npcsDead:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		
    	local npcsNotDiscovered = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.RED_NPC_ICON).." "..AL["MAP_MENU_SHOW_NOT_DISCOVERED_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingNotDiscoveredNpcs() end, 
			function()
				if (RSConfigDB.IsShowingNotDiscoveredNpcs()) then
					RSConfigDB.SetShowingNotDiscoveredNpcs(false)
				else
					RSConfigDB.SetShowingNotDiscoveredNpcs(true)
				end
			end)
		npcsNotDiscovered:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		
    	local npcsFriendly = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.LIGHT_BLUE_NPC_ICON).." "..AL["MAP_MENU_SHOW_FRIENDLY_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingFriendlyNpcs() end, 
			function()
				if (RSConfigDB.IsShowingFriendlyNpcs()) then
					RSConfigDB.SetShowingFriendlyNpcs(false)
				else
					RSConfigDB.SetShowingFriendlyNpcs(true)
				end
			end)
		npcsFriendly:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
	    
		local groups = RSNpcDB.GetCustomGroupsByMapID(mapID)
	    if (RSUtils.GetTableLength(groups) > 0) then
			for _, group in ipairs(groups) do
		    	local npcsGroup = npcsSubmenu:CreateCheckbox(RSIcons.GetNpcIconText(RSConstants.PURPLE_NPC_ICON).." "..string.format(AL["MAP_MENU_SHOW_CUSTOM_NPC_GROUP"], RSNpcDB.GetCustomNpcGroupByKey(group)), 
		    		function() return not RSConfigDB.IsCustomNpcGroupFiltered(group) end, 
					function()
						if (RSConfigDB.IsCustomNpcGroupFiltered(group)) then
							RSConfigDB.SetCustomNpcGroupFiltered(group, false)
						else
							RSConfigDB.SetCustomNpcGroupFiltered(group, true)
						end
					end)
				npcsGroup:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
			end
		end
		
		npcsSubmenu:CreateDivider()
		
    	local npcsAchievements = npcsSubmenu:CreateCheckbox("|A:"..RSConstants.ACHIEVEMENT_ICON_ATLAS..":18:18::::|a "..AL["MAP_MENU_SHOW_ACHIEVEMENT_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingAchievementRareNPCs() end, 
			function()
				if (RSConfigDB.IsShowingAchievementRareNPCs()) then
					RSConfigDB.SetShowingAchievementRareNPCs(false)
				else
					RSConfigDB.SetShowingAchievementRareNPCs(true)
				end
			end)
		npcsAchievements:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		
    	local npcsProfs = npcsSubmenu:CreateCheckbox("|A:"..RSConstants.PROFFESION_ICON_ATLAS..":18:18::::|a "..AL["MAP_MENU_SHOW_PROFESSION_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingProfessionRareNPCs() end, 
			function()
				if (RSConfigDB.IsShowingProfessionRareNPCs()) then
					RSConfigDB.SetShowingProfessionRareNPCs(false)
				else
					RSConfigDB.SetShowingProfessionRareNPCs(true)
				end
			end)
		npcsProfs:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		
		for minieventID, minieventData in pairs (RSConstants.MINIEVENTS_WORLDMAP_FILTERS) do
			if (minieventData.npcs and RSUtils.Contains(minieventData.mapIDs, mapID)) then
				local npcsMinievents = npcsSubmenu:CreateCheckbox(GetMinieventMenuText(minieventData, AL["MAP_MENU_SHOW_MINIEVENT"]),
		    		function() return not RSConfigDB.IsMinieventFiltered(minieventID) end, 
					function()
						if (RSConfigDB.IsMinieventFiltered(minieventID)) then
							RSConfigDB.SetMinieventFiltered(minieventID, false)
						else
							RSConfigDB.SetMinieventFiltered(minieventID, true)
						end
					end)
				npcsMinievents:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
			end
		end
		
    	local npcsOthers = npcsSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_OTHER_RARE_NPCS"], 
    		function() return RSConfigDB.IsShowingOtherRareNPCs() end, 
			function()
				if (RSConfigDB.IsShowingOtherRareNPCs()) then
					RSConfigDB.SetShowingOtherRareNPCs(false)
				else
					RSConfigDB.SetShowingOtherRareNPCs(true)
				end
			end)
		npcsOthers:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		
		if (private.MAP_RENOWN_IDS[mapID] and private.MAP_RENOWN_IDS[mapID].npcs) then
	    	local npcRenown = npcsSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_RENOWN_NPCS"], 
	    		function() return RSConfigDB.IsShowingRenownRareNPCs() end, 
				function()
					if (RSConfigDB.IsShowingRenownRareNPCs()) then
						RSConfigDB.SetShowingRenownRareNPCs(false)
					else
						RSConfigDB.SetShowingRenownRareNPCs(true)
					end
				end)
			npcRenown:SetEnabled(function() return RSConfigDB.IsShowingNpcs() end)
		end
		
		-- Routes
		local npcIDsWithNames = RSNpcDB.GetActiveNpcIDsWithNamesByMapID(mapID)
		local numNpcs = RSUtils.GetTableLength(npcIDsWithNames)
		local inInstance = IsInInstance()
		local playerMapID = C_Map.GetBestMapForUnit("player")
		local hasActiveRouteInMap = RSRoute.HasActiveRoute() and not RSRoute.IsCompleted() and RSRoute.GetActiveRouteMapID() == mapID
		local canStartRoute = not inInstance and numNpcs > 1 and playerMapID and playerMapID == mapID

		if (canStartRoute or hasActiveRouteInMap) then
			npcsSubmenu:CreateDivider()
			npcsSubmenu:CreateTitle(AL["MAP_MENU_ROUTES_TITLE"])

			if (canStartRoute) then
				local routeText = hasActiveRouteInMap and AL["MAP_MENU_REFRESH_ROUTE"] or AL["MAP_MENU_START_ROUTE"]
				local startRouteBtn = npcsSubmenu:CreateButton("|TInterface\\Minimap\\Tracking\\FlightMaster:16:16|t "..routeText, function()
					RSRoute.ToggleOrRestartRoute()
				end)
				startRouteBtn:SetEnabled(function() 
					if (not RSConfigDB.IsShowingNpcs()) then
						return false
					end
					
					if (not RSRoute.HasActiveRoute() or RSRoute.IsCompleted()) then
						local targets = RSRoute.GetRoutableTargets(mapID)
						return targets and #targets > 1
					end
					
					return true
				end)
			end

			local cancelRouteBtn = npcsSubmenu:CreateButton("|TInterface\\RAIDFRAME\\ReadyCheck-NotReady:16:16|t "..AL["MAP_MENU_CANCEL_ROUTE"], function()
				RSRoute.CancelRoute()
			end)
			cancelRouteBtn:SetEnabled(function()
				return RSRoute.HasActiveRoute() and not RSRoute.IsCompleted()
			end)
		end

		-- Filter NPCs
		if (numNpcs > 0) then
			npcsSubmenu:CreateDivider()
			CreateFilterTitle(npcsSubmenu)
			
			if (mapInfo and mapInfo.mapType ~= Enum.UIMapType.Dungeon and not RSUtils.Contains(RSConstants.MAPS_WITHOUT_WARBAND_REPUTATION, mapID) and RSUtils.Contains(RSConstants.CONTINENTS_WARBAND_REPUTATION, RSMapDB.GetContinentOfMap(mapID))) then
		    	npcsSubmenu:CreateCheckbox(AL["MAP_MENU_FILTER_WEEKLY_REP_FILTER"], function() return RSConfigDB.IsWeeklyRepNpcFilterEnabled() end, 
					function()
						if (RSConfigDB.IsWeeklyRepNpcFilterEnabled()) then
							RSConfigDB.SetWeeklyRepNpcFilterEnabled(false)
						else
							RSConfigDB.SetWeeklyRepNpcFilterEnabled(true)
						end
					end)
			end

			for minieventID, minieventData in pairs (RSConstants.MINIEVENTS_WORLDMAP_FILTERS) do
				if (minieventData.npcs and RSUtils.Contains(minieventData.mapIDs, mapID)) then
					npcsSubmenu:CreateCheckbox(GetMinieventMenuText(minieventData, AL["MAP_MENU_FILTER_MINIEVENT"]), function() return RSConfigDB.IsMinieventNpcFilterEnabled(minieventID) end,
						function()
							if (RSConfigDB.IsMinieventNpcFilterEnabled(minieventID)) then
								RSConfigDB.SetMinieventNpcFilterEnabled(minieventID, false)
							else
								RSConfigDB.SetMinieventNpcFilterEnabled(minieventID, true)
							end
						end)
				end
			end

	    	local npcsFilterSubmenu = npcsSubmenu:CreateButton(AL["MAP_MENU_FILTER_NPCS"])
			npcsFilterSubmenu:SetScrollMode(500)
			npcsFilterSubmenu:CreateTitle(AL["MAP_MENU_FILTER_DESELECT"])
			
			-- Disabled if filtered by another filter
			local function IsNpcFilterEnabled(npcID)
				local npcInfo = RSNpcDB.GetInternalNpcInfo(npcID)
				if (npcInfo and RSConfigDB.IsMinieventNpcFilterEnabled(npcInfo.minieventID)) then
					return false
				end

				if (npcInfo and RSConfigDB.IsWeeklyRepNpcFilterEnabled() and mapInfo and mapInfo.mapType ~= Enum.UIMapType.Dungeon and not RSUtils.Contains(RSConstants.IGNORE_NPCS_REPUTATION, npcID) and not RSUtils.Contains(RSConstants.MAPS_WITHOUT_WARBAND_REPUTATION, mapID) and RSUtils.Contains(RSConstants.CONTINENTS_WARBAND_REPUTATION, RSMapDB.GetContinentOfMap(mapID))) then
					return false
				end

				return true
			end

			-- Select/deselect all
			CreateFilterAllButton(npcsFilterSubmenu, npcIDsWithNames, RSConfigDB.GetNpcFiltered, RSConfigDB.SetNpcFiltered, RSConfigDB.DeleteNpcFiltered, IsNpcFilterEnabled)

			-- Select/deselect by group
		    if (RSUtils.GetTableLength(groups) > 0) then
				for _, group in ipairs(groups) do
					local groupNpcIDsWithNames = {}
					for npcID, npcName in pairs (npcIDsWithNames) do
						if (RSNpcDB.IsCustomNpcInGroup(npcID, group)) then
							groupNpcIDsWithNames[npcID] = npcName
						end
					end

					local npcDesSelGroup = npcsFilterSubmenu:CreateButton(string.format(AL["MAP_MENU_FILTER_ALL_GROUP"], RSNpcDB.GetCustomNpcGroupByKey(group)))
					npcDesSelGroup:SetResponder(function(data, menuInputData, menu)
						local npcIDs = {}
						for npcID, _ in pairs (groupNpcIDsWithNames) do
							if (IsNpcFilterEnabled(npcID)) then
								tinsert(npcIDs, npcID)
							end
						end

			    		local anySelected = true
		    			for _, npcID in ipairs (npcIDs) do
		    				if (not RSConfigDB.GetNpcFiltered(npcID)) then
		    					anySelected = false
		    					break
		    				end
		    			end

		    			for _, npcID in ipairs (npcIDs) do
		    				if (anySelected) then
		    					RSConfigDB.DeleteNpcFiltered(npcID)
		    				else
		    					RSConfigDB.SetNpcFiltered(npcID)
		    				end
		    			end

						return MenuResponse.Refresh;
					end)
				end
			end
	
			for _, npcID in ipairs (RSUtils.GetSortedKeysByValue(npcIDsWithNames, function(a, b) return a < b end)) do
				local npcName = npcIDsWithNames[npcID]
				local text
				if (RSNpcDB.IsInternalNpcFriendly(npcID)) then
					text = RSIcons.GetNpcIconText(RSConstants.LIGHT_BLUE_NPC_ICON).." "
				elseif (RSNpcDB.IsNpcKilled(npcID)) then
					text = RSIcons.GetNpcIconText(RSConstants.BLUE_NPC_ICON).." "
				elseif (RSGeneralDB.GetAlreadyFoundEntity(npcID, RSConstants.NPC_VIGNETTE)) then
					text = RSIcons.GetNpcIconText(RSConstants.NORMAL_NPC_ICON).." "
				else
					text = RSIcons.GetNpcIconText(RSConstants.RED_NPC_ICON).." "
				end
				
				local npcInfo = RSNpcDB.GetInternalNpcInfo(npcID)
				if (npcInfo) then
					if (npcInfo and npcInfo.prof) then
						text = text.."|A:"..RSConstants.PROFFESION_ICON_ATLAS..":18:18::::|a "..npcName
					elseif (npcInfo.minieventID and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[npcInfo.minieventID] and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[npcInfo.minieventID].atlas) then
						text = text.."|A:"..RSConstants.MINIEVENTS_WORLDMAP_FILTERS[npcInfo.minieventID].atlas..":18:18::::|a "..npcName
					elseif (RSUtils.GetTableLength(RSAchievementDB.GetNotCompletedAchievementIDsByMap(npcID, mapID, npcInfo.achievementID, npcInfo.questID, npcInfo.criteria)) > 0) then
						text = text.."|A:"..RSConstants.ACHIEVEMENT_ICON_ATLAS..":18:18::::|a "..npcName
					else
						text = text..npcName
					end
				else
					text = text..npcName
				end
				
				local npcFilter = npcsFilterSubmenu:CreateCheckbox(text,
		    		function() return RSConfigDB.GetNpcFiltered(npcID) == nil end, 
					function()
						if (RSConfigDB.GetNpcFiltered(npcID)) then
							RSConfigDB.DeleteNpcFiltered(npcID)
						else
							RSConfigDB.SetNpcFiltered(npcID)
						end
					end)
				npcFilter:SetEnabled(function() return IsNpcFilterEnabled(npcID) end)
			end
		end

		-- Containers
	    local containersSubmenu = rootDescription:CreateButton(RSIcons.GetContainerIconText(RSConstants.NORMAL_CONTAINER_ICON).." "..AL["MAP_MENU_CONTAINERS"])
    	CreateShowTitle(containersSubmenu)
    	containersSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_CONTAINERS"], function() return RSConfigDB.IsShowingContainers() end, 
			function()
				if (RSConfigDB.IsShowingContainers()) then
					RSConfigDB.SetShowingContainers(false)
				else
					RSConfigDB.SetShowingContainers(true)
				end
			end)
			
		-- Show Containers
    	local containersLastSeen = containersSubmenu:CreateCheckbox(RSIcons.GetContainerIconText(RSConstants.NORMAL_CONTAINER_ICON).." "..AL["MAP_MENU_DISABLE_LAST_SEEN_CONTAINER_FILTER"], 
    		function() return not RSConfigDB.IsMaxSeenTimeContainerFilterEnabled() end, 
			function()
				if (RSConfigDB.IsMaxSeenTimeContainerFilterEnabled()) then
					RSConfigDB.DisableMaxSeenContainerTimeFilter()
				else
					RSConfigDB.EnableMaxSeenContainerTimeFilter()
				end
			end)
		containersLastSeen:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)

    	local containersOpened = containersSubmenu:CreateCheckbox(RSIcons.GetContainerIconText(RSConstants.BLUE_CONTAINER_ICON).." "..AL["MAP_MENU_SHOW_OPEN_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingAlreadyOpenedContainers() end, 
			function()
				if (RSConfigDB.IsShowingAlreadyOpenedContainers()) then
					RSConfigDB.SetShowingAlreadyOpenedContainers(false)
				else
					RSConfigDB.SetShowingAlreadyOpenedContainers(true)
				end
			end)
		containersOpened:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)

    	local containersNotDiscovered = containersSubmenu:CreateCheckbox(RSIcons.GetContainerIconText(RSConstants.RED_CONTAINER_ICON).." "..AL["MAP_MENU_SHOW_NOT_DISCOVERED_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingNotDiscoveredContainers() end, 
			function()
				if (RSConfigDB.IsShowingNotDiscoveredContainers()) then
					RSConfigDB.SetShowingNotDiscoveredContainers(false)
				else
					RSConfigDB.SetShowingNotDiscoveredContainers(true)
				end
			end)
		containersNotDiscovered:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)
		
		containersSubmenu:CreateDivider()

    	local containerAchievements = containersSubmenu:CreateCheckbox("|A:"..RSConstants.ACHIEVEMENT_ICON_ATLAS..":18:18::::|a "..AL["MAP_MENU_SHOW_ACHIEVEMENT_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingAchievementContainers() end, 
			function()
				if (RSConfigDB.IsShowingAchievementContainers()) then
					RSConfigDB.SetShowingAchievementContainers(false)
				else
					RSConfigDB.SetShowingAchievementContainers(true)
				end
			end)
		containerAchievements:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)

    	local containerProfs = containersSubmenu:CreateCheckbox("|A:"..RSConstants.PROFFESION_ICON_ATLAS..":18:18::::|a "..AL["MAP_MENU_SHOW_PROFESSION_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingProfessionContainers() end, 
			function()
				if (RSConfigDB.IsShowingProfessionContainers()) then
					RSConfigDB.SetShowingProfessionContainers(false)
				else
					RSConfigDB.SetShowingProfessionContainers(true)
				end
			end)
		containerProfs:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)

    	local containerNoTrackable = containersSubmenu:CreateCheckbox("|A:"..RSConstants.NOT_TRACKABLE_ICON_ATLAS..":18:18::::|a "..AL["MAP_MENU_SHOW_NOT_TRACKABLE_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingNotTrackeableContainers() end, 
			function()
				if (RSConfigDB.IsShowingNotTrackeableContainers()) then
					RSConfigDB.SetShowingNotTrackeableContainers(false)
				else
					RSConfigDB.SetShowingNotTrackeableContainers(true)
				end
			end)
		containerNoTrackable:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)
	
		for minieventID, minieventData in pairs (RSConstants.MINIEVENTS_WORLDMAP_FILTERS) do
			if (minieventData.containers and RSUtils.Contains(minieventData.mapIDs, mapID)) then
				local containerMinievent = containersSubmenu:CreateCheckbox(GetMinieventMenuText(minieventData, AL["MAP_MENU_SHOW_MINIEVENT"]),
		    		function() return not RSConfigDB.IsMinieventFiltered(minieventID) end, 
					function()
						if (RSConfigDB.IsMinieventFiltered(minieventID)) then
							RSConfigDB.SetMinieventFiltered(minieventID, false)
						else
							RSConfigDB.SetMinieventFiltered(minieventID, true)
						end
					end)
				containerMinievent:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)
			end
		end
			
    	local containerOthers = containersSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_OTHER_CONTAINERS"], 
    		function() return RSConfigDB.IsShowingOtherContainers() end, 
			function()
				if (RSConfigDB.IsShowingOtherContainers()) then
					RSConfigDB.SetShowingOtherContainers(false)
				else
					RSConfigDB.SetShowingOtherContainers(true)
				end
			end)
		containerOthers:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)
		
		if (private.MAP_RENOWN_IDS[mapID] and private.MAP_RENOWN_IDS[mapID].containers) then
	    	local containerRenown = containersSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_RENOWN_CONTAINERS"], 
	    		function() return RSConfigDB.IsShowingRenownContainers() end, 
				function()
					if (RSConfigDB.IsShowingRenownContainers()) then
						RSConfigDB.SetShowingRenownContainers(false)
					else
						RSConfigDB.SetShowingRenownContainers(true)
					end
				end)
			containerRenown:SetEnabled(function() return RSConfigDB.IsShowingContainers() end)
		end

		-- Filter Containers
		local containerIDsWithNames = RSContainerDB.GetActiveContainerIDsWithNamesByMapID(mapID)
		if (RSUtils.GetTableLength(containerIDsWithNames) > 0) then
			containersSubmenu:CreateDivider()
			CreateFilterTitle(containersSubmenu)
			
			local containersAchievementFilter = containersSubmenu:CreateCheckbox(AL["MAP_MENU_FILTER_CONTAINERS_ACHIEVEMENT"], function() return RSConfigDB.IsAchievementContainerFilterEnabled() end, 
				function()
					if (RSConfigDB.IsAchievementContainerFilterEnabled()) then
						RSConfigDB.SetAchievementContainerFilterEnabled(false)
					else
						RSConfigDB.SetAchievementContainerFilterEnabled(true)
					end
				end)
				
			local containersRepeatableFilter = containersSubmenu:CreateCheckbox(RSIcons.GetContainerIconText(RSConstants.LIGHT_GREEN_CONTAINER_ICON).." "..AL["MAP_MENU_FILTER_CONTAINERS_REPEATABLE"], function() return RSConfigDB.IsRepeatableContainerFilterEnabled() end, 
				function()
					if (RSConfigDB.IsRepeatableContainerFilterEnabled()) then
						RSConfigDB.SetRepeatableContainerFilterEnabled(false)
					else
						RSConfigDB.SetRepeatableContainerFilterEnabled(true)
					end
				end)

			for minieventID, minieventData in pairs (RSConstants.MINIEVENTS_WORLDMAP_FILTERS) do
				if (minieventData.containers and RSUtils.Contains(minieventData.mapIDs, mapID)) then
					containersSubmenu:CreateCheckbox(GetMinieventMenuText(minieventData, AL["MAP_MENU_FILTER_MINIEVENT"]), function() return RSConfigDB.IsMinieventContainerFilterEnabled(minieventID) end,
						function()
							if (RSConfigDB.IsMinieventContainerFilterEnabled(minieventID)) then
								RSConfigDB.SetMinieventContainerFilterEnabled(minieventID, false)
							else
								RSConfigDB.SetMinieventContainerFilterEnabled(minieventID, true)
							end
						end)
				end
			end

	    	local containersFilterSubmenu = containersSubmenu:CreateButton(AL["MAP_MENU_FILTER_CONTAINERS"])
			containersFilterSubmenu:SetScrollMode(500)
			containersFilterSubmenu:CreateTitle(AL["MAP_MENU_FILTER_DESELECT"])
			
			-- Disabled if filtered by another filter
			local function IsContainerFilterEnabled(containerID)
				local containerInfo = RSContainerDB.GetInternalContainerInfo(containerID)
				if (not containerInfo) then
					return true
				end

				if (RSConfigDB.IsAchievementContainerFilterEnabled() and containerInfo.achievementID and RSUtils.GetTableLength(RSAchievementDB.GetNotCompletedAchievementIDsByMap(containerID, mapID, containerInfo.achievementID, containerInfo.questID, containerInfo.criteria, true)) == 0) then
					return false
				elseif (RSConfigDB.IsRepeatableContainerFilterEnabled() and containerInfo.repeatable and not containerInfo.prof) then
					return false
				elseif (RSConfigDB.IsMinieventContainerFilterEnabled(containerInfo.minieventID)) then
					return false
				end

				return true
			end

			CreateFilterAllButton(containersFilterSubmenu, containerIDsWithNames, RSConfigDB.GetContainerFiltered, RSConfigDB.SetContainerFiltered, RSConfigDB.DeleteContainerFiltered, IsContainerFilterEnabled)

			for _, containerID in ipairs (RSUtils.GetSortedKeysByValue(containerIDsWithNames, function(a, b) return a < b end)) do
				local containerName = containerIDsWithNames[containerID]
				local containerInfo = RSContainerDB.GetInternalContainerInfo(containerID)
				local text
				if (RSContainerDB.IsContainerOpened(containerID)) then
					text = RSIcons.GetContainerIconText(RSConstants.BLUE_CONTAINER_ICON).." "
				elseif (RSGeneralDB.GetAlreadyFoundEntity(containerID, RSConstants.CONTAINER_VIGNETTE)) then
					if (containerInfo and containerInfo.repeatable and not containerInfo.prof) then
						text = RSIcons.GetContainerIconText(RSConstants.LIGHT_GREEN_CONTAINER_ICON).." "
					else
						text = RSIcons.GetContainerIconText(RSConstants.NORMAL_CONTAINER_ICON).." "
					end
				else
					text = RSIcons.GetContainerIconText(RSConstants.RED_CONTAINER_ICON).." "
				end
				if (containerInfo) then
					if (containerInfo and containerInfo.prof) then
						text = text.."|A:"..RSConstants.PROFFESION_ICON_ATLAS..":18:18::::|a "..containerName
					elseif (containerInfo.minieventID and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[containerInfo.minieventID] and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[containerInfo.minieventID].atlas) then
						text = text.."|A:"..RSConstants.MINIEVENTS_WORLDMAP_FILTERS[containerInfo.minieventID].atlas..":18:18::::|a "..containerName
					elseif (RSUtils.GetTableLength(RSAchievementDB.GetNotCompletedAchievementIDsByMap(containerID, mapID, containerInfo.achievementID, containerInfo.questID, containerInfo.criteria)) > 0) then
						text = text.."|A:"..RSConstants.ACHIEVEMENT_ICON_ATLAS..":18:18::::|a "..containerName
					elseif (RSUtils.Contains(RSConstants.CONTAINERS_WITHOUT_VIGNETTE, containerID)) then
						text = text.."|A:"..RSConstants.NOT_TRACKABLE_ICON_ATLAS..":18:18::::|a "..containerName
					else
						text = text..containerName
					end
				else
					text = text..containerName
				end
				
				local containerFilter = containersFilterSubmenu:CreateCheckbox(text,
		    		function() return RSConfigDB.GetContainerFiltered(containerID) == nil end, 
					function()
						if (RSConfigDB.GetContainerFiltered(containerID)) then
							RSConfigDB.DeleteContainerFiltered(containerID)
						else
							RSConfigDB.SetContainerFiltered(containerID)
						end
					end)
				containerFilter:SetEnabled(function() return IsContainerFilterEnabled(containerID) end)
			end
		end

		-- Events
	    local eventsSubmenu = rootDescription:CreateButton(RSIcons.GetEventIconText(RSConstants.NORMAL_EVENT_ICON).." "..AL["MAP_MENU_EVENTS"])
    	CreateShowTitle(eventsSubmenu)
    	eventsSubmenu:CreateCheckbox(AL["MAP_MENU_SHOW_EVENTS"], function() return RSConfigDB.IsShowingEvents() end, 
			function()
				if (RSConfigDB.IsShowingEvents()) then
					RSConfigDB.SetShowingEvents(false)
				else
					RSConfigDB.SetShowingEvents(true)
				end
			end)
		
		-- Show events
    	local eventsLastSeen = eventsSubmenu:CreateCheckbox(RSIcons.GetEventIconText(RSConstants.NORMAL_EVENT_ICON).." "..AL["MAP_MENU_DISABLE_LAST_SEEN_EVENT_FILTER"], 
    		function() return not RSConfigDB.IsMaxSeenTimeEventFilterEnabled() end, 
			function()
				if (RSConfigDB.IsMaxSeenTimeEventFilterEnabled()) then
					RSConfigDB.DisableMaxSeenEventTimeFilter()
				else
					RSConfigDB.EnableMaxSeenEventTimeFilter()
				end
			end)
		eventsLastSeen:SetEnabled(function() return RSConfigDB.IsShowingEvents() end)
			
    	local eventsCompleted = eventsSubmenu:CreateCheckbox(RSIcons.GetEventIconText(RSConstants.BLUE_EVENT_ICON).." "..AL["MAP_MENU_SHOW_COMPLETED_EVENTS"], 
    		function() return RSConfigDB.IsShowingCompletedEvents() end,
			function()
				if (RSConfigDB.IsShowingCompletedEvents()) then
					RSConfigDB.SetShowingCompletedEvents(false)
				else
					RSConfigDB.SetShowingCompletedEvents(true)
				end
			end)
		eventsCompleted:SetEnabled(function() return RSConfigDB.IsShowingEvents() end)
			
    	local eventsNotDiscovered = eventsSubmenu:CreateCheckbox(RSIcons.GetEventIconText(RSConstants.RED_EVENT_ICON).." "..AL["MAP_MENU_SHOW_NOT_DISCOVERED_EVENTS"], 
    		function() return RSConfigDB.IsShowingNotDiscoveredEvents() end,
			function()
				if (RSConfigDB.IsShowingNotDiscoveredEvents()) then
					RSConfigDB.SetShowingNotDiscoveredEvents(false)
				else
					RSConfigDB.SetShowingNotDiscoveredEvents(true)
				end
			end)
		eventsNotDiscovered:SetEnabled(function() return RSConfigDB.IsShowingEvents() end)
		
		-- Filter Events
		local eventIDsWithNames = RSEventDB.GetActiveEventIDsWithNamesByMapID(mapID, false)
		if (RSUtils.GetTableLength(eventIDsWithNames) > 0) then
			eventsSubmenu:CreateDivider()
			CreateFilterTitle(eventsSubmenu)
			
	    	local eventsFilterSubmenu = eventsSubmenu:CreateButton(AL["MAP_MENU_FILTER_EVENTS"])
			eventsFilterSubmenu:SetScrollMode(500)
			eventsFilterSubmenu:CreateTitle(AL["MAP_MENU_FILTER_DESELECT"])
			
			CreateFilterAllButton(eventsFilterSubmenu, eventIDsWithNames, RSConfigDB.GetEventFiltered, RSConfigDB.SetEventFiltered, RSConfigDB.DeleteEventFiltered)

			for _, eventID in ipairs (RSUtils.GetSortedKeysByValue(eventIDsWithNames, function(a, b) return a < b end)) do
				local eventName = eventIDsWithNames[eventID]
				local text
				if (RSEventDB.IsEventCompleted(eventID)) then
					text = RSIcons.GetEventIconText(RSConstants.BLUE_EVENT_ICON).." "
				elseif (RSGeneralDB.GetAlreadyFoundEntity(eventID, RSConstants.EVENT_VIGNETTE)) then
					text = RSIcons.GetEventIconText(RSConstants.NORMAL_EVENT_ICON).." "
				else
					text = RSIcons.GetEventIconText(RSConstants.RED_EVENT_ICON).." "
				end
				
				local eventInfo = RSEventDB.GetInternalEventInfo(eventID)
				if (eventInfo) then
					if (eventInfo and eventInfo.prof) then
						text = text.."|A:"..RSConstants.PROFFESION_ICON_ATLAS..":18:18::::|a "..eventName
					elseif (eventInfo.minieventID and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[eventInfo.minieventID] and RSConstants.MINIEVENTS_WORLDMAP_FILTERS[eventInfo.minieventID].atlas) then
						text = text.."|A:"..RSConstants.MINIEVENTS_WORLDMAP_FILTERS[eventInfo.minieventID].atlas..":18:18::::|a "..eventName
					elseif (RSUtils.GetTableLength(RSAchievementDB.GetNotCompletedAchievementIDsByMap(eventID, mapID, eventInfo.achievementID, eventInfo.questID, eventInfo.criteria)) > 0) then
						text = text.."|A:"..RSConstants.ACHIEVEMENT_ICON_ATLAS..":18:18::::|a "..eventName
					else
						text = text..eventName
					end
				else
					text = text..eventName
				end
				
				eventsFilterSubmenu:CreateCheckbox(text,
		    		function() return RSConfigDB.GetEventFiltered(eventID) == nil end,
					function()
						if (RSConfigDB.GetEventFiltered(eventID)) then
							RSConfigDB.DeleteEventFiltered(eventID)
						else
							RSConfigDB.SetEventFiltered(eventID)
						end
					end)
			end
		end
	    
		-- Not discovered old expansions
	 	rootDescription:CreateCheckbox(AL["MAP_MENU_SHOW_NOT_DISCOVERED_OLD"], 
	    	function() return RSConfigDB.IsShowingOldNotDiscoveredMapIcons() end,
	    	function() 
	    		if (RSConfigDB.IsShowingOldNotDiscoveredMapIcons()) then
					RSConfigDB.SetShowingOldNotDiscoveredMapIcons(false)
				else
					RSConfigDB.SetShowingOldNotDiscoveredMapIcons(true)
				end
			end)
			
		-- Filter zone
		local mapIDsWithNames = RSMapDB.GetActiveMapIDsWithNamesByMapID(mapID, true)

		-- Filtering a map filters every map inside it
		local function SetMapFiltered(filteredMapID, filtered)
			local filteredMapIDs = RSMapDB.GetSubMapIDs(filteredMapID)
			tinsert(filteredMapIDs, filteredMapID)
			for _, id in ipairs(filteredMapIDs) do
				if (filtered) then
					RSConfigDB.SetZoneFiltered(id)
				else
					RSConfigDB.DeleteZoneFiltered(id)
				end
			end
		end

		if (RSUtils.GetTableLength(mapIDsWithNames) > 0) then
			rootDescription:CreateDivider()
			CreateFilterTitle(rootDescription)
			
	    	local mapsFilterSubmenu = rootDescription:CreateButton(AL["MAP_MENU_FILTER_MAPS"])
			mapsFilterSubmenu:SetScrollMode(500)
			mapsFilterSubmenu:CreateTitle(AL["MAP_MENU_FILTER_DESELECT"])
			
			local mapDesSel = mapsFilterSubmenu:CreateButton(AL["MAP_MENU_FILTER_ALL"])
			mapDesSel:SetResponder(function(data, menuInputData, menu)
	    		local anySelected = true
    			for mapID, _ in pairs (mapIDsWithNames) do
    				if (not RSConfigDB.GetZoneFiltered(mapID)) then
    					anySelected = false
    					break
    				end
    			end
    			
    			for mapID, _ in pairs (mapIDsWithNames) do
    				SetMapFiltered(mapID, not anySelected)
    			end
    
				return MenuResponse.Refresh;
			end)
	
			for _, mapID in ipairs (RSUtils.GetSortedKeysByValue(mapIDsWithNames, function(a, b) return a < b end)) do
				local mapName = mapIDsWithNames[mapID]
				local eventFilter = mapsFilterSubmenu:CreateCheckbox(mapName, 
		    		function() return RSConfigDB.GetZoneFiltered(mapID) == nil end, 
					function()
						SetMapFiltered(mapID, not RSConfigDB.GetZoneFiltered(mapID))
					end)
			end
		end
	end);
	
	-- Avoids reconstructing if no changes
	self.mapID = self:GetParent():GetMapID()
end