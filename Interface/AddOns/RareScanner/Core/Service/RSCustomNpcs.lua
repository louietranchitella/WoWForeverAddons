-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local LibStub = _G.LibStub
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner", false)

local RSCustomNpcs = private.NewLib("RareScannerCustomNpcs")

-- RareScanner database libraries
local RSMapDB = private.ImportLib("RareScannerMapDB")
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSCollectionsDB = private.ImportLib("RareScannerCollectionsDB")

-- RareScanner general libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSUtils = private.ImportLib("RareScannerUtils")
local RSTooltipScanners = private.ImportLib("RareScannerTooltipScanners")
local RSRoutines = private.ImportLib("RareScannerRoutines")

-- RareScanner service libraries
local RSMinimap = private.ImportLib("RareScannerMinimap")
local RSProvider = private.ImportLib("RareScannerProvider")

RSCustomNpcs.NAME_TIMEOUT = 10 -- seconds without an answer of the server to know that a NPC doesn't exist
local NAME_CHECK_INTERVAL = 0.5

-- NPCs without zones: they aren't saved in the database until they have one
local drafts = {}

local function GetNpcLootText(npcID)
	local loot = RSNpcDB.GetCustomNpcLoot(npcID)
	return loot and table.concat(loot, ",") or nil
end

-- Everything that shows custom NPCs
local function RefreshNpcs()
	RSExplorerFrame:Refresh()
	RSMinimap.RefreshAllData(true)
	RSProvider.RefreshAllDataProviders()
end

-----------------------------------------------------------------------
-- Groups
-----------------------------------------------------------------------

local function CreateDefaultGroup()
	if (not RSNpcDB.GetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP)) then
		RSNpcDB.SetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP, AL["CUSTOM_NPC_GROUP_DEFAULT"])
	end
end

-- There is always at least one
function RSCustomNpcs.GetGroups()
	if (next(RSNpcDB.GetCustomNpcGroups()) == nil) then
		CreateDefaultGroup()
	end
	return RSNpcDB.GetCustomNpcGroups()
end

-- Returns the key of the group, that can already exist
function RSCustomNpcs.AddGroup(name)
	return RSNpcDB.GetCustomNpcGroupByValue(name) or RSNpcDB.AddCustomNpcGroup(name)
end

-- npcIDs of every group, with the ones that aren't saved yet
function RSCustomNpcs.GetNpcsByGroup()
	local npcsByGroup = {}
	for group, _ in pairs(RSCustomNpcs.GetGroups()) do
		npcsByGroup[group] = {}
	end

	local function AddNpc(npcID, group)
		group = group or RSConstants.DEFAULT_GROUP
		if (not npcsByGroup[group]) then
			CreateDefaultGroup()
			group = RSConstants.DEFAULT_GROUP
			npcsByGroup[group] = npcsByGroup[group] or {}
		end
		tinsert(npcsByGroup[group], npcID)
	end
	for npcID, npcInfo in pairs(RSNpcDB.GetAllCustomNpcInfo()) do
		AddNpc(npcID, npcInfo.group)
	end
	for npcID, npcInfo in pairs(drafts) do
		AddNpc(npcID, npcInfo.group)
	end
	return npcsByGroup
end

function RSCustomNpcs.DeleteGroup(group)
	for _, npcID in ipairs(RSCustomNpcs.GetNpcsByGroup()[group] or {}) do
		RSCustomNpcs.DeleteCustomNpc(npcID, true)
	end
	RSNpcDB.DeleteCustomNpcGroup(group)
	RSCustomNpcs.GetGroups()
	RefreshNpcs()
end

-----------------------------------------------------------------------
-- Functions to edit custom NPCs
-----------------------------------------------------------------------

local function GetOverlayText(overlay)
	local coordinates = {}
	for _, coordinate in ipairs(overlay or {}) do
		local x, y = strsplit("-", coordinate)
		if (tonumber(x) < 1) then
			x, y = string.sub(x, 3), string.sub(y, 3)
		end
		tinsert(coordinates, x.."-"..y)
	end
	return table.concat(coordinates, ",")
end

function RSCustomNpcs.IsSaved(npcID)
	return drafts[npcID] == nil
end

-- Information to edit: group, displayID, loot (texts), zones[mapID] and coordinates[mapID]. Nil if it isn't a custom NPC
function RSCustomNpcs.GetEditInfo(npcID)
	if (drafts[npcID]) then
		return drafts[npcID]
	end

	local npcInfo = RSNpcDB.GetCustomNpcInfo(npcID)
	if (not npcInfo) then
		return nil
	end

	local info = { group = npcInfo.group or RSConstants.DEFAULT_GROUP, loot = GetNpcLootText(npcID), zones = {}, coordinates = {} }
	if (npcInfo.displayID and npcInfo.displayID ~= 0) then
		info.displayID = tostring(npcInfo.displayID)
	end
	local zones = npcInfo.zoneID
	if (type(zones) ~= "table") then
		zones = { [zones] = npcInfo }
	end
	for mapID, zoneInfo in pairs(zones) do
		info.zones[mapID] = true
		info.coordinates[mapID] = GetOverlayText(zoneInfo.overlay)
	end
	return info
end

function RSCustomNpcs.AddCustomNpc(npcID, group)
	drafts[npcID] = { group = group, zones = {}, coordinates = {} }
end

local function SaveLoot(npcID, loot)
	local itemIDs = {}
	for itemID in string.gmatch(loot or "", "([^,]+)") do
		tinsert(itemIDs, tonumber(itemID))
	end
	RSNpcDB.SetCustomNpcLoot(npcID, #itemIDs > 0 and itemIDs or nil)
	RSCollectionsDB.UpdateEntityCollectibles(npcID, #itemIDs > 0 and itemIDs or nil, RSConstants.ITEM_SOURCE.NPC)
end

-- info: the one of GetEditInfo with its changes
function RSCustomNpcs.SaveCustomNpc(npcID, info)
	if (next(info.zones) == nil) then
		drafts[npcID] = info
		return
	end

	RSNpcDB.SetCustomNpcInfo(npcID, info)
	if ((info.loot or "") ~= (GetNpcLootText(npcID) or "")) then
		SaveLoot(npcID, info.loot)
	end
	drafts[npcID] = nil
	RefreshNpcs()
end

function RSCustomNpcs.DeleteZone(npcID, mapID)
	local info = RSCustomNpcs.GetEditInfo(npcID)
	info.zones[mapID] = nil
	info.coordinates[mapID] = nil
	if (RSCustomNpcs.IsSaved(npcID)) then
		-- Without zones it's removed from the database
		if (RSNpcDB.DeleteCustomNpcZone(npcID, mapID)) then
			RSGeneralDB.RemoveAlreadyFoundEntity(npcID, RSConstants.NPC_VIGNETTE)
			drafts[npcID] = info
		end
		RefreshNpcs()
	end
end

function RSCustomNpcs.DeleteCustomNpc(npcID, skipRefresh)
	npcID = tonumber(npcID)
	drafts[npcID] = nil
	if (not RSNpcDB.GetCustomNpcInfo(npcID)) then
		return
	end

	RSNpcDB.DeleteCustomNpcInfo(npcID)
	RSGeneralDB.RemoveAlreadyFoundEntity(npcID, RSConstants.NPC_VIGNETTE)
	RSCollectionsDB.UpdateEntityCollectibles(npcID, nil, RSConstants.ITEM_SOURCE.NPC)
	RSMinimap.HideIcon(npcID)
	if (not skipRefresh) then
		RefreshNpcs()
	end
end

-----------------------------------------------------------------------
-- Names of the NPCs
-----------------------------------------------------------------------

-- The server takes a while to return the NPCs that the client doesn't know, and it never answers for the ones that
-- don't exist. onResolved(entry, name): name is nil if it doesn't exist
local function ResolveNames(entries, onResolved, onFinish)
	local pending = entries
	local function CheckNames()
		local stillPending = {}
		local routine = RSRoutines.LoopIndexRoutineNew()
		routine:Init(
			function() return #pending end,
			function(_, index)
				local entry = pending[index]
				entry.startTime = entry.startTime or GetTime()
				local name = RSTooltipScanners.ReadNpcName(entry.npcID)
				if (name or GetTime() - entry.startTime >= RSCustomNpcs.NAME_TIMEOUT) then
					onResolved(entry, name)
				else
					tinsert(stillPending, entry)
				end
			end,
			function()
				pending = stillPending
				if (#pending > 0) then
					C_Timer.After(NAME_CHECK_INTERVAL, CheckNames)
				elseif (onFinish) then
					onFinish()
				end
			end
		)
		routine:Run()
	end
	CheckNames()
end

-- callback(name): nil if the server didn't return the NPC in NAME_TIMEOUT seconds
function RSCustomNpcs.FindNpcName(npcID, callback)
	ResolveNames({ { npcID = npcID } }, function(_, name) callback(name) end)
end

-----------------------------------------------------------------------
-- Functions to import
-----------------------------------------------------------------------

local function AddLineError(errorMessages, errorMessage)
	tinsert(errorMessages, string.format("|A:common-icon-redx:10:10::::|a %s", errorMessage))
end

local function GetSupportedMaps()
	local maps = {}
	for _, continentInfo in pairs(RSMapDB.GetContinents()) do
		for _, mapID in pairs(continentInfo.zones or {}) do
			maps[mapID] = true
		end
	end
	return maps
end

-- Returns the npcID (nil if it isn't valid), its information and the lines with the errors
local function ParseLine(s, supportedMaps)
	local npcErrorLines = {}
	local newNpcInfo = {}
	newNpcInfo.zones = {}
	newNpcInfo.items = {}
	
	-- Extracts params
	local npcID, mapCoordsString, lootString, displayID, groupName = strsplit(" ", s, 5)
	
	-- Validate NPCID
	local npcIDcorrect = false
	if (not npcID or strtrim(npcID) == '') then
		AddLineError(npcErrorLines, AL["CUSTOM_NPC_ERROR1_NPCID"])
	elseif (tonumber(npcID) == nil) then
		AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR2_NPCID"], npcID))
	elseif (not RSNpcDB.GetCustomNpcInfo(tonumber(npcID)) and RSNpcDB.GetInternalNpcInfo(tonumber(npcID))) then
		AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR4_NPCID"], npcID))
	else
		npcIDcorrect = true
	end
	
	-- Validate MAP_COORDS
	if (mapCoordsString) then
		-- Skip if asterisk
		if (strtrim(mapCoordsString) ~= '*') then
			-- Validate each set of MAPID:COORDS
			for mapIdCoords in string.gmatch(mapCoordsString, '([^|]+)') do
				local mapIDcorrect = false
				
				-- Validate MAPID
				local mapID, coords = strsplit(":", mapIdCoords, 2)
				if (not mapID or strtrim(mapID) == '') then
					AddLineError(npcErrorLines, AL["CUSTOM_NPC_ERROR1_MAPID"])
				elseif (tonumber(mapID) == nil or RSUtils.Contains(mapID,"%.")) then
					AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR2_MAPID"], mapID))
				else
					if (not supportedMaps[tonumber(mapID)]) then
						AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR3_MAPID"], mapID))
					else
						newNpcInfo.zones[mapID] = {}
						mapIDcorrect = true
					end
				end
				
				-- Validate COORDS
				if (coords) then
					for coord in string.gmatch(coords, '([^,]+)') do
						local x, y = strsplit("-", coord, 2)
						if (not x or strtrim(x) == '') then
							AddLineError(npcErrorLines, AL["CUSTOM_NPC_ERROR1_COORDX"])
						elseif (tonumber(x) == nil or RSUtils.Contains(x,"%.")) then
							AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR2_COORDX"], x))
						elseif (strlen(x) ~= 4) then
							AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR3_COORDX"], x))
						end
						if (not y or strtrim(y) == '') then
							AddLineError(npcErrorLines, AL["CUSTOM_NPC_ERROR1_COORDY"])
						elseif (tonumber(y) == nil or RSUtils.Contains(y,"%.")) then
							AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR2_COORDY"], y))
						elseif (strlen(y) ~= 4) then
							AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR3_COORDY"], y))
						end
					end
					
					if (mapIDcorrect) then
						if (not newNpcInfo.coordinates) then
							newNpcInfo.coordinates = {}
						end
						
						newNpcInfo.coordinates[mapID] = coords
					end
				end
			end
		else
			newNpcInfo.zones[RSConstants.ALL_ZONES_CUSTOM_NPC] = {}
		end
	else
		newNpcInfo.zones[RSConstants.ALL_ZONES_CUSTOM_NPC] = {}
	end
	
	-- Validate LOOT
	if (lootString) then
		-- Skip if asterisk
		if (strtrim(lootString) ~= '*') then
			-- Validate each ITEMID
			for itemID in string.gmatch(lootString, '([^,]+)') do
				if (not itemID or strtrim(itemID) == '') then
					AddLineError(npcErrorLines, AL["CUSTOM_NPC_ERROR1_ITEMID"])
				elseif (tonumber(itemID) == nil or RSUtils.Contains(itemID,"%.")) then
					AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR2_ITEMID"], itemID))
				else
					tinsert(newNpcInfo.items, tonumber(itemID))
				end
			end
		end
	end
	
	-- Validate DISPLAYID
	if (displayID) then
		-- Skip if asterisk
		if (strtrim(displayID) ~= '*') then
			if (tonumber(displayID) == nil or RSUtils.Contains(displayID,"%.")) then
				AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR1_DISPLAYID"], displayID))
			else
				newNpcInfo.displayID = displayID
			end
		end
	end
	
	-- Validate GROUP
	if (groupName) then
		-- Skip if asterisk
		if (strtrim(groupName) ~= '*') then
			if (strlen(strtrim(groupName)) > 20) then
				AddLineError(npcErrorLines, string.format(AL["CUSTOM_NPC_ERROR1_GROUP"], groupName))
			else
				-- Reuse if exists
				newNpcInfo.group = RSNpcDB.GetCustomNpcGroupByValue(groupName)
			end
		else
			newNpcInfo.group = RSConstants.DEFAULT_GROUP
			
			-- Adds default group if it was removed
			if (not RSNpcDB.GetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP)) then
				RSNpcDB.SetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP, AL["CUSTOM_NPC_GROUP_DEFAULT"])
			end
		end
	else
		newNpcInfo.group = RSConstants.DEFAULT_GROUP
		
		-- Adds default group if it was removed
		if (not RSNpcDB.GetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP)) then
			RSNpcDB.SetCustomNpcGroupByKey(RSConstants.DEFAULT_GROUP, AL["CUSTOM_NPC_GROUP_DEFAULT"])
		end
	end

	return npcIDcorrect and tonumber(npcID) or nil, newNpcInfo, npcErrorLines, groupName
end

local function SaveImportedNpc(entry)
	RSCustomNpcs.DeleteCustomNpc(entry.npcID, true)

	-- If the group doesn't exist, create it first
	local info = entry.info
	info.group = info.group or RSCustomNpcs.AddGroup(entry.groupName)
	RSNpcDB.SetCustomNpcInfo(entry.npcID, info)
	if (#info.items > 0) then
		RSNpcDB.SetCustomNpcLoot(entry.npcID, info.items)
		RSCollectionsDB.UpdateEntityCollectibles(entry.npcID, info.items, RSConstants.ITEM_SOURCE.NPC)
	end
end

-- onFinish(imported, errors): messages of the imported lines, and the lines with errors ({ line, messages })
-- onProgress(done, total): optional
function RSCustomNpcs.ImportNpcs(text, onFinish, onProgress)
	local lines = {}
	for s in string.gmatch(text or "", "[^\r\n]+") do
		s = strtrim(s)
		if (s ~= "" and not RSUtils.StartsWith(s, "#")) then
			tinsert(lines, s)
		end
	end

	local supportedMaps = GetSupportedMaps()
	local entries, errorsByLine, imported, numDone = {}, {}, {}, 0
	local function AddResult(index, errorLines)
		errorsByLine[index] = errorLines
		numDone = numDone + 1
		if (onProgress) then
			onProgress(numDone, #lines)
		end
	end

	local function ImportEntry(entry, name)
		if (not name) then
			AddLineError(entry.errors, string.format(AL["CUSTOM_NPC_ERROR3_NPCID"], entry.npcID))
		end
		if (#entry.errors == 0) then
			SaveImportedNpc(entry)
			tinsert(imported, string.format("|A:common-icon-checkmark:10:10::::|a %s", string.format(AL["CUSTOM_NPC_IMPORT_OK"], entry.line)))
			AddResult(entry.index)
		else
			AddResult(entry.index, entry.errors)
		end
	end

	local function Finish()
		local errors = {}
		for index = 1, #lines do
			if (errorsByLine[index]) then
				tinsert(errors, { line = lines[index], messages = errorsByLine[index] })
			end
		end
		if (#imported > 0) then
			RefreshNpcs()
		end
		onFinish(imported, errors)
	end

	local parseRoutine = RSRoutines.LoopIndexRoutineNew()
	parseRoutine:Init(
		function() return #lines end,
		function(_, index)
			local npcID, info, errorLines, groupName = ParseLine(lines[index], supportedMaps)
			if (npcID) then
				tinsert(entries, { index = index, line = lines[index], npcID = npcID, info = info, errors = errorLines, groupName = groupName })
			else
				AddResult(index, errorLines)
			end
		end,
		function()
			ResolveNames(entries, ImportEntry, Finish)
		end
	)
	parseRoutine:Run()
end

-----------------------------------------------------------------------
-- Functions to export
-----------------------------------------------------------------------

local function ExportGroupString(npcID)
	local npcInfo = RSNpcDB.GetCustomNpcInfo(tonumber(npcID))
	
	local groupName = ""
	if (npcInfo.group and npcInfo.group ~= RSConstants.DEFAULT_GROUP) then
		groupName = RSNpcDB.GetCustomNpcGroupByKey(npcInfo.group)
	end
	
	return groupName
end

local function ExportDisplayIdString(npcID)
	local npcInfo = RSNpcDB.GetCustomNpcInfo(tonumber(npcID))
	
	local displayID = ""
	if (npcInfo.displayID and npcInfo.displayID ~= 0) then
		displayID = npcInfo.displayID
	end
	
	return displayID
end

local function ExportLootString(npcID)
	local npcLoot = RSNpcDB.GetCustomNpcLoot(npcID)
	
	local lootString = ""
	if (npcLoot) then
		lootString = table.concat(npcLoot, ",")
	end
	
	return lootString
end

local function ExportMapCoordsString(npcID)
	local npcInfo = RSNpcDB.GetCustomNpcInfo(tonumber(npcID))
	
	local maps = {}
	if (type(npcInfo.zoneID) == "table") then
		for mapID, mapInfo in pairs (npcInfo.zoneID) do
			if (mapID == RSConstants.ALL_ZONES_CUSTOM_NPC) then
				maps = {}
				break
			elseif (mapInfo.overlay) then
				maps[mapID] = table.concat(mapInfo.overlay, ",")
			else
				maps[mapID] = ""
			end
		end
	else
		if (npcInfo.zoneID == RSConstants.ALL_ZONES_CUSTOM_NPC) then
			maps = {}
		elseif (npcInfo.overlay) then
			maps[npcInfo.zoneID] = table.concat(npcInfo.overlay, ",")
		else
			maps[npcInfo.zoneID] = ""
		end
	end
	
	local mapString = ""
	if (RSUtils.GetTableLength(maps) > 0) then
		local mapStrings = {}
		for mapID, coords in pairs(maps) do
			if (coords and coords ~= "") then
				tinsert(mapStrings, string.format("%s:%s", mapID, coords))
			else
				tinsert(mapStrings, mapID)
			end
		end
		mapString = table.concat(mapStrings, "|")
	end
	
	return mapString
end

function RSCustomNpcs.ExportCustomNpc(npcID)
	local npcInfo = RSNpcDB.GetCustomNpcInfo(tonumber(npcID))
	
	-- Export map/coords
	local mapString = ExportMapCoordsString(npcID)
	
	-- Export loot
	local lootString = ExportLootString(npcID)
	
	-- Export displayID
	local displayIdString = ExportDisplayIdString(npcID)
	
	-- Export group
	local groupString = ExportGroupString(npcID)
	
	local text = {}
	tinsert(text, npcID)
	
	if (mapString == "" and (lootString ~= "" or displayIdString ~= "" or groupString ~= "")) then
		tinsert(text, "*")
	else
		tinsert(text, mapString)
	end
	
	if (lootString == "" and (displayIdString ~= "" or groupString ~= "")) then
		tinsert(text, "*")
	else
		tinsert(text, lootString)
	end
	
	if (displayIdString == "" and groupString ~= "") then
		tinsert(text, "*")
	else
		tinsert(text, displayIdString)
	end
	
	tinsert(text, groupString)
	
	return strtrim(table.concat(text, " "))
end

function RSCustomNpcs.ExportCustomGroup(group)
	local text = {}
	for npcID, npcInfo in pairs (RSNpcDB.GetAllCustomNpcInfo()) do
		if ((not npcInfo.group and group == RSConstants.DEFAULT_GROUP) or (npcInfo.group == group)) then
			tinsert(text, RSCustomNpcs.ExportCustomNpc(npcID))
		end
	end
	
	if (RSUtils.GetTableLength(text) > 0) then
		return table.concat(text, "\n")
	end
	
	return ""
end