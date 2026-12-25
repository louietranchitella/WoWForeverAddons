-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSWanted = private.NewLib("RareScannerWanted")

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")

-- Ace libraries
local AceComm = LibStub("AceComm-3.0")
AceComm:Embed(RSWanted)

---============================================================================
-- Messages (items separated by "|", fields by ","). Lists go to the guild and the group, the rest are whispers:
--   W,version,time,hops,share,flags,npc.npc.npc[,owner]   wanted rares (hops: times relayed, flags: 1 = alerts of other maps, 2 = alerts of rares that nobody wants)
--   F,version,time,npc,map,x,y   the host found the rare (x, y from 0 to 1000)
--   R,version,npc,moves          the player asks the host for the invitation (moves: layer changes of the last hour)
--   D,version,npc                the player can't come: next player
--   N,version,npc,reason         the host can't invite the player (RSConstants.WANTED_REJECTION_*)
--   P,version                    where are you?
--   A,version,map                the zone map of the player
---============================================================================

local ITEM_SEPARATOR = "|"
local FIELD_SEPARATOR = ","
local NPC_SEPARATOR = "."
local ITEM_LIST = "W"

local MAX_MESSAGES_PER_SHARE = 3 -- messages sent to each channel in a share
local MAX_OWNER_LENGTH = 48

local initialized = false
local wasInGroup = false
local shareScheduled = false
local storedListsCount = 0 -- lists of the faction of the player (approximate between cleanings)
local cleanScheduled = false
local ownListChanged = false -- the list changed and it hasn't been shared yet
local needsEmptyShare = false -- the player removed the last rare of the list, so the empty list has to be shared once
local ownListShared = false -- the last own list that was sent was not empty
local lastGroupShareTime = nil
local renewTicker = nil
local relayTicker = nil
local lastGroupPresenceTime = nil
local RecordGroupPresence -- defined below

-- Errors in the communications never reach the player; after too many they are disabled
local errorCount = 0

local function RunProtected(func, ...)
	if (errorCount >= RSConstants.WANTED_COMM_MAX_ERRORS) then
		return
	end

	local isOk, errorMessage = pcall(func, ...)
	if (not isOk) then
		errorCount = errorCount + 1
		RSLogger:PrintDebugMessage(string.format("RSWanted: error en las comunicaciones (%s/%s): %s", errorCount, RSConstants.WANTED_COMM_MAX_ERRORS, tostring(errorMessage)))
	end
end

-- tonumber also accepts "nan" and "inf"
local function ParseNumber(text)
	local number = tonumber(text)
	if (number and number == number and number ~= math.huge and number ~= -math.huge and number == math.floor(number)) then
		return number
	end

	return nil
end

-- Forever names are "Name Surname": both words are joined with a hyphen
local function GetFullName(name)
	name = (name:gsub(" ", "-"))
	if (not name:find("-", 1, true)) then
		return name.."-"..(GetNormalizedRealmName and GetNormalizedRealmName() or "")
	end

	return name
end

local function GetOwnName()
	local name = GetUnitName("player", true)
	if (not name or issecretvalue(name)) then
		return nil
	end

	return GetFullName(name)
end

local function IsOwnName(name)
	local ownName = GetOwnName()
	return ownName ~= nil and GetFullName(name) == ownName
end

-- Lists are saved per faction of the receiver
local function GetFaction()
	local faction = UnitFactionGroup("player")
	return (faction and not issecretvalue(faction)) and faction or "Neutral"
end

local function GetLists(faction)
	if (not private.dbglobal) then
		return nil
	end

	if (not private.dbglobal.wanted) then
		private.dbglobal.wanted = {}
	end

	local wanted = private.dbglobal.wanted
	if (not wanted.factions) then
		wanted.factions = {}
	end

	faction = faction or GetFaction()
	if (not wanted.factions[faction]) then
		wanted.factions[faction] = {}
	end

	return wanted.factions[faction]
end

local function IsListAlive(list, now)
	return list.ts <= (now + RSConstants.WANTED_CLOCK_TOLERANCE_SECONDS) and (now - list.ts) <= RSConstants.WANTED_LIST_TTL_SECONDS
end

local function CleanFactionLists(lists)
	local now = GetServerTime()
	local count = 0
	for owner, list in pairs(lists) do
		if (type(list) ~= "table" or type(list.ts) ~= "number" or type(list.npcs) ~= "table" or not IsListAlive(list, now)) then
			lists[owner] = nil
		else
			count = count + 1
		end
	end

	if (count > RSConstants.WANTED_MAX_STORED_LISTS) then
		local owners = {}
		for owner, _ in pairs(lists) do
			table.insert(owners, owner)
		end
		table.sort(owners, function(a, b) return lists[a].ts < lists[b].ts end)

		for index = 1, count - RSConstants.WANTED_MAX_STORED_LISTS do
			lists[owners[index]] = nil
		end
		count = RSConstants.WANTED_MAX_STORED_LISTS
	end

	return count
end

function RSWanted.CleanLists()
	local wanted = private.dbglobal and private.dbglobal.wanted
	if (not wanted or not wanted.factions) then
		return
	end

	for faction, factionLists in pairs(wanted.factions) do
		if (type(factionLists) == "table") then
			local count = CleanFactionLists(factionLists)
			if (faction == GetFaction()) then
				storedListsCount = count
			end
		end
	end
end

local function ScheduleClean()
	if (cleanScheduled) then
		return
	end

	cleanScheduled = true
	C_Timer.After(RSConstants.WANTED_CLEAN_DELAY, function()
		cleanScheduled = false
		RunProtected(RSWanted.CleanLists)
	end)
end

-- The owners of relayed lists can be invented, so the ones that sent their own list go first
local function SortCandidates(players)
	table.sort(players, function(a, b)
		if (a.direct ~= b.direct) then
			return a.direct
		end

		return a.ts > b.ts
	end)
end

local function HasFlag(flags, flag)
	return ((flags or 0) % (flag * 2)) >= flag
end

function RSWanted.GetInterestedPlayers(npcID)
	local players = {}
	local lists = GetLists()
	if (not lists or not RSConfigDB.IsWantedEnabled()) then
		return players
	end

	local now = GetServerTime()
	for owner, list in pairs(lists) do
		if (IsListAlive(list, now) and not IsOwnName(owner)) then
			for _, listedNpcID in ipairs(list.npcs) do
				if (listedNpcID == npcID) then
					table.insert(players, { name = owner, ts = list.ts, flags = list.flags or 0, direct = list.direct ~= nil })
					break
				end
			end
		end
	end

	SortCandidates(players)
	return players
end

function RSWanted.GetUnwantedPlayers()
	local players = {}
	local lists = GetLists()
	if (not lists or not RSConfigDB.IsWantedEnabled()) then
		return players
	end

	local now = GetServerTime()
	for owner, list in pairs(lists) do
		if (IsListAlive(list, now) and not IsOwnName(owner) and HasFlag(list.flags, RSConstants.WANTED_FLAG_NOTIFY_UNWANTED)) then
			table.insert(players, { name = owner, ts = list.ts, flags = list.flags, direct = list.direct ~= nil })
		end
	end

	SortCandidates(players)
	return players
end

local function GetGroupDistribution()
	if (IsInGroup(LE_PARTY_CATEGORY_INSTANCE)) then
		return "INSTANCE_CHAT"
	elseif (IsInRaid()) then
		return "RAID"
	elseif (IsInGroup()) then
		return "PARTY"
	end

	return nil
end

local function GetAllDistributions()
	local distributions = {}
	if (IsInGuild()) then
		table.insert(distributions, "GUILD")
	end

	local groupDistribution = GetGroupDistribution()
	if (groupDistribution) then
		table.insert(distributions, groupDistribution)
	end

	return distributions
end

local function GetGroupDistributions()
	local groupDistribution = GetGroupDistribution()
	return groupDistribution and { groupDistribution } or {}
end

local function IsChatLocked()
	return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
end

local function IsSendingRestricted()
	return InCombatLockdown() or IsChatLocked()
end

local function GetOwnFlags()
	local flags = 0
	if (RSConfigDB.IsWantedNotifyOtherMap()) then
		flags = flags + RSConstants.WANTED_FLAG_NOTIFY_OTHER_MAP
	end
	if (RSConfigDB.IsWantedNotifyUnwanted()) then
		flags = flags + RSConstants.WANTED_FLAG_NOTIFY_UNWANTED
	end

	return flags
end

local function BuildOwnItems()
	local npcIDs = RSConfigDB.GetWantedNpcs()
	if (#npcIDs == 0 and not needsEmptyShare and not RSConfigDB.IsWantedNotifyUnwanted()) then
		return {}
	end

	return { string.format("%s,%d,%d,%d,%d,%d,%s", ITEM_LIST, RSConstants.WANTED_MESSAGE_VERSION, GetServerTime(), 0, 1, GetOwnFlags(), table.concat(npcIDs, NPC_SEPARATOR)) }
end

-- A list heard recently is not relayed again
local function BuildRelayItems()
	local items = {}
	local lists = GetLists()
	if (not lists) then
		return items
	end

	local now = GetServerTime()
	local candidates = {}
	for owner, list in pairs(lists) do
		if (IsListAlive(list, now) and (#list.npcs > 0 or list.flags >= RSConstants.WANTED_FLAG_NOTIFY_UNWANTED) and list.share and list.hops < RSConstants.WANTED_MAX_HOPS
			and (now - (list.at or 0)) >= (RSConstants.WANTED_COMM_RELAY_SECONDS / 2)) then
			table.insert(candidates, owner)
		end
	end
	table.sort(candidates, function(a, b) return lists[a].ts > lists[b].ts end)

	for index = 1, math.min(#candidates, RSConstants.WANTED_COMM_RELAY_MAX_LISTS) do
		local owner = candidates[index]
		local list = lists[owner]
		table.insert(items, string.format("%s,%d,%d,%d,%d,%d,%s,%s", ITEM_LIST, RSConstants.WANTED_MESSAGE_VERSION, list.ts, list.hops + 1, 1, list.flags, table.concat(list.npcs, NPC_SEPARATOR), owner))
	end

	return items
end

local function GetOwnAndRelayItems()
	local items = BuildOwnItems()
	for _, item in ipairs(BuildRelayItems()) do
		table.insert(items, item)
	end

	return items
end

local function SendItems(items, distributions)
	local messages = {}
	local current = {}
	local length = 0
	for _, text in ipairs(items) do
		if (#current > 0 and length + #text + 1 > RSConstants.WANTED_COMM_MAX_LENGTH) then
			table.insert(messages, table.concat(current, ITEM_SEPARATOR))
			current = {}
			length = 0
		end

		table.insert(current, text)
		length = length + #text + 1
	end

	if (#current > 0) then
		table.insert(messages, table.concat(current, ITEM_SEPARATOR))
	end

	for _, distribution in ipairs(distributions) do
		for index, message in ipairs(messages) do
			if (index > MAX_MESSAGES_PER_SHARE) then
				break
			end

			RSWanted:SendCommMessage(RSConstants.WANTED_COMM_PREFIX, message, distribution, nil, "BULK")
		end
	end
end

local function ShareWhenPossible(getItems, getDistributions, attempt)
	attempt = attempt or 1
	if (not RSConfigDB.IsWantedEnabled()) then
		return
	end

	if (IsSendingRestricted()) then
		if (attempt < RSConstants.WANTED_COMM_MAX_RETRIES) then
			C_Timer.After(RSConstants.WANTED_COMM_RETRY_SECONDS, function()
				RunProtected(ShareWhenPossible, getItems, getDistributions, attempt + 1)
			end)
		end
		return
	end

	local distributions = getDistributions()
	if (#distributions == 0) then
		return
	end

	local items = getItems()
	if (#items == 0) then
		return
	end

	if (getItems ~= BuildRelayItems and getDistributions == GetAllDistributions) then
		needsEmptyShare = false
		ownListShared = #RSConfigDB.GetWantedNpcs() > 0 or RSConfigDB.IsWantedNotifyUnwanted()
	end
	SendItems(items, distributions)
end

-- Changes are shared some seconds after closing the explorer, so they go together
local function ScheduleOwnShare()
	if (shareScheduled) then
		return
	end

	shareScheduled = true
	local delay = RSConstants.WANTED_COMM_CHANGE_DELAY + (math.random() * RSConstants.WANTED_COMM_SEND_JITTER)
	C_Timer.After(delay, function()
		shareScheduled = false
		ownListChanged = false
		RunProtected(ShareWhenPossible, BuildOwnItems, GetAllDistributions)
	end)
end

function RSWanted.OnOwnListChanged()
	ownListChanged = true
	needsEmptyShare = RSConfigDB.GetWantedNpcsCount() == 0
end

function RSWanted.ShareOwnChanges()
	if (ownListChanged and initialized and RSConfigDB.IsWantedEnabled()) then
		ScheduleOwnShare()
	end
end

local itemsReceivedBySender = {}

local function IsSenderAllowed(sender, itemCount)
	local now = GetTime()
	local senderInfo = itemsReceivedBySender[sender]
	if (not senderInfo or (now - senderInfo.startTime) >= 60) then
		senderInfo = { startTime = now, count = 0 }
		itemsReceivedBySender[sender] = senderInfo
	end

	if (senderInfo.count + itemCount > RSConstants.WANTED_COMM_MAX_ITEMS_PER_MINUTE) then
		return false
	end

	senderInfo.count = senderInfo.count + itemCount
	return true
end

local globalWindowStart = 0
local globalItemsCount = 0

local function IsGlobalLimitAllowed(itemCount)
	local now = GetTime()
	if ((now - globalWindowStart) >= 1) then
		globalWindowStart = now
		globalItemsCount = 0
	end

	if (globalItemsCount + itemCount > RSConstants.WANTED_COMM_MAX_ITEMS_PER_SECOND) then
		return false
	end

	globalItemsCount = globalItemsCount + itemCount
	return true
end

-- A list with more than RSConstants.WANTED_MAX_NPCS rares is rejected as a whole
local function ParseNpcs(text)
	local npcIDs = {}
	if (text == nil or text == "") then
		return npcIDs
	end

	local seen = {}
	local fields = { strsplit(NPC_SEPARATOR, text) }
	if (#fields > RSConstants.WANTED_MAX_NPCS) then
		return nil
	end

	for _, field in ipairs(fields) do
		local npcID = ParseNumber(field)
		if (not npcID or npcID <= 0) then
			return nil
		end

		local npcInfo = RSNpcDB.GetInternalNpcInfo(npcID)
		if (npcInfo and not npcInfo.custom and not seen[npcID]) then
			seen[npcID] = true
			table.insert(npcIDs, npcID)
		end
	end

	table.sort(npcIDs)
	return npcIDs
end

local function ReceiveListItem(sender, fields, distribution)
	local version = ParseNumber(fields[2])
	local timestamp = ParseNumber(fields[3])
	local hops = ParseNumber(fields[4])
	if (version ~= RSConstants.WANTED_MESSAGE_VERSION or not timestamp or not hops or hops < 0 or hops > RSConstants.WANTED_MAX_HOPS) then
		return
	end

	if (hops == 0 and distribution ~= "GUILD") then
		RecordGroupPresence(sender)
	end

	if (fields[5] ~= "0" and fields[5] ~= "1") then
		return
	end
	local share = fields[5] == "1"

	local flags = ParseNumber(fields[6])
	if (not flags or flags < 0 or flags > RSConstants.WANTED_FLAGS_MAX) then
		return
	end

	local npcIDs = ParseNpcs(fields[7])
	if (not npcIDs) then
		return
	end

	local owner
	if (hops == 0) then
		owner = GetFullName(sender)
	else
		owner = fields[8]
		if (not owner or owner == "" or #owner > MAX_OWNER_LENGTH) then
			return
		end
		owner = GetFullName(owner)
	end

	if (#owner > MAX_OWNER_LENGTH or IsOwnName(owner)) then
		return
	end

	local now = GetServerTime()
	local list = { ts = timestamp, npcs = npcIDs, hops = hops, share = share, flags = flags, at = now }
	if (not IsListAlive(list, now)) then
		return
	end

	local lists = GetLists()
	if (not lists) then
		return
	end

	-- A relayed list comes from the past
	if (hops > 0 and timestamp > now) then
		return
	end

	-- An empty list is kept so an older copy doesn't bring the owner back
	local existing = lists[owner]
	if (existing and existing.ts > timestamp) then
		return
	end

	-- Same list again: it is only marked as heard
	if (existing and existing.ts == timestamp) then
		existing.at = now
		existing.hops = math.min(existing.hops, hops)
		if (hops == 0) then
			existing.direct = now
		end
		return
	end

	-- A relayed list doesn't replace one that the owner sent to us recently
	if (hops > 0 and existing and existing.direct and (now - existing.direct) < (RSConstants.WANTED_COMM_RENEW_SECONDS * 2)) then
		return
	end

	list.direct = hops == 0 and now or nil
	lists[owner] = list
	if (not existing) then
		storedListsCount = storedListsCount + 1
		if (storedListsCount > RSConstants.WANTED_MAX_STORED_LISTS) then
			ScheduleClean()
		end
	end
end

local ITEM_FOUND = "F"
local ITEM_REQUEST = "R"
local ITEM_REJECT = "N"
local ITEM_UNAVAILABLE = "D"

local notifiedNpcs = {} -- [npcID] = GetTime() of the last time that the host notified the rare
local pendingInvites = {} -- [fullName] = GetTime() of invitations that may not have been answered yet
local offlineUntil = {} -- [fullName] = GetTime() until a player that wasn't online is not whispered again
local whisperTimes = {} -- GetTime() of the whispers of the last minute (F, R and N)
local presenceWhisperTimes = {} -- the same for the presence (P and A), with its own limit
local checkedNpcs = {} -- [npcID] = GetTime() of the last time that a rare found was evaluated
local lastWhispered = {} -- [fullName] = GetTime() of the last whisper, to recognize the answer of the game when the player is offline
local requests = {} -- [hostFullName.."|"..npcID] = GetTime() of the invitations that the player asked for
local seenOffers = {} -- [hostFullName.."|"..npcID] = GetTime() of the alerts shown
local hostInvite = nil -- { host, at } invitation that the player asked for
local hostJoinedAt = nil -- GetTime() when the player joined his group

local queues = {} -- [npcID] = { names, index, current = { name, fullName, turnAt, requestedAt, invitedAt, joinedAt } }
local inviteTimes = {} -- GetTime() of the invitations of the host
local blockedUntil = {} -- [fullName] = GetTime() until a player that moved the host can be invited
local hostWatch = nil -- { guest, npcID, at, zone } guest that just joined
local SkipPlayer -- defined below

---============================================================================
-- Layer changes of the last hour: only joining the group of a host counts (crossing zones also fires SHARD_TRANSFER)
---============================================================================

local function GetMoves()
	if (not private.dbchar) then
		return {}
	end

	local moves = private.dbchar.wantedMoves
	if (type(moves) ~= "table") then
		moves = {}
		private.dbchar.wantedMoves = moves
	end

	local now = time()
	for index = #moves, 1, -1 do
		if (type(moves[index]) ~= "number" or (now - moves[index]) >= RSConstants.WANTED_MOVES_WINDOW_SECONDS) then
			table.remove(moves, index)
		end
	end

	return moves
end

function RSWanted.GetUsedMoves()
	return #GetMoves()
end

function RSWanted.GetMovesWait()
	local moves = GetMoves()
	if (#moves < RSConstants.WANTED_MOVES_SAFE) then
		return 0
	end

	table.sort(moves)
	return math.max(0, moves[#moves - RSConstants.WANTED_MOVES_SAFE + 1] + RSConstants.WANTED_MOVES_WINDOW_SECONDS - time())
end

local function RecordMove()
	local moves = GetMoves()
	table.insert(moves, time())
	RSLogger:PrintDebugMessage(string.format("RSWanted: cambio de capa al unirse al grupo del anfitrion (%s en la ultima hora)", #moves))
end

-- The game refused to move the player
local function MarkMovesFull()
	local moves = GetMoves()
	while (#moves < RSConstants.WANTED_MOVES_SAFE) do
		table.insert(moves, time())
	end
end

local function IsInCombat()
	return InCombatLockdown() or UnitAffectingCombat("player")
end

local function GetWhisperTarget(name)
	return (name:gsub(" ", "-"))
end

local function GetPopup()
	return private.ImportLib("RareScannerWantedPopup")
end

local function IsIgnored(name)
	local spaced = name:gsub("-", " ")
	for _, variant in ipairs({ name, spaced }) do
		local ok, ignored = pcall(C_FriendList.IsIgnored, variant)
		if (ok and ignored == true) then
			return true
		end
	end

	return false
end

-- A rare in a cave or a building belongs to its zone
local function GetZoneMapID(mapID)
	if (not mapID or issecretvalue(mapID)) then
		return nil
	end

	if (mapID <= 0 or not C_Map or not C_Map.GetMapInfo) then
		return mapID
	end

	local zoneType = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
	local current = mapID
	for _ = 1, 6 do
		local info = C_Map.GetMapInfo(current)
		if (not info or issecretvalue(info.mapType) or type(info.mapType) ~= "number") then
			break
		end

		if (info.mapType == zoneType) then
			return current
		end

		local parentMapID = info.parentMapID
		if (info.mapType < zoneType or issecretvalue(parentMapID) or type(parentMapID) ~= "number" or parentMapID <= 0) then
			break
		end
		current = parentMapID
	end

	return mapID
end

-- The rare can be in a map inside the zone, with other coordinates
local function GetZonePosition(mapID, zoneMapID, x, y)
	if (mapID == zoneMapID) then
		return x, y
	end

	local isOk, zoneX, zoneY = pcall(function()
		local continentID, worldPosition = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
		if (not continentID or not worldPosition) then
			return nil
		end

		local _, mapPosition = C_Map.GetMapPosFromWorldPos(continentID, worldPosition, zoneMapID)
		if (not mapPosition) then
			return nil
		end

		return mapPosition:GetXY()
	end)

	if (isOk and zoneX and zoneY and zoneX >= 0 and zoneX <= 1 and zoneY >= 0 and zoneY <= 1) then
		return zoneX, zoneY
	end

	return x, y
end

-- Presence whispers have their own limit so they don't take the places of the important ones
local function SendWhisper(name, text, isPresence)
	-- A host in combat must be able to notify
	if (IsChatLocked()) then
		return false
	end

	local times = isPresence and presenceWhisperTimes or whisperTimes
	local limit = isPresence and RSConstants.WANTED_PRESENCE_MAX_WHISPERS_PER_MINUTE or RSConstants.WANTED_HOST_MAX_WHISPERS_PER_MINUTE
	local now = GetTime()
	while (times[1] and (now - times[1]) >= 60) do
		table.remove(times, 1)
	end

	if (#times >= limit) then
		return false
	end

	table.insert(times, now)
	lastWhispered[GetFullName(name)] = now
	RSWanted:SendCommMessage(RSConstants.WANTED_COMM_PREFIX, text, "WHISPER", GetWhisperTarget(name), "NORMAL")
	return true
end

-- Declined invitation: next player (the message is not hidden)
local declinePattern = nil
local function CheckDeclined(message)
	local name = declinePattern and message:match(declinePattern)
	if (name) then
		local fullName = GetFullName(name)
		pendingInvites[fullName] = nil
		SkipPlayer(fullName)
	end
end

-- The game answers "No player named ..." if the target is offline: it is hidden if we just whispered him
local notFoundPattern = nil
local function HideNotFoundMessage(_, _, message)
	if (not initialized or not notFoundPattern or issecretvalue(message) or type(message) ~= "string") then
		return false
	end

	pcall(CheckDeclined, message)

	local name = message:match(notFoundPattern)
	if (name) then
		local fullName = GetFullName(name)
		local whisperedAt = lastWhispered[fullName]
		if (whisperedAt and (GetTime() - whisperedAt) < 10) then
			offlineUntil[fullName] = GetTime() + RSConstants.WANTED_HOST_PLAYER_OFFLINE_SECONDS
			pcall(SkipPlayer, fullName)
			return true
		end
	end

	return false
end

local isChatFilterAdded = false
local function AddChatFilter()
	if (isChatFilterAdded or not ERR_CHAT_PLAYER_NOT_FOUND_S) then
		return
	end

	local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if (not addFilter) then
		return
	end

	local escaped = ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	notFoundPattern = "^"..escaped:gsub("%%%%s", "(.+)").."$"
	if (ERR_DECLINE_GROUP_S) then
		local escapedDecline = ERR_DECLINE_GROUP_S:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
		declinePattern = "^"..escapedDecline:gsub("%%%%s", "(.+)").."$"
	end
	addFilter("CHAT_MSG_SYSTEM", HideNotFoundMessage)
	isChatFilterAdded = true
end

local function IsInMyGroup(name)
	if (not IsInGroup()) then
		return false
	end

	local fullName = GetFullName(name)
	local unitPrefix = IsInRaid() and "raid" or "party"
	for index = 1, GetNumGroupMembers() do
		local unit = unitPrefix..index
		if (UnitExists(unit)) then
			local unitName = GetUnitName(unit, true)
			if (unitName and not issecretvalue(unitName) and GetFullName(unitName) == fullName) then
				return true
			end
		end
	end

	return false
end

local function CountPendingInvites()
	local now = GetTime()
	local count = 0
	for fullName, invitedTime in pairs(pendingInvites) do
		if ((now - invitedTime) >= RSConstants.WANTED_INVITE_PENDING_SECONDS or IsInMyGroup(fullName)) then
			pendingInvites[fullName] = nil
		else
			count = count + 1
		end
	end

	return count
end

local function CanInvite()
	if (IsInGroup()) then
		local isOnlyInstanceGroup = IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME)
		if (IsInRaid() or isOnlyInstanceGroup or not UnitIsGroupLeader("player")) then
			return false, RSConstants.WANTED_REJECTION_NOT_LEADER
		end
	end

	local members = math.max(1, GetNumGroupMembers())
	if ((members + CountPendingInvites()) >= RSConstants.WANTED_GROUP_MAX_MEMBERS) then
		return false, RSConstants.WANTED_REJECTION_GROUP_FULL
	end

	return true
end

local ITEM_PROBE = "P"
local ITEM_ANSWER = "A"

local presence = {} -- [fullName] = { map = zone map, at = GetTime() } answers to the probes
local probedAt = {} -- [fullName] = GetTime() of the last probe
local answeredAt = {} -- [fullName] = GetTime() of the last answer
local refreshScheduled = false
local presenceTicker = nil

local function GetMapZoneName(zoneMapID)
	local info = zoneMapID and C_Map.GetMapInfo(zoneMapID)
	if (info and info.name and not issecretvalue(info.name)) then
		return info.name
	end

	return nil
end

local function GetGuildMembers()
	local members = {}
	if (not IsInGuild() or not GetNumGuildMembers or not GetGuildRosterInfo) then
		return members
	end

	for index = 1, GetNumGuildMembers() do
		local isOk, name, _, _, _, _, zone, _, _, online = pcall(GetGuildRosterInfo, index)
		if (isOk and name and not issecretvalue(name)) then
			members[GetFullName(name)] = {
				online = (online == true or online == 1),
				zone = (zone and not issecretvalue(zone) and zone ~= "") and zone or nil
			}
		end
	end

	return members
end

local function GetPresenceState(fullName, zoneMapID, zoneName, guildMembers, now)
	local guildMember = guildMembers[fullName]
	if (guildMember) then
		if (not guildMember.online) then
			return "offline"
		elseif (not guildMember.zone or not zoneName) then
			return "unknown"
		end

		return guildMember.zone == zoneName and "same" or "other"
	end

	if (offlineUntil[fullName] and offlineUntil[fullName] > now) then
		return "offline"
	end

	local entry = presence[fullName]
	if (entry and (now - entry.at) <= (entry.ttl or RSConstants.WANTED_PRESENCE_TTL_SECONDS)) then
		-- In an instance
		if (entry.map == 0) then
			return "busy"
		end

		if (not entry.map) then
			return "unknown"
		end

		return entry.map == zoneMapID and "same" or "other"
	end

	return "unknown"
end

local function RefreshPresence()
	if (not initialized or not RSConfigDB.IsWantedEnabled() or IsSendingRestricted() or IsInInstance()) then
		return
	end

	local mapID = C_Map.GetBestMapForUnit("player")
	local lists = GetLists()
	if (not mapID or not lists or next(lists) == nil) then
		return
	end

	local requestRoster = (C_GuildInfo and C_GuildInfo.GuildRoster) or GuildRoster
	if (IsInGuild() and requestRoster) then
		pcall(requestRoster)
	end

	local guildMembers = GetGuildMembers()
	local now = GetTime()
	local serverNow = GetServerTime()
	local owners = {}
	for owner, list in pairs(lists) do
		if (IsListAlive(list, serverNow) and list.direct and not guildMembers[owner] and not IsOwnName(owner)) then
			for _, listedNpcID in ipairs(list.npcs) do
				if (RSNpcDB.IsInternalNpcInMap(listedNpcID, mapID, true)) then
					table.insert(owners, { name = owner, ts = list.ts })
					break
				end
			end
		end
	end
	table.sort(owners, function(a, b) return a.ts > b.ts end)

	local text = string.format("%s,%d", ITEM_PROBE, RSConstants.WANTED_MESSAGE_VERSION)
	local sent = 0
	for _, owner in ipairs(owners) do
		if (sent >= RSConstants.WANTED_PROBE_MAX_PER_REFRESH) then
			break
		end

		local isOffline = offlineUntil[owner.name] and offlineUntil[owner.name] > now
		local isRecent = probedAt[owner.name] and (now - probedAt[owner.name]) < RSConstants.WANTED_PROBE_COOLDOWN_SECONDS
		local isKnown = presence[owner.name] and (now - presence[owner.name].at) < RSConstants.WANTED_PROBE_COOLDOWN_SECONDS
		if (not isOffline and not isRecent and not isKnown and not IsInMyGroup(owner.name) and not IsIgnored(owner.name)) then
			if (not SendWhisper(owner.name, text, true)) then
				break
			end

			probedAt[owner.name] = now
			sent = sent + 1
		end
	end
end

-- Kept after leaving the group, so a rare found soon after can still notify them
RecordGroupPresence = function(onlyName)
	if (not IsInGroup() or IsInInstance()) then
		return
	end

	local onlyFullName = onlyName and GetFullName(onlyName) or nil
	local unitPrefix = IsInRaid() and "raid" or "party"
	local now = GetTime()
	for index = 1, GetNumGroupMembers() do
		local unit = unitPrefix..index
		if (UnitExists(unit) and not UnitIsUnit(unit, "player")) then
			local unitName = GetUnitName(unit, true)
			if (unitName and not issecretvalue(unitName)) then
				local fullName = GetFullName(unitName)
				if ((not onlyFullName or onlyFullName == fullName) and UnitIsConnected(unit)) then
					local mapID = C_Map.GetBestMapForUnit(unit)
					presence[fullName] = {
						map = (mapID and not issecretvalue(mapID)) and GetZoneMapID(mapID) or nil,
						at = now,
						ttl = RSConstants.WANTED_PRESENCE_GROUP_TTL_SECONDS
					}
					offlineUntil[fullName] = nil
				end
			end
		end
	end
end

local function UpdatePresence()
	RecordGroupPresence()
	RefreshPresence()
end

function RSWanted.OnZoneChanged()
	if (not initialized or refreshScheduled) then
		return
	end

	refreshScheduled = true
	C_Timer.After(RSConstants.WANTED_ZONE_REFRESH_DELAY_SECONDS + (math.random() * RSConstants.WANTED_COMM_SEND_JITTER), function()
		refreshScheduled = false
		RunProtected(UpdatePresence)
	end)
end

local function ReceiveProbe(sender, fields)
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION) then
		return
	end

	if (RSConfigDB.GetWantedNpcsCount() == 0 and not RSConfigDB.IsWantedNotifyUnwanted()) then
		return
	end

	local fullName = GetFullName(sender)
	local now = GetTime()
	if (answeredAt[fullName] and (now - answeredAt[fullName]) < RSConstants.WANTED_PROBE_ANSWER_COOLDOWN_SECONDS) then
		return
	end

	-- 0 tells that the player can't be notified (instance or group)
	local busy = IsInInstance() or IsInGroup()
	local zoneMapID = busy and 0 or GetZoneMapID(C_Map.GetBestMapForUnit("player"))
	if (not zoneMapID or (zoneMapID <= 0 and not busy) or IsIgnored(sender)) then
		return
	end

	if (SendWhisper(sender, string.format("%s,%d,%d", ITEM_ANSWER, RSConstants.WANTED_MESSAGE_VERSION, zoneMapID), true)) then
		answeredAt[fullName] = now
	end
end

local function ReceiveAnswer(sender, fields)
	local mapID = ParseNumber(fields[3])
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION or not mapID or mapID < 0) then
		return
	end

	local fullName = GetFullName(sender)
	if (not probedAt[fullName] or (GetTime() - probedAt[fullName]) > RSConstants.WANTED_PROBE_ANSWER_WINDOW_SECONDS) then
		return
	end

	presence[fullName] = { map = mapID, at = GetTime() }
end

---============================================================================
-- Host: the players are notified one by one, and the first one that joins is the guest of the rare
---============================================================================

local function SendRejection(name, npcID, reason)
	SendWhisper(name, string.format("%s,%d,%d,%d", ITEM_REJECT, RSConstants.WANTED_MESSAGE_VERSION, npcID, reason))
end

local function CountRecentInvites(now)
	while (inviteTimes[1] and (now - inviteTimes[1]) >= RSConstants.WANTED_HOST_INVITES_WINDOW_SECONDS) do
		table.remove(inviteTimes, 1)
	end

	return #inviteTimes
end

local function StopQueue(queue)
	if (queues[queue.npcID] == queue) then
		queues[queue.npcID] = nil
	end
	queue.token = queue.token + 1
end

local NotifyNext -- defined below

local function StartTurnTimer(queue, seconds)
	queue.token = queue.token + 1
	local token = queue.token
	C_Timer.After(seconds, function()
		if (queues[queue.npcID] == queue and queue.token == token) then
			RunProtected(NotifyNext, queue)
		end
	end)
end

NotifyNext = function(queue)
	queue.current = nil
	if (not initialized or not RSConfigDB.IsWantedEnabled() or not CanInvite()) then
		StopQueue(queue)
		return
	end

	local now = GetTime()
	while (queue.index < #queue.names) do
		queue.index = queue.index + 1
		local name = queue.names[queue.index]
		local fullName = GetFullName(name)
		local isOffline = offlineUntil[fullName] and offlineUntil[fullName] > now
		local isBlocked = blockedUntil[fullName] and blockedUntil[fullName] > now
		if (not IsInMyGroup(name) and not isOffline and not isBlocked and SendWhisper(name, queue.text)) then
			queue.current = { name = name, fullName = fullName, turnAt = now }
			StartTurnTimer(queue, RSConstants.WANTED_HOST_TURN_SECONDS)
			return
		end
	end

	StopQueue(queue)

	-- Everybody was asked and nobody can come
	if (queue.waitShown) then
		RSLogger:PrintMessage(string.format(AL["WANTED_HOST_NOBODY"], RSNpcDB.GetNpcName(queue.npcID) or tostring(queue.npcID)))
	end
end

SkipPlayer = function(fullName)
	for _, queue in pairs(queues) do
		local current = queue.current
		if (current and current.fullName == fullName and not current.joinedAt) then
			RunProtected(NotifyNext, queue)
		end
	end
end

local function NotifyRareFound(npcID, mapID, x, y)
	if (IsInInstance()) then
		return
	end

	-- A rare the host wants is for him
	if (RSConfigDB.IsNpcWanted(npcID)) then
		return
	end

	local npcInfo = RSNpcDB.GetInternalNpcInfo(npcID)
	if (not npcInfo or npcInfo.custom) then
		return
	end

	if (not mapID or mapID <= 0 or not x or not y or x < 0 or y < 0 or x > 1 or y > 1) then
		return
	end

	local now = GetTime()
	if (queues[npcID] or (notifiedNpcs[npcID] and (now - notifiedNpcs[npcID]) < RSConstants.WANTED_HOST_NPC_COOLDOWN_SECONDS)) then
		return
	end

	-- Once the alerts are sent the host can fight: inviting works in combat
	if (IsChatLocked() or IsInCombat() or not CanInvite()) then
		return
	end

	-- The rare keeps showing up: it is evaluated once in a while
	if (checkedNpcs[npcID] and (now - checkedNpcs[npcID]) < RSConstants.WANTED_HOST_CHECK_COOLDOWN_SECONDS) then
		return
	end
	checkedNpcs[npcID] = now

	-- Players that want it go first, then the ones that want alerts of rares that nobody wants
	local candidates = RSWanted.GetInterestedPlayers(npcID)
	local isUnwanted = false
	if (#candidates == 0 and RSConfigDB.IsWantedHostUnwanted()) then
		candidates = RSWanted.GetUnwantedPlayers()
		isUnwanted = true
	end

	if (#candidates == 0) then
		return
	end

	-- Same map first, then unknown, other maps (only with the flag) at the end
	local zoneMapID = GetZoneMapID(mapID)
	local zoneName = GetMapZoneName(zoneMapID)
	local guildMembers = GetGuildMembers()
	local sameMap = {}
	local unknown = {}
	local otherMap = {}
	for _, candidate in ipairs(candidates) do
		if (not IsInMyGroup(candidate.name) and not IsIgnored(candidate.name)) then
			local state = GetPresenceState(GetFullName(candidate.name), zoneMapID, zoneName, guildMembers, now)
			if (state == "same") then
				table.insert(sameMap, candidate.name)
			elseif (isUnwanted) then
				-- Rares that nobody wants are only for the players of the same map
			elseif (state == "unknown") then
				table.insert(unknown, candidate.name)
			elseif (state == "other" and HasFlag(candidate.flags, RSConstants.WANTED_FLAG_NOTIFY_OTHER_MAP)) then
				table.insert(otherMap, candidate.name)
			end
		end
	end

	local names = {}
	for _, group in ipairs({ sameMap, unknown, otherMap }) do
		for _, name in ipairs(group) do
			if (#names < RSConstants.WANTED_HOST_MAX_NOTIFIED) then
				table.insert(names, name)
			end
		end
	end

	if (#names == 0) then
		return
	end

	notifiedNpcs[npcID] = now
	local zoneX, zoneY = GetZonePosition(mapID, zoneMapID, x, y)
	local text = string.format("%s,%d,%d,%d,%d,%d,%d", ITEM_FOUND, RSConstants.WANTED_MESSAGE_VERSION, GetServerTime(), npcID, zoneMapID, math.floor(zoneX * 1000 + 0.5), math.floor(zoneY * 1000 + 0.5))
	local queue = { npcID = npcID, text = text, names = names, index = 0, token = 0 }
	queues[npcID] = queue
	NotifyNext(queue)

	-- Only when somebody known to be online and able to come was notified
	if (queue.current and (#sameMap > 0 or #otherMap > 0)) then
		queue.waitShown = true
		RSLogger:PrintMessage(string.format(AL["WANTED_HOST_WAIT"], RSNpcDB.GetNpcName(npcID) or tostring(npcID)))
	end
end

function RSWanted.OnRareFound(npcID, mapID, x, y)
	if (not initialized or not RSConfigDB.IsWantedEnabled()) then
		return
	end

	RunProtected(NotifyRareFound, npcID, mapID, x, y)
end

local function InviteCurrent(queue)
	local current = queue.current
	local now = GetTime()
	current.invitedAt = now
	pendingInvites[current.fullName] = now
	table.insert(inviteTimes, now)
	pcall((C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit, current.name)
	StartTurnTimer(queue, RSConstants.WANTED_HOST_JOIN_SECONDS)
end

local function ReceiveRequest(sender, fields)
	local npcID = ParseNumber(fields[3])
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION or not npcID) then
		return
	end

	-- Only the player of the turn
	local queue = queues[npcID]
	local current = queue and queue.current
	if (not current or current.fullName ~= GetFullName(sender) or current.requestedAt) then
		return
	end

	local now = GetTime()
	local reason = nil
	local canInvite, groupReason = CanInvite()
	local moves = ParseNumber(fields[4])
	if (not canInvite) then
		reason = groupReason
	elseif (CountRecentInvites(now) >= RSConstants.WANTED_HOST_MAX_INVITES) then
		reason = RSConstants.WANTED_REJECTION_UNKNOWN
	elseif (moves and moves >= RSConstants.WANTED_MOVES_SAFE) then
		reason = RSConstants.WANTED_REJECTION_NO_MOVES
	end

	if (reason) then
		SendRejection(sender, npcID, reason)
		-- The next player can still come
		if (reason == RSConstants.WANTED_REJECTION_NO_MOVES) then
			NotifyNext(queue)
		else
			StopQueue(queue)
		end
		return
	end

	current.requestedAt = now
	InviteCurrent(queue)
end

local function ReceiveUnavailable(sender, fields)
	local npcID = ParseNumber(fields[3])
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION or not npcID) then
		return
	end

	local queue = queues[npcID]
	local current = queue and queue.current
	if (current and current.fullName == GetFullName(sender) and not current.joinedAt) then
		NotifyNext(queue)
	end
end

-- The player of the turn joined: he is the guest of the rare
local function CheckGuestsJoined()
	for _, queue in pairs(queues) do
		local current = queue.current
		if (current and current.invitedAt and not current.joinedAt and IsInMyGroup(current.name)) then
			current.joinedAt = GetTime()
			hostWatch = { guest = current, npcID = queue.npcID, at = current.joinedAt, zone = GetZoneMapID(C_Map.GetBestMapForUnit("player")) }
			StopQueue(queue)
		end
	end
end

local function CheckHostMoved(watch)
	if (GetZoneMapID(C_Map.GetBestMapForUnit("player")) ~= watch.zone) then
		return
	end

	-- The rare is not on his layer anymore
	local guest = watch.guest
	blockedUntil[guest.fullName] = GetTime() + RSConstants.WANTED_HOST_MOVED_BLOCK_SECONDS
	for _, queue in pairs(queues) do
		StopQueue(queue)
	end

	SendRejection(guest.name, watch.npcID, RSConstants.WANTED_REJECTION_HOST_MOVED)
	RSLogger:PrintMessage(string.format(AL["WANTED_HOST_MOVED"], guest.name, RSNpcDB.GetNpcName(watch.npcID) or tostring(watch.npcID)))
end

local function SendUnavailable(name, npcID)
	SendWhisper(name, string.format("%s,%d,%d", ITEM_UNAVAILABLE, RSConstants.WANTED_MESSAGE_VERSION, npcID))
end

local function ReceiveFound(sender, fields)
	local timestamp = ParseNumber(fields[3])
	local npcID = ParseNumber(fields[4])
	local mapID = ParseNumber(fields[5])
	local x = ParseNumber(fields[6])
	local y = ParseNumber(fields[7])
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION or not timestamp or not npcID or not mapID or not x or not y) then
		return
	end

	if (mapID <= 0 or not C_Map.GetMapInfo(mapID) or x < 0 or x > 1000 or y < 0 or y > 1000 or math.abs(GetServerTime() - timestamp) > RSConstants.WANTED_CLOCK_TOLERANCE_SECONDS) then
		return
	end

	if (IsIgnored(sender)) then
		return
	end

	local key = GetFullName(sender).."|"..npcID
	local now = GetTime()
	if (seenOffers[key] and (now - seenOffers[key]) < RSConstants.WANTED_POPUP_SAME_OFFER_SECONDS) then
		return
	end

	-- The player can't come
	local isWanted = RSConfigDB.IsNpcWanted(npcID)
	local npcInfo = RSNpcDB.GetInternalNpcInfo(npcID)
	local isOtherMap = GetZoneMapID(C_Map.GetBestMapForUnit("player")) ~= mapID
	if (IsInInstance() or IsInGroup() or UnitIsDeadOrGhost("player") or (not isWanted and not RSConfigDB.IsWantedNotifyUnwanted()) or not npcInfo or npcInfo.custom
			or (isOtherMap and (not isWanted or not RSConfigDB.IsWantedNotifyOtherMap())) or RSWanted.GetUsedMoves() >= RSConstants.WANTED_MOVES_SAFE) then
		SendUnavailable(sender, npcID)
		return
	end

	seenOffers[key] = now
	if (not GetPopup().Show({ npcID = npcID, mapID = mapID, x = x / 1000, y = y / 1000, host = sender, isWanted = isWanted })) then
		SendUnavailable(sender, npcID)
	end
end

-- The alert was closed or expired without asking
function RSWanted.DeclineOffer(offer)
	if (initialized and offer and offer.host and offer.npcID) then
		RunProtected(SendUnavailable, offer.host, offer.npcID)
	end
end

-- Returns false and a reason: "moves" or "dead"
function RSWanted.RequestInvite(offer)
	if (not initialized or not offer or not offer.host or not offer.npcID) then
		return false
	end

	if (UnitIsDeadOrGhost("player")) then
		return false, "dead"
	end

	local moves = RSWanted.GetUsedMoves()
	if (moves >= RSConstants.WANTED_MOVES_SAFE) then
		return false, "moves"
	end

	if (not SendWhisper(offer.host, string.format("%s,%d,%d,%d", ITEM_REQUEST, RSConstants.WANTED_MESSAGE_VERSION, offer.npcID, moves))) then
		return false
	end

	requests[GetFullName(offer.host).."|"..offer.npcID] = GetTime()
	return true
end

-- The window of the game may show up after the event
local function HideInviteWindow()
	if (StaticPopup_Hide) then
		pcall(StaticPopup_Hide, "PARTY_INVITE")
		C_Timer.After(0, function()
			pcall(StaticPopup_Hide, "PARTY_INVITE")
		end)
	end
end

-- If the game blocks one of these actions, the invitation is left to the player for the rest of the session
local isAutoAcceptBlocked = false
local autoAcceptAt = nil

-- Clicking the alert was the consent, also with the host on the same layer. A dead player wouldn't reach the rare.
local function HandleHostInvite(offer)
	if (not initialized or isAutoAcceptBlocked or not offer or not offer.host) then
		return
	end

	autoAcceptAt = GetTime()

	if (UnitIsDeadOrGhost("player")) then
		pcall(DeclineGroup)
		HideInviteWindow()
		SendUnavailable(offer.host, offer.npcID)
		RSLogger:PrintMessage(AL["WANTED_POPUP_DECLINED_DEAD"])
		return
	end

	hostInvite = { host = GetFullName(offer.host), at = GetTime() }
	hostJoinedAt = nil
	pcall(AcceptGroup)
	HideInviteWindow()
end

function RSWanted.OnHostInvite(offer)
	RunProtected(HandleHostInvite, offer)
end

-- ADDON_ACTION_BLOCKED can't be caught with pcall: it is only known by the event
function RSWanted.OnActionBlocked(addonName)
	if (addonName == ADDON_NAME and autoAcceptAt and (GetTime() - autoAcceptAt) < RSConstants.WANTED_ACTION_BLOCKED_SECONDS) then
		isAutoAcceptBlocked = true
	end
end

function RSWanted.OnShardTransfer()
	if (not initialized) then
		return
	end

	local now = GetTime()

	-- Host moved by his guest
	if (hostWatch) then
		local watch = hostWatch
		hostWatch = nil
		if ((now - watch.at) <= RSConstants.WANTED_HOST_MOVED_WATCH_SECONDS) then
			-- Crossing a zone border also fires it
			C_Timer.After(RSConstants.WANTED_HOST_MOVED_ZONE_DELAY, function()
				RunProtected(CheckHostMoved, watch)
			end)
		end
	end

	-- Player: the change of joining the host
	if (hostJoinedAt) then
		if ((now - hostJoinedAt) <= RSConstants.WANTED_MOVE_JOIN_SECONDS) then
			RecordMove()
		end
		hostJoinedAt = nil
	end
end

local function CheckHostJoined()
	if (not hostInvite) then
		return
	end

	local now = GetTime()
	if ((now - hostInvite.at) > RSConstants.WANTED_MOVE_INVITE_SECONDS) then
		hostInvite = nil
	elseif (IsInMyGroup(hostInvite.host)) then
		hostJoinedAt = now
		hostInvite = nil
		-- In case the window of the game showed up late
		HideInviteWindow()
	end
end

local function ReceiveRejection(sender, fields)
	local npcID = ParseNumber(fields[3])
	local reason = ParseNumber(fields[4])
	if (ParseNumber(fields[2]) ~= RSConstants.WANTED_MESSAGE_VERSION or not npcID or not reason) then
		return
	end

	-- It comes later than the rest
	local key = GetFullName(sender).."|"..npcID
	local isHostMoved = reason == RSConstants.WANTED_REJECTION_HOST_MOVED
	local maxAge = isHostMoved and RSConstants.WANTED_HOST_MOVED_REPLY_SECONDS or RSConstants.WANTED_POPUP_REQUEST_TTL_SECONDS
	if (not requests[key] or (GetTime() - requests[key]) > maxAge) then
		return
	end
	requests[key] = nil

	-- The game refused to move the player
	if (isHostMoved and IsInMyGroup(sender)) then
		MarkMovesFull()
		RSLogger:PrintMessage(AL["WANTED_POPUP_HOST_MOVED"])
		return
	end

	local knownReasons = {
		[RSConstants.WANTED_REJECTION_GROUP_FULL] = true,
		[RSConstants.WANTED_REJECTION_NOT_LEADER] = true,
		[RSConstants.WANTED_REJECTION_NO_MOVES] = true,
		[RSConstants.WANTED_REJECTION_HOST_MOVED] = true,
	}
	if (not knownReasons[reason]) then
		reason = RSConstants.WANTED_REJECTION_UNKNOWN
	end

	GetPopup().ShowRejected(npcID, sender, reason)
end

local function IsGroupDistribution(distribution)
	return distribution == "GUILD" or distribution == "PARTY" or distribution == "RAID" or distribution == "INSTANCE_CHAT"
end

local function ReceiveItem(sender, text, distribution)
	local fields = { strsplit(FIELD_SEPARATOR, text) }
	local itemType = fields[1]

	-- Lists come from the guild and the group, the rest are whispers
	if (itemType == ITEM_LIST and IsGroupDistribution(distribution)) then
		ReceiveListItem(sender, fields, distribution)
	elseif (distribution == "WHISPER") then
		if (itemType == ITEM_FOUND) then
			ReceiveFound(sender, fields)
		elseif (itemType == ITEM_REQUEST) then
			ReceiveRequest(sender, fields)
		elseif (itemType == ITEM_REJECT) then
			ReceiveRejection(sender, fields)
		elseif (itemType == ITEM_UNAVAILABLE) then
			ReceiveUnavailable(sender, fields)
		elseif (itemType == ITEM_PROBE) then
			ReceiveProbe(sender, fields)
		elseif (itemType == ITEM_ANSWER) then
			ReceiveAnswer(sender, fields)
		end
	end
end

local function ReceiveMessage(message, sender, distribution)
	local items = { strsplit(ITEM_SEPARATOR, message) }
	if (not IsSenderAllowed(sender, #items) or not IsGlobalLimitAllowed(#items)) then
		return
	end

	for _, text in ipairs(items) do
		ReceiveItem(sender, text, distribution)
	end
end

function RSWanted:OnCommReceived(prefix, message, distribution, sender)
	if (prefix ~= RSConstants.WANTED_COMM_PREFIX or issecretvalue(message) or issecretvalue(sender)) then
		return
	end
	if (type(message) ~= "string" or type(sender) ~= "string" or not RSConfigDB.IsWantedEnabled()) then
		return
	end

	if (#message > RSConstants.WANTED_COMM_MAX_RECEIVED_LENGTH) then
		return
	end

	if (not IsGroupDistribution(distribution) and distribution ~= "WHISPER") then
		return
	end

	if (IsOwnName(sender)) then
		return
	end

	RunProtected(ReceiveMessage, message, sender, distribution)
end

local function ShareWithGroup()
	local now = GetTime()
	if (lastGroupShareTime and (now - lastGroupShareTime) < RSConstants.WANTED_COMM_GROUP_COOLDOWN) then
		return
	end

	lastGroupShareTime = now
	ShareWhenPossible(GetOwnAndRelayItems, GetGroupDistributions)
end

function RSWanted.OnGroupRosterUpdate()
	if (not RSConfigDB.IsWantedEnabled() or not initialized) then
		return
	end

	RunProtected(CheckHostJoined)
	RunProtected(CheckGuestsJoined)

	local isInGroup = GetGroupDistribution() ~= nil
	if (isInGroup) then
		local now = GetTime()
		if (not lastGroupPresenceTime or (now - lastGroupPresenceTime) >= RSConstants.WANTED_GROUP_PRESENCE_INTERVAL_SECONDS) then
			lastGroupPresenceTime = now
			RunProtected(RecordGroupPresence)
		end
	end
	if (isInGroup and not wasInGroup) then
		local delay = RSConstants.WANTED_COMM_GROUP_DELAY + (math.random() * RSConstants.WANTED_COMM_SEND_JITTER)
		C_Timer.After(delay, function()
			RunProtected(ShareWithGroup)
		end)
	end

	wasInGroup = isInGroup
end

function RSWanted.Initialize()
	if (not RSConfigDB.IsWantedEnabled()) then
		return
	end

	-- Already running: the profile changed, so the new list is shared
	if (initialized) then
		RSConfigDB.TrimWantedNpcs()
		RSWanted.OnOwnListChanged()
		RSWanted.ShareOwnChanges()
		return
	end

	initialized = true
	errorCount = 0
	wasInGroup = false
	RSWanted:RegisterComm(RSConstants.WANTED_COMM_PREFIX)
	RSConfigDB.TrimWantedNpcs()
	AddChatFilter()
	RSWanted.OnGroupRosterUpdate()

	-- After the telemetry synchronization
	local delay = RSConstants.WANTED_COMM_START_DELAY + (math.random() * 10)
	C_Timer.After(delay, function()
		RunProtected(ShareWhenPossible, GetOwnAndRelayItems, GetAllDistributions)
	end)

	renewTicker = C_Timer.NewTicker(RSConstants.WANTED_COMM_RENEW_SECONDS, function()
		C_Timer.After(math.random() * 60, function()
			RunProtected(ShareWhenPossible, BuildOwnItems, GetAllDistributions)
		end)
	end)
	presenceTicker = C_Timer.NewTicker(RSConstants.WANTED_PRESENCE_REFRESH_SECONDS, function()
		RunProtected(UpdatePresence)
	end)
	C_Timer.After(delay, function()
		RSWanted.OnZoneChanged()
	end)
	relayTicker = C_Timer.NewTicker(RSConstants.WANTED_COMM_RELAY_SECONDS, function()
		C_Timer.After(math.random() * 60, function()
			RunProtected(ShareWhenPossible, BuildRelayItems, GetAllDistributions)
		end)
	end)
end

function RSWanted.Disable()
	if (not initialized) then
		return
	end

	-- The system is already disabled here (and the profile may have changed), so what was sent is remembered
	if ((ownListShared or RSConfigDB.GetWantedNpcsCount() > 0 or RSConfigDB.GetWantedNotifyUnwantedSetting()) and not IsChatLocked()) then
		local distributions = GetAllDistributions()
		if (#distributions > 0) then
			SendItems({ string.format("%s,%d,%d,%d,%d,%d,%s", ITEM_LIST, RSConstants.WANTED_MESSAGE_VERSION, GetServerTime(), 0, 1, 0, "") }, distributions)
		end
	end

	initialized = false
	shareScheduled = false
	ownListChanged = false
	needsEmptyShare = false
	ownListShared = false
	wasInGroup = false
	lastGroupShareTime = nil
	lastGroupPresenceTime = nil
	if (renewTicker) then
		renewTicker:Cancel()
		renewTicker = nil
	end
	if (relayTicker) then
		relayTicker:Cancel()
		relayTicker = nil
	end
	if (presenceTicker) then
		presenceTicker:Cancel()
		presenceTicker = nil
	end
	refreshScheduled = false

	RSWanted:UnregisterComm(RSConstants.WANTED_COMM_PREFIX)
	GetPopup().Reset()
	wipe(itemsReceivedBySender)
	wipe(notifiedNpcs)
	wipe(pendingInvites)
	wipe(offlineUntil)
	wipe(whisperTimes)
	wipe(presenceWhisperTimes)
	wipe(checkedNpcs)
	wipe(lastWhispered)
	wipe(requests)
	wipe(seenOffers)
	hostInvite = nil
	hostJoinedAt = nil
	hostWatch = nil
	for _, queue in pairs(queues) do
		queue.token = queue.token + 1
	end
	wipe(queues)
	wipe(inviteTimes)
	wipe(blockedUntil)
	wipe(presence)
	wipe(probedAt)
	wipe(answeredAt)
end
