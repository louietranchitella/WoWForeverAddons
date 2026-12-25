-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSGroupPOI = private.NewLib("RareScannerGroupPOI")

-- RareScanner general libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSUtils = private.ImportLib("RareScannerUtils")

---============================================================================
-- Utils to choose the entities shown in the group icon
--- Textures are ordered by importance:
--- 1. RecentlySeen (pink)
--- 2. Achievement not discovered
--- 3. Not discovered (red)
--- 4. Achievement discovered (green)
--- 5. Normal state
--- 6. Dead (blue)
--- 7. Friendly (light blue); only NPCs
---============================================================================

local function GetNumOfEntities(POIs)
	local npcs = 0
	local events = 0
	local containers = 0
	for _, POI in ipairs(POIs) do
		-- Usually we will set rare NPCs in the top position, containers in the left and events in the right
		if (POI.isNpc) then
			npcs = npcs + 1;
		elseif (POI.isContainer) then
			containers = containers + 1
		elseif (POI.isEvent) then
			events = events + 1
		end
	end

	return npcs, events, containers
end

---============================================================================
-- POI Utils
---============================================================================

function RSGroupPOI.GetGroupPOI(POIs)
	local groupPOI = {}
	groupPOI.isGroup = true
	groupPOI.POIs = POIs
	-- Take the coordinates of one of the POIs, it doesnt matter because they are toGether
	groupPOI.x = RSUtils.FixCoord(POIs[1].x)
	groupPOI.y = RSUtils.FixCoord(POIs[1].y)

	if (POIs) then
		-- Usually we will set rare NPCs in the top position, containers in the left and events in the right
		local numNpcs, numEvents, numContainers = GetNumOfEntities(POIs)

		-- If only events
		if (numNpcs == 0 and numContainers == 0 and numEvents > 0) then
			groupPOI.TopPOI, groupPOI.RightPOI, groupPOI.LeftPOI = POIs[1], POIs[2], POIs[3]
			-- If only containers
		elseif (numNpcs == 0 and numContainers > 0 and numEvents == 0) then
			groupPOI.TopPOI, groupPOI.RightPOI, groupPOI.LeftPOI = POIs[1], POIs[2], POIs[3]
			-- If only containers and events
		elseif (numNpcs == 0 and numContainers > 0 and numEvents > 0) then
			-- Show more containers than events (if there are more than 2 containers)
			for _, POI in ipairs (POIs) do
				if (not groupPOI.TopPOI and POI.isContainer) then
					groupPOI.TopPOI = POI
				elseif (not groupPOI.RightPOI and POI.isEvent) then
					groupPOI.RightPOI = POI
				elseif (numContainers > 1 and not groupPOI.LeftPOI and POI.isContainer) then
					groupPOI.LeftPOI = POI
				elseif (not groupPOI.LeftPOI and POI.isEvent) then
					groupPOI.LeftPOI = POI
				else
					break;
				end
			end
			-- If only npcs
		elseif (numNpcs > 0 and numContainers == 0 and numEvents == 0) then
			groupPOI.TopPOI, groupPOI.RightPOI, groupPOI.LeftPOI = POIs[1], POIs[2], POIs[3]
			-- If only npcs and events
		elseif (numNpcs > 0 and numContainers == 0 and numEvents > 0) then
			-- Show more npcs than events (if there are more than 2 npcs)
			for _, POI in ipairs (POIs) do
				if (not groupPOI.TopPOI and POI.isNpc) then
					groupPOI.TopPOI = POI
				elseif (not groupPOI.RightPOI and POI.isEvent) then
					groupPOI.RightPOI = POI
				elseif (numNpcs > 1 and not groupPOI.LeftPOI and POI.isNpc) then
					groupPOI.LeftPOI = POI
				elseif (not groupPOI.LeftPOI and POI.isEvent) then
					groupPOI.LeftPOI = POI
				else
					break;
				end
			end
			-- If only npcs and containers
		elseif (numNpcs > 0 and numContainers > 0 and numEvents == 0) then
			-- Show more npcs than containers (if there are more than 2 npcs)
			for _, POI in ipairs (POIs) do
				if (not groupPOI.TopPOI and POI.isNpc) then
					groupPOI.TopPOI = POI
				elseif (not groupPOI.RightPOI and POI.isContainer) then
					groupPOI.RightPOI = POI
				elseif (numNpcs > 1 and not groupPOI.LeftPOI and POI.isNpc) then
					groupPOI.LeftPOI = POI
				elseif (not groupPOI.LeftPOI and POI.isContainer) then
					groupPOI.LeftPOI = POI
				else
					break;
				end
			end
			-- If everything
		else
			for _, POI in ipairs (POIs) do
				if (not groupPOI.TopPOI and POI.isNpc) then
					groupPOI.TopPOI = POI
				elseif (not groupPOI.RightPOI and POI.isEvent) then
					groupPOI.RightPOI = POI
				elseif (not groupPOI.LeftPOI and POI.isContainer) then
					groupPOI.LeftPOI = POI
				else
					break;
				end
			end
		end
		
		-- If proffesions
		for _, POI in ipairs(POIs) do
			if (POI.iconAtlas) then
				groupPOI.iconAtlas = POI.iconAtlas
				break
			end
		end
	end

	return groupPOI
end
