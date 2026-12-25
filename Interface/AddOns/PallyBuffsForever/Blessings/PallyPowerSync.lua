local _, ns = ...
local Interop = require and require("Blessings.Interop") or ns.Blessings.Interop
local PPSync = { ELECTION_PREFIX="PBFELECT" }
local PREFIX = "PLPWR"
local MIN_GAP, HEARTBEAT, ELECTION_HEARTBEAT, PEER_TTL = 3, 60, 30, 90
local registered, peers, presence = {}, {}, {}
local electionChannel, lastHello, lastPresenceCheck, electionStartedAt
local appliedSig, appliedAt, lastSig, lastSent, lastAttempt, pending
local currentScope
local status = { state="idle", applied=false, accepted=0 }

local function safe(value)
  if _G.issecretvalue and _G.issecretvalue(value) then return nil end
  return value
end

local function read(fn, ...)
  if not fn then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return safe(value) end
end

local function nameKey(name)
  name = Interop.wireSafe(name)
  if not name then return end
  local character, suffix = name:match("^(.*)%-([^%-]+)$")
  if suffix then
    local realm = read(_G.GetNormalizedRealmName) or read(_G.GetRealmName)
    if type(realm)=="string" and suffix:lower()==realm:lower():gsub("[%s%-]", "") then name=character end
  end
  return name:lower():gsub("[ %-]+", " ")
end

local function clock(now) return now or read(_G.GetTime) or 0 end

local function groupChannel()
  if _G.LE_PARTY_CATEGORY_INSTANCE and read(_G.IsInGroup,_G.LE_PARTY_CATEGORY_INSTANCE)==true
      and read(_G.IsInInstance)==true then return "INSTANCE_CHAT" end
  if read(_G.IsInRaid)==true then return "RAID" end
  if read(_G.IsInGroup)==true then return "PARTY" end
end

local function blocked()
  local chat = _G.C_ChatInfo
  if not chat then return false end
  return (chat.InChatMessagingLockdown and read(chat.InChatMessagingLockdown)~=false)
    or (chat.AreOutgoingAddonChatMessagesRestricted and read(chat.AreOutgoingAddonChatMessagesRestricted)~=false)
    or false
end

local function ensurePrefix(prefix)
  if registered[prefix] then return true end
  local chat = _G.C_ChatInfo
  local enum = _G.Enum and _G.Enum.RegisterAddonMessagePrefixResult
  local result = read(chat and chat.RegisterAddonMessagePrefix,prefix)
  registered[prefix] = result==true or result==(enum and enum.Success or 0)
      or result==(enum and enum.DuplicatePrefix or 1)
  return registered[prefix]
end

local function send(prefix,message,ch)
  local chat = _G.C_ChatInfo
  if blocked() then return false,"blocked" end
  if not ch or not chat or not chat.SendAddonMessage or not ensurePrefix(prefix) then return false,"unavailable" end
  local enum = _G.Enum and _G.Enum.SendAddonMessageResult
  local result = read(chat.SendAddonMessage,prefix,message,ch)
  if result==true or result==(enum and enum.Success or 0) then return true end
  if result==(enum and enum.AddOnMessageLockdown or 11) then return false,"blocked" end
  return false,"retry"
end

function PPSync._decide(sig,previous,when,now)
  return not when or now-when>=(sig~=previous and MIN_GAP or HEARTBEAT)
end

function PPSync._shouldApply(applied,sig,willSend)
  return applied~=sig or willSend==true
end

local function casterKey(name)
  local pp = _G.PallyPower
  if pp then
    if name==safe(pp.player) then return name end
    local canonical = read(pp.RemoveRealmName,pp,name)
    if Interop.wireSafe(canonical) then return canonical end
  end
  return name
end

local function interopOptions(opts,oldClears)
  return { unreachable=opts and opts.unreachable, offline=opts and opts.offline,
    casterKey=casterKey, pendingClears=oldClears }
end

local function data()
  local pa, na, aa = _G.PallyPower_Assignments, _G.PallyPower_NormalAssignments, _G.PallyPower_AuraAssignments
  if _G.PallyPower and type(pa)=="table" and type(na)=="table" and type(aa)=="table" then return pa,na,aa end
end

-- Followers mirror only the accepted assignments for their own caster. The leader's full
-- planning state and the saved Manual configuration remain independently editable.
function PPSync.readLocalAssignments(roster,viewer)
  if not Interop.wireSafe(viewer) then return nil end
  local pa, na, aa = data()
  if not pa then return nil end
  local name = casterKey(viewer)
  local assigned, normals = pa[name], na[name]
  local classes, pins = {}, {}
  for _, row in ipairs(roster or {}) do
    local player = Interop.wireSafe(row.character_name)
    local class = safe(row.class)
    local wire = class and Interop.classWire(class)
    if player and wire then
      if type(assigned)=="table" then
        local value = safe(assigned[wire])
        if value==0 then classes[class] = false
        elseif value then classes[class] = Interop.wireToBlessingId(value) end
      end
      local forClass = type(normals)=="table" and normals[wire]
      local override = type(forClass)=="table" and safe(forClass[player])
      local family = override and Interop.wireToBlessingId(override)
      if family~=nil and family~=false then pins[player] = { family=family, paladin=viewer } end
    end
  end
  local aura = safe(aa[name])
  if type(aura)~="number" or aura~=math.floor(aura) or aura<1 or aura>6 then aura = nil end
  if next(classes)==nil and next(pins)==nil and not aura then return nil end
  return { manual={ [viewer]=classes }, pins=pins, auraId=aura }
end

local function applyDeltas(deltas,auras,clears)
  if read(_G.InCombatLockdown)==true then return false end
  local pa, na, aa = data()
  if not pa then return false end
  for class, byPal in pairs(deltas.greaters) do
    for _, pal in ipairs(deltas.pals) do
      local name = casterKey(pal)
      if pa[name] or byPal[pal] then
        pa[name] = pa[name] or {}
        pa[name][class] = byPal[pal]
      end
    end
  end
  for class, byPal in pairs(deltas.classClears) do
    for pal in pairs(byPal) do
      local name = casterKey(pal)
      if pa[name] then pa[name][class] = nil end
    end
  end
  for _, clear in ipairs(clears) do
    local name = casterKey(clear.pal)
    local byTarget = na[name] and na[name][clear.cw]
    if byTarget then byTarget[clear.tname] = nil end
  end
  for _, entry in pairs(deltas.singles) do
    for _, pal in ipairs(deltas.pals) do
      local name, value = casterKey(pal), entry.by[pal]
      if value then
        na[name] = na[name] or {}
        na[name][entry.cw] = na[name][entry.cw] or {}
      end
      local byTarget = na[name] and na[name][entry.cw]
      if byTarget then byTarget[entry.tname] = value end
    end
  end
  for pal, aura in pairs(Interop.filteredAuras(auras,deltas)) do aa[casterKey(pal)] = aura end
  -- Stock UpdateRoster can recompute its own main-tank pins. Refresh visible controls after our
  -- writes without asking it to independently re-solve the roster we have just assigned.
  local pp = _G.PallyPower
  if pp.UpdateLayout then pcall(pp.UpdateLayout,pp) end
  return true
end

function PPSync.applyLocal(target,auras,roster,opts)
  if not target then return false end
  local options = interopOptions(opts)
  local deltas = Interop.planDeltas(target,roster,options)
  local _, normal = data()
  return applyDeltas(deltas,auras,Interop.staleSingleClears(deltas,normal,deltas.pals,options))
end

local function driverKey(roster,viewer,now,known)
  if viewer==nil then return end
  now, known = clock(now), known or peers
  local me, best, rank = nameKey(viewer), nil, -1
  if not me then return false end
  for _, row in ipairs(roster or {}) do
    local key = nameKey(row.character_name)
    local seen = key and known[key]
    if key and safe(row.class)=="PALADIN" and safe(row.connected)~=false
        and (key==me or (type(seen)=="number" and now-seen<=PEER_TTL)) then
      local unit = safe(row.unit)
      local groupRank = 0
      if unit and read(_G.UnitIsGroupLeader,unit)==true then groupRank = 2
      elseif unit and read(_G.UnitIsGroupAssistant,unit)==true then groupRank = 1 end
      if groupRank>rank or (groupRank==rank and key<best) then best,rank = key,groupRank end
    end
  end
  return best
end
function PPSync.driverName(roster,viewer,now,known)
  local key=driverKey(roster,viewer,now,known)
  if key==nameKey(viewer) then return viewer end
  return presence[key] and presence[key].name
end
local function isAutoPushDriver(roster,viewer,now,known)
  return viewer==nil or driverKey(roster,viewer,now,known)==nameKey(viewer)
end
PPSync._isAutoPushDriver = isAutoPushDriver
PPSync.isAutoDriver = isAutoPushDriver

local function groupChanged(ch)
  if ch~=electionChannel then
    electionChannel, peers, presence, lastHello, lastPresenceCheck, electionStartedAt = ch,{},{},nil,nil,nil
  end
end

function PPSync._resetElection()
  electionChannel, peers, presence, lastHello, lastPresenceCheck, electionStartedAt = nil,{},{},nil,nil,nil
  appliedSig, appliedAt, lastSig, lastSent, lastAttempt, pending, currentScope = nil,nil,nil,nil,nil,nil,nil
  registered = {}
  status = { state="idle", applied=false, accepted=0 }
end

local function autoSyncEnabled()
  local config = _G.PallyBuffsForeverDB or {}
  return config.pp_sync and config.pp_auto_push
end

function PPSync.heartbeat(viewer,now,discovering)
  local ch = groupChannel()
  groupChanged(ch)
  now = clock(now)
  local gap = discovering and MIN_GAP or ELECTION_HEARTBEAT
  local electing = autoSyncEnabled()
  local previous = lastPresenceCheck
  if electing then previous = lastHello end
  if not ch or (previous and now-previous<gap) then return false end
  if not send(PPSync.ELECTION_PREFIX,electing and "HELLO" or "CHECK",ch) then return false end
  lastPresenceCheck = now
  if electing then
    lastHello = now
    electionStartedAt = electionStartedAt or now
    local key = nameKey(viewer)
    if key then peers[key] = now end
  end
  return true
end

local function recentlySeen(member,now)
  return member.seenAt and now-member.seenAt<=PEER_TTL
end

function PPSync.trackPresence(roster,viewer,now,advertise)
  local ch = groupChannel()
  groupChanged(ch)
  for key,seen in pairs(peers) do if now-seen>PEER_TTL then peers[key]=nil end end
  local current, statuses, unconfirmed = {}, {}, {}
  if not ch then return statuses,unconfirmed end

  local discovering = false
  for _, row in ipairs(roster) do
    if row.class=="PALADIN" and row.character_name~=viewer and row.connected~=false and not row.bench then
      local key = nameKey(row.character_name)
      if key then
        local member = presence[key]
        if not member or member.guid~=row.guid then member={guid=row.guid,joinedAt=now} end
        member.name = row.character_name
        current[key] = member
        discovering = discovering or not (member.probedAt or recentlySeen(member,now))
      end
    end
  end
  presence = current

  if advertise and (next(presence) or autoSyncEnabled()) and PPSync.heartbeat(viewer,now,discovering) then
    for _, member in pairs(presence) do member.probedAt = member.probedAt or now end
  end
  local canJudge = lastPresenceCheck and now-lastPresenceCheck<=PEER_TTL and not blocked()
  for _, member in pairs(presence) do
    if recentlySeen(member,now) then
      statuses[member.name] = "active"
    elseif canJudge and member.probedAt and now-member.probedAt>=MIN_GAP then
      statuses[member.name], unconfirmed[member.name] = "no response", true
    elseif not canJudge and now-member.joinedAt>=MIN_GAP then
      -- Messaging unavailable. Permit a local fill only with direct aura
      -- evidence. This does not elect a driver or imply a successful probe.
      statuses[member.name], unconfirmed[member.name] = "live only", true
    else
      statuses[member.name] = "unconfirmed"
    end
  end
  return statuses,unconfirmed,presence
end

function PPSync.sendPeer(message)
  if #message>255 or read(_G.InCombatLockdown) then return false end
  return send(PPSync.ELECTION_PREFIX,message,groupChannel())
end

-- Camp senders may be any class. Keep them out of Paladin elections.
function PPSync.campChannel(listen)
  local ch=groupChannel()
  if ch and listen then ensurePrefix(PPSync.ELECTION_PREFIX) end
  return ch
end

function PPSync.campSender(rows,sender,distribution)
  local ch=groupChannel()
  if not ch or ch~=safe(distribution) then return end
  local key=nameKey(safe(sender))
  if not key then return end
  for _,row in ipairs(rows) do
    if not row.isPlayer and row.guid and row.connected~=false and not row.dead
        and nameKey(row.character_name)==key and read(_G.UnitGUID,row.unit)==row.guid then
      return row.guid,ch
    end
  end
end

function PPSync.peerSender(sender,distribution,viewer)
  local ch=groupChannel()
  if not ch or ch~=safe(distribution) or ch~=electionChannel then return end
  local key=nameKey(safe(sender))
  if key and key~=nameKey(viewer) then return presence[key] end
end

function PPSync.onAddonMessage(prefix,message,sender,now,viewer,distribution)
  prefix, message, distribution = safe(prefix), safe(message), safe(distribution)
  if prefix~=PPSync.ELECTION_PREFIX or not viewer
      or (message~="HELLO" and message~="HERE" and message~="BYE" and message~="CHECK" and message~="PRESENT") then return false end
  local ch = groupChannel()
  if not ch or (distribution and distribution~=ch) then return false end
  groupChanged(ch)
  local key = nameKey(sender)
  if not key or key==nameKey(viewer) then return false end

  local member = presence[key]
  now = clock(now)
  local known = member and recentlySeen(member,now)
  if member and message~="BYE" then
    if not known then member.activeSince=now end
    member.seenAt=now
  end
  local electing = autoSyncEnabled()
  if message=="BYE" then peers[key] = nil
  elseif electing and (message=="HELLO" or message=="HERE") then peers[key] = now end
  if message=="HELLO" or message=="CHECK" then
    send(PPSync.ELECTION_PREFIX,message=="HELLO" and electing and "HERE" or "PRESENT",ch)
  end
  return true, (member~=nil and not known) or message=="BYE"
end

function PPSync.withdraw(viewer)
  local key = nameKey(viewer)
  if key then peers[key] = nil end
  lastHello, electionStartedAt = nil,nil
  if pending and not pending.manual then pending = nil end
  return send(PPSync.ELECTION_PREFIX,"BYE",groupChannel())
end

function PPSync.status() return status end

local function setStatus(state,ch,applied,accepted,total,driver)
  status = { state=state, channel=ch, applied=applied==true, accepted=accepted or 0,
    total=total or 0, driver=driver, localAvailable=_G.PallyPower~=nil }
  return status.applied or status.accepted>0, status.accepted, status
end

local function scopeKey(ch,deltas)
  local names = {}
  for name in pairs(deltas.classOf) do names[#names+1] = name end
  table.sort(names)
  return (ch or "solo") .. "\0" .. table.concat(names,"\0")
end

local function push(force,target,auras,roster,now,opts)
  local ch = groupChannel()
  now = clock(now)
  if not target then return setStatus("empty",ch) end
  local options = interopOptions(opts)
  local deltas = Interop.planDeltas(target,roster,options)
  local scope = scopeKey(ch,deltas)
  if scope~=currentScope then
    currentScope, pending, lastSig, lastSent, lastAttempt = scope,nil,nil,nil,nil
  end
  options.pendingClears = pending and pending.clears
  local _, normal = data()
  local cleanMessages = Interop.projectDeltas(deltas,auras)
  local clears = Interop.staleSingleClears(deltas,normal,deltas.pals,options)
  if #cleanMessages==0 and #clears==0 then pending = nil; return setStatus("empty",ch) end
  -- Stale clear records are intentionally excluded from the base signature because local application
  -- removes them. The retry cursor preserves the actual payload until submission is accepted.
  local sig = scope .. "\0" .. table.concat(cleanMessages,"\n")
  local due = force or PPSync._decide(sig,lastSig,lastSent,now)
  local hasLocal = data()~=nil
  local localPlan = appliedSig==sig and hasLocal
  if hasLocal and (force or not localPlan or not appliedAt or now-appliedAt>=HEARTBEAT) then
    localPlan = applyDeltas(deltas,auras,clears)
    if localPlan then appliedSig, appliedAt = sig,now end
  end
  if not ch then return setStatus(localPlan and "local" or "no-pallypower",nil,localPlan,0,0,true) end

  if due or pending then
    if (pending and pending.sig~=sig) or force or not pending then
      local manual=force or (pending and pending.manual)
      pending = { sig=sig, messages=Interop.projectDeltas(deltas,auras,clears), clears=clears,
        index=1, manual=manual and true or false }
    end
    if blocked() then return setStatus("blocked",ch,localPlan,pending.index-1,#pending.messages,true) end
    if lastAttempt and not force and now-lastAttempt<MIN_GAP then
      return setStatus("retry",ch,localPlan,pending.index-1,#pending.messages,true)
    end
    lastAttempt = now
    for index=pending.index,#pending.messages do
      local accepted, reason = send(PREFIX,pending.messages[index],ch)
      if not accepted then return setStatus(reason,ch,localPlan,index-1,#pending.messages,true) end
      pending.index = index+1
    end
    local count = #pending.messages
    pending, lastSig, lastSent = nil,sig,now
    return setStatus("sent",ch,localPlan,count,count,true)
  end

  return setStatus(status.state=="sent" and "sent" or "ready",ch,localPlan,status.accepted,status.total,true)
end

function PPSync.maybePush(target,auras,roster,now,opts)
  local config = _G.PallyBuffsForeverDB
  local ch = groupChannel()
  if not (config and config.pp_sync and config.pp_auto_push) then return setStatus("disabled",ch) end
  now = clock(now)
  groupChanged(ch)
  if ch and electionStartedAt and now-electionStartedAt<MIN_GAP then return setStatus("electing",ch) end
  if not isAutoPushDriver(roster,opts and opts.viewer,now) then return setStatus("following",ch) end
  return push(false,target,auras,roster,now,opts)
end

function PPSync.forcePush(target,auras,roster,now,opts)
  return push(true,target,auras,roster,now,opts)
end

function PPSync.retryPendingManual(target,auras,roster,now,opts)
  if not pending or not pending.manual then return false end
  push(false,target,auras,roster,now,opts)
  return true
end

function PPSync.dryRun(target,auras,roster,opts)
  local _, normal = data()
  local messages = target and Interop.projectTarget(target,auras,roster,normal,interopOptions(opts)) or {}
  local config = _G.PallyBuffsForeverDB
  return messages,groupChannel(),config and config.pp_sync==true or false
end

if ns then ns.Blessings.PallyPowerSync = PPSync end
return PPSync
