local addonName, ns = ...
local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)
local Roster = require and require("Roster") or (ns and ns.Blessings.Roster)
local SpecDetect = require and require("SpecDetect") or (ns and ns.Blessings.SpecDetect)
local Plan = require and require("Blessings.Plan") or (ns and ns.Blessings.Plan)
local Schedule = require and require("Blessings.Schedule") or (ns and ns.Blessings.Schedule)
local LiveAuras = require and require("Blessings.LiveAuras") or (ns and ns.Blessings.LiveAuras)
local Rules = require and require("Blessings.Rules") or (ns and ns.Blessings.Rules)
local Solver = require and require("Blessings.Solver") or (ns and ns.Blessings.Solver)
local Casting = require and require("Casting") or (ns and ns.Blessings.Casting)
local Auras = require and require("Blessings.Auras") or (ns and ns.Blessings.Auras)
local PanelVM = require and require("Blessings.PanelVM") or (ns and ns.Blessings.PanelVM)
local GridEdit = require and require("Blessings.GridEdit") or (ns and ns.Blessings.GridEdit)
local WidgetVM = require and require("Blessings.WidgetVM") or (ns and ns.Blessings.WidgetVM)
local PPSync = require and require("Blessings.PallyPowerSync") or (ns and ns.Blessings.PallyPowerSync)
local PeerSync = require and require("Blessings.PeerSync") or (ns and ns.Blessings.PeerSync)
local Whisper = require and require("Blessings.Whisper") or (ns and ns.Blessings.Whisper)
local Panel = require and require("Panel") or (ns and ns.Blessings.Panel)
local Widget = require and require("Widget") or (ns and ns.Blessings.Widget)
local ClassFlyout = require and require("ClassFlyout") or (ns and ns.Blessings.ClassFlyout)

local Core = {}
Core.__index = Core

local POST_COMBAT_AURA_SETTLE = 0.65

local plain = SpecDetect.plain

function Core.normalizeDB(db)
  db = type(db) == "table" and db or {}
  db.schema_version = 2
  if db.blessingMode ~= "Manual" then db.blessingMode = "Auto" end
  if type(db.blessingManual) ~= "table" then db.blessingManual = {} end
  if type(db.blessingOverrides) ~= "table" then db.blessingOverrides = {} end
  if type(db.auraLocks) ~= "table" then db.auraLocks = {} end
  if type(db.capsOverrides) ~= "table" then db.capsOverrides = {} end
  if type(db.panel) ~= "table" then db.panel = {} end
  if type(db.pp_sync) ~= "boolean" then db.pp_sync = true end
  if type(db.pp_auto_push) ~= "boolean" then db.pp_auto_push = true end
  if type(db.pvp_autoswap) ~= "boolean" then db.pvp_autoswap = true end
  if type(db.tooltips) ~= "boolean" then db.tooltips = true end
  if type(db.manualSeeded) ~= "boolean" then db.manualSeeded = false end
  if type(db.widget) ~= "table" then db.widget = {} end
  if type(db.priorities) ~= "table" then db.priorities = {} end
  for _, profile in ipairs(Rules.PROFILES) do
    if type(db.priorities[profile]) ~= "table" then db.priorities[profile] = {} end
    for key, order in pairs(db.priorities[profile]) do
      if type(key)~="string" or type(order)~="table" then db.priorities[profile][key]=nil
      else db.priorities[profile][key]=Rules.cleanPriority(order) end
    end
  end
  if not Rules.isProfile(db.profileOverride) then db.profileOverride = nil end
  if db.righteousFury ~= "Tank" and db.righteousFury ~= "Off" then db.righteousFury = "Auto" end
  local manual={}
  for paladin,assignments in pairs(db.blessingManual) do
    if type(paladin)=="string" and type(assignments)=="table" then
      local clean={}
      for class,family in pairs(assignments) do
        if class~="PET" and Flavor.ClassWire(class) and (family==false or Rules.isFamily(family)) then clean[class]=family end
      end
      manual[paladin]=clean
    end
  end
  db.blessingManual=manual
  local pins={}
  for member,pin in pairs(db.blessingOverrides) do
    if type(member)=="string" and type(pin)=="table" and Rules.isFamily(pin.family)
        and (pin.paladin==nil or type(pin.paladin)=="string") then
      pins[member]={family=pin.family,paladin=pin.paladin}
    end
  end
  db.blessingOverrides=pins
  local auras={}
  for paladin,auraId in pairs(db.auraLocks) do
    if type(paladin)=="string" and type(auraId)=="number" and auraId>=1 and auraId<=#Flavor.AURAS and auraId==math.floor(auraId) then auras[paladin]=auraId end
  end
  db.auraLocks=auras
  local capsOverrides={}
  for name,override in pairs(db.capsOverrides) do
    if type(name)=="string" and type(override)=="table" and type(override.canKings)=="boolean" then
      local normalized=string.lower(name)
      capsOverrides[normalized]={canKings=override.canKings}
    end
  end
  db.capsOverrides=capsOverrides
  local widget = db.widget
  if type(widget.enabled) ~= "boolean" then widget.enabled = true end
  if type(widget.shown) ~= "boolean" then widget.shown = true end
  if type(widget.showSolo) ~= "boolean" then widget.showSolo = true end
  if type(widget.whisperOnHover) ~= "boolean" then widget.whisperOnHover = true end
  if type(widget.preferSingleBlessings) ~= "boolean" then widget.preferSingleBlessings = true end
  if type(widget.locked) ~= "boolean" then widget.locked = false end
  if widget.orientation ~= "Vertical" then widget.orientation = "Horizontal" end
  if widget.scaleVersion~=1 and widget.tbcAppearanceVersion==1 and tonumber(widget.scale) then
    widget.scale=tonumber(widget.scale)/Widget.BASE_SCALE
  end
  widget.scale=Widget.NearestScale(widget.scale)
  widget.scaleVersion=1
  if widget.tbcAppearanceVersion~=1 then
    -- Initial appearance matches the saved TBC widget. Retain any position the player already set in Forever.
    widget.orientation,widget.scale,widget.locked="Vertical",1,true
    widget.position=widget.position or {point="TOPLEFT",relativePoint="TOPLEFT",x=454.8696899414063,y=-40.45531463623047}
    widget.tbcAppearanceVersion=1
  end
  return db
end

local function playerName(globals)
  return (globals.GetUnitName and plain(globals,globals.GetUnitName("player",true)))
    or (globals.UnitName and plain(globals,globals.UnitName("player")))
end

local function nameKey(name) return type(name)=="string" and string.lower(name) or nil end

function Core.applyCapsOverrides(rows,overrides)
  local function copy(source)
    local result={}
    for key,value in pairs(source) do result[key]=value end
    return result
  end
  for _,row in ipairs(rows or {}) do
    local override=row.class=="PALADIN" and overrides and overrides[nameKey(row.character_name)] or nil
    if override then
      row.canKings=override.canKings
      if row.normalKnown then row.normalKnown=copy(row.normalKnown); row.normalKnown[4]=override.canKings end
      if not override.canKings and row.greaterKnown then
        row.greaterKnown=copy(row.greaterKnown); row.greaterKnown[4]=false
      end
      if not row.capsSrc then row.capsSrc="override"
      elseif not string.find(row.capsSrc,"override",1,true) then row.capsSrc=row.capsSrc.."+override" end
    end
  end
  return rows
end

local function tableRows(options)
  if type(options.rows) == "function" then return options.rows() end
  if type(options.rows) == "table" then return options.rows end
  return Roster.rows(options.rosterApi)
end

local function tableLive(options, now, rows, globals)
  if type(options.live) == "function" then return options.live(now) end
  if type(options.live) == "table" then return options.live end
  return LiveAuras.scan(now, rows, globals)
end

function Core:_flags(rows, now, readable)
  if self.options.flags then return self.options.flags(rows, self.snapshot) end
  local viewer = self.viewer
  local state = LiveAuras.playerState and LiveAuras.playerState(now,self.globals) or {}
  if state.auraActive == true then
    self.lastOwnAuraId,self.lastOwnAuraAt=state.auraId,now
  elseif not state.auraFromForm and state.readable and self.lastOwnAuraId and now-self.lastOwnAuraAt < 1 then
    -- A transient gap between aura updates should not requeue a just-confirmed aura.
    state.auraId,state.auraActive=self.lastOwnAuraId,true
  end
  local flags = { isTank=false, rfActive=state.rfActive, rfRemaining=state.rfRemaining, auraActive=state.auraActive,
    auraId=state.auraId, playerReadable=state.readable, readable=readable }
  local row=self.snapshot.byName[viewer]
  if row then
    local mode=self.db.righteousFury
    flags.isTank = row.rfKnown ~= false and (mode=="Tank" or (mode=="Auto" and (row.spec=="Protection" or row.role=="Tank")))
  end
  local auraAssignments = self.snapshot and self.snapshot.auras or {}
  if state.auraActive ~= nil or state.readable == nil then flags.recommendedAuraId = auraAssignments[viewer] end
  return flags
end

function Core:_wireOptions(rows)
  local opts={viewer=self.viewer,unreachable={},offline={}}
  for _,row in ipairs(rows or {}) do
    local unavailable=row.connected==false or row.dead or row.visible==false
    if row.connected==false then opts.offline[row.character_name]=true end
    if unavailable then opts.unreachable[row.character_name]=true end
  end
  return opts
end

function Core:Profile()
  if self.db.profileOverride then return self.db.profileOverride end
  local inside, kind
  if self.globals.IsInInstance then inside,kind=self.globals.IsInInstance() end
  if inside and (kind=="pvp" or kind=="arena") and self.db.pvp_autoswap then return "PvP" end
  if inside and kind=="party" then return "Dungeon" end
  if inside and kind=="raid" then return "Raid" end
  if self.globals.IsInRaid and self.globals.IsInRaid() then return "Raid" end
  return "World"
end

function Core:SetPriority(profile, key, order)
  if not Rules.isProfile(profile) or type(key)~="string" then return false end
  if order==nil then self.db.priorities[profile][key]=nil
  else
    self.db.priorities[profile][key]=Rules.cleanPriority(order)
  end
  self:Refresh("priority",true)
  return true
end

local PLAN_FIELDS = {
  "guid","role","spec","level","group_number","connected","meleeSurvival","canKings","specSource",
  "bench","impMight","impWisdom","mightRank","wisdomRank",
}

local function planKey(rows, profile, partners)
  -- Reuse the row buffer. Keep false distinct from unknown spell ranks.
  local parts, fields = {profile}, {}
  for _,row in ipairs(rows) do
    fields[1],fields[2]=row.character_name,row.class
    fields[3]=partners and partners[row.character_name] and "PBF" or ""
    for i,key in ipairs(PLAN_FIELDS) do fields[i+3]=tostring(row[key]) end
    local n=#PLAN_FIELDS+3
    for _,family in ipairs(Rules.ACTIVE_FAMILIES) do
      fields[n+1]=tostring(row.normalKnown and row.normalKnown[family])
      fields[n+2]=tostring(row.greaterKnown and row.greaterKnown[family])
      n=n+2
    end
    for id in ipairs(Flavor.AURAS) do fields[n+id]=tostring(row.auraKnown and row.auraKnown[id]) end
    parts[#parts+1]=table.concat(fields,"\30")
  end
  return table.concat(parts,"\31")
end

function Core:_castPlan(target,auras,rows,now)
  if not (self.isPaladin and self.db.pp_sync and self.db.pp_auto_push and not self.options.disableSync
      and PPSync.readLocalAssignments and PPSync.isAutoDriver and self.globals.PallyPower) then return target,auras end
  if PPSync.isAutoDriver(rows,self.viewer,now) then return target,auras end
  local assigned=PPSync.readLocalAssignments(rows,self.viewer)
  if not assigned then
    -- Wait for the elected writer's first plan so two clients don't start casting different assignments.
    return {greaters={},singles={},perPlayer={},waiting=true},{},"Waiting for PallyPower assignments."
  end
  local plan=Solver.computeManual(rows,assigned.manual,assigned.pins)
  local followerAuras={}
  if self.viewer and assigned.auraId then followerAuras[self.viewer]=assigned.auraId end
  return plan,followerAuras,"Casting follows your received PallyPower assignments."
end

-- Track short deaths between scans while a hidden cast or countdown can survive.
local function watchDeaths(self,casts,timers)
  local frame=self.eventFrame
  local enabled=timers or (casts and next(casts)~=nil) or false
  if not frame or enabled==(self.watchingDeaths==true) then return end
  local toggle=enabled and frame.RegisterEvent or frame.UnregisterEvent
  pcall(toggle,frame,"UNIT_FLAGS")
  pcall(toggle,frame,"UNIT_HEALTH")
  self.watchingDeaths=enabled
end

-- Keep a record of clicks confirmed by the client, separate from actual aura
-- observations. A Greater covers the visible, in-range class for this pass.
function Core:_confirmBattlegroundCast(action)
  local snapshot=self.snapshot
  local casts=snapshot and snapshot.bgCasts
  if not casts or not action.bgClass or not LiveAuras.restrictedBattleground(self.globals) then return end
  local g=self.globals
  for _,row in ipairs(snapshot.rows) do
    local id=row.guid or row.character_name
    local selected=id==(action.guid or action.label)
    if row.class==action.bgClass and (selected or (action.greater and row.visible and row.connected and not row.dead
        and g.C_Spell and g.C_Spell.IsSpellInRange and plain(g,g.C_Spell.IsSpellInRange(action.spell,row.unit))==true)) then
      casts[id]=action.family
    end
  end
  watchDeaths(self,casts)
end

-- The plan is frozen in combat, but a teammate may die and rez before it
-- resumes. Match the current slot owner, never just the old unit token.
local function observeDeath(api,snapshot,unit)
  if not api or not api.unitDead(unit) then return end
  local guid=api.unitGUID and api.unitGUID(unit)
  local row=guid and snapshot.byGuid[guid]
  if not guid and api.unitName then row=snapshot.byName[api.unitName(unit)] end
  if row then row.timersLost=true end
  local casts=snapshot.bgCasts
  if not casts then return end
  if guid and casts[guid]~=nil then
    casts[guid]=nil
  else
    -- Casts recorded without a readable GUID are keyed by full name.
    local name=api.unitName(unit)
    if name then casts[name]=nil end
  end
end

-- Keep one checked snapshot. Deadlines are absolute so frequent unrelated
-- UNIT_AURA notifications cannot postpone a refresh or an expiration.
local function preparePulse(self,s,now)
  s.firstBuff={}
  local deadline=LiveAuras.campDeadline(now+15)
  if self.peerSync and self.peerSync.nextCheck then deadline=math.min(deadline,self.peerSync.nextCheck) end
  for i,buff in ipairs(s.live) do
    if not s.firstBuff[buff.player] then s.firstBuff[buff.player]=i end
    local threshold=buff.camp and 0 or buff.isGreater and Flavor.GREATER_REFRESH or Flavor.NORMAL_REFRESH
    deadline=math.min(deadline,now+buff.remaining-(buff.remaining>threshold and threshold or 0))
  end
  local rf=s.flags.rfRemaining
  if s.flags.isTank and rf and rf>0 then
    deadline=math.min(deadline,now+rf-(rf>Flavor.RF_REFRESH and Flavor.RF_REFRESH or 0))
  end
  for _,status in pairs(s.pbfPeers) do
    if status=="unconfirmed" then deadline=math.min(deadline,now+0.5) end
  end
  s.deadline=deadline
  Casting.rangeChanged(self,s,true)
end

local function playerChanged(self,s,now)
  local state=LiveAuras.playerState(now,self.globals)
  local flags=s.flags
  if state.readable~=flags.playerReadable or state.auraId~=flags.auraId or state.auraActive~=flags.auraActive
    or state.rfActive~=flags.rfActive then return true end
  local rf=state.rfRemaining
  if rf==flags.rfRemaining and (not rf or rf==0 or rf==math.huge) then return false end
  return not rf or not flags.rfRemaining or math.abs(rf+now-flags.rfRemaining-s.scannedAt)>0.001
end

-- Fast path for steady frames and ordinary aura traffic. The event path
-- checks every changed unit. A staggered sweep catches missed events.
local function pulse(self,reason,now,dirty)
  local s,g=self.snapshot,self.globals
  local roster=reason=="GROUP_ROSTER_UPDATE"
  local event=reason=="AURA_POLL"
  if not (roster or event or reason=="widget-tick") or not s or not s.deadline or now>=s.deadline
    or self.simulation or self.postCombatBlessings
    or s.castTarget~=s.target or s.bgReads or self:Profile()~=s.profile or not LiveAuras.canScan(g)
    or s.symbols~=Casting.Symbols(g)
    or (event and not dirty) or (roster and (g.PallyPower or self.peerSync and self.peerSync.driver)) then return false end
  local status=PPSync.status().state
  -- During initial discovery the group can arrive across multiple events.
  -- Check everyone until assignment authority has settled.
  if status=="electing" then return false end
  if not event and (self.reportPendingPush or status=="retry"
      or status=="blocked" or status=="unavailable") then return false end
  if not Roster.unchanged(self.options.rosterApi,s.rows,roster) then return false end
  if event then
    local updates,changed={}
    for unit in pairs(dirty) do
      local row=s.byUnit[unit]
      if row and updates[row]==nil then
        if not LiveAuras.unchanged(row,s,now,g,updates) or (row.isPlayer and playerChanged(self,s,now)) then changed=true end
      end
    end
    if changed then return false,true,updates end
  else
    local size=#s.rows
    local count=(size<=5 or s.profile=="PvP") and size or math.ceil(size/8)
    for i=1,count do
      self.sweepIndex=(self.sweepIndex or 0)%size+1
      local row=s.rows[self.sweepIndex]
      if not LiveAuras.unchanged(row,s,now,g) or (row.isPlayer and playerChanged(self,s,now)) then return false,true end
    end
    if next(self.widget.buffAll.recent) or Casting.rangeChanged(self,s) then return false,true end
    if self.widget:IsShown() then self.widget:PaintCountdown(now,true) end
    self:RequestInspection(false)
  end
  return true
end

-- Lockdown can lift before PLAYER_REGEN_ENABLED. Protect the first unlocked
-- scan, even when a roster event or a widget tick gets there first.
local function settleBlessings(self,now)
  local previous,timer=self.snapshot,self.globals.C_Timer
  if not self.isPaladin or self.options.live or not previous or previous.bgReads
      or #previous.displayLive==0 or not timer or not timer.After then return end
  local settling={previous=previous,deadline=now+POST_COMBAT_AURA_SETTLE}
  self.postCombatBlessings=settling
  timer.After(POST_COMBAT_AURA_SETTLE,function()
    if self.postCombatBlessings==settling then
      self.postCombatBlessings=nil
      self:OnEvent("AURA_POLL")
    end
  end)
end

function Core:Refresh(reason, force)
  local g=self.globals
  local now = g.GetTime and g.GetTime() or 0
  local inCombat=g.InCombatLockdown and g.InCombatLockdown() or false
  if inCombat then
    self.wasInCombat=true
    self.postCombatBlessings=nil
  elseif reason=="PLAYER_ENTERING_WORLD" then
    self.wasInCombat,self.postCombatBlessings=nil,nil
  elseif self.wasInCombat or (reason=="PLAYER_REGEN_ENABLED" and not self.postCombatBlessings) then
    self.wasInCombat=nil
    settleBlessings(self,now)
  end
  if self.snapshot and inCombat then
    if reason=="PLAYER_ENTERING_WORLD" then
      for _,row in ipairs(self.snapshot.rows) do row.timersLost=true end
    elseif reason=="visible-tick" or reason=="widget-tick" or reason=="hidden-heartbeat" or reason=="PLAYER_REGEN_DISABLED" or reason=="GROUP_ROSTER_UPDATE" then
      local api=self.options.rosterApi
      local present=reason=="GROUP_ROSTER_UPDATE" and api and api.unitGUID and {}
      for _,row in ipairs(self.snapshot.rows) do
        if self.watchingDeaths then observeDeath(api,self.snapshot,row.unit) end
        if present then
          local guid=api.unitGUID(row.unit)
          -- A hidden GUID alone is not evidence that anyone left.
          if guid then present[guid]=true
          elseif api.unitExists(row.unit) then present=nil end
        end
      end
      if present then
        for guid,row in pairs(self.snapshot.byGuid) do
          if not present[guid] then row.timersLost=true end
        end
      end
    end
    if reason=="PLAYER_REGEN_DISABLED" and self.widget then self.widget:Refresh() end
    if reason=="UPDATE_SHAPESHIFT_FORM" and self.widget then self.widget:UpdateCombatAura() end
    if force then self.pendingPlanRefresh=true end
    return self.snapshot
  end
  if self.pendingPlanRefresh then force=true; self.pendingPlanRefresh=nil end
  local dirty=self.dirtyUnits
  if reason=="AURA_POLL" then self.dirtyUnits=nil end
  local reuse,updates
  if not force and not inCombat and self.nativePulse then
    local unchanged
    unchanged,reuse,updates=pulse(self,reason,now,dirty)
    if unchanged then return self.snapshot end
  end
  local rows = reuse and self.snapshot.rows or tableRows(self.options)
  if not reuse and self.specApi then
    SpecDetect.prune(now,self.viewer)
    for name,at in pairs(self.inspectAttempts) do
      if now-at>=20 then self.inspectAttempts[name]=nil end
    end
  end
  local campChannel
  if not self.simulation and not self.options.disableSync and not self.options.live
      and LiveAuras.campsEnabled(g) and #rows>1 then
    campChannel=PPSync.campChannel(self.isPaladin)
  end
  if not reuse then LiveAuras.campRoster(rows,campChannel,now) end
  local live,readable,bgReads
  if updates then live,readable=LiveAuras.updated(self.snapshot,updates,now)
  else live,readable,bgReads=tableLive(self.options, now, rows, self.globals) end
  live,readable=live or {},readable or {}
  self.viewer = self.viewer or playerName(self.globals)
  if not campChannel then self.campShare=nil
  elseif not inCombat and reason~="rescan" and readable[self.viewer] and not bgReads then
    PeerSync.shareCamp(self,rows,live,now,campChannel)
  end
  local pbfPeers, unconfirmedPaladins = {}, {}
  local advertise=not inCombat and reason~="rescan" and not reuse
  if self.isPaladin and self.viewer and not self.simulation and not self.options.disableSync then
    local members
    pbfPeers,unconfirmedPaladins,members = PPSync.trackPresence(rows,self.viewer,now,advertise)
    if not reuse then self.peerSync=PeerSync.prepare(self.peerSync,members,rows,self.viewer,self.db,now,advertise) end
  else self.peerSync=nil end
  if not reuse then Core.applyCapsOverrides(rows,self.db.capsOverrides) end
  local profile=self:Profile()
  local onlyOther=next(pbfPeers)
  if onlyOther and (next(pbfPeers,onlyOther) or pbfPeers[onlyOther]~="no response") then onlyOther=nil end
  local partners=self.peerSync and self.peerSync.partners
  local key=reuse and self.planKey or planKey(rows,profile,partners)
  local changed=force or self.planKey~=key or not self.snapshot
  local localTarget=changed and Plan.resolve(self.db,rows,{profile=profile,viewer=self.viewer,partners=partners}) or self.snapshot.localTarget
  local localAuras=changed and Auras.assign(rows,self.db.auraLocks,{profile=profile}) or self.snapshot.localAuras
  local target,auras,shared=PeerSync.resolve(self.peerSync,rows,self.db,profile,localTarget,localAuras,now,advertise)
  changed=changed or target~=self.snapshot.target or shared~=self.snapshot.shared
  self.planKey=key
  -- The fast path verified every roster token. Its lookup tables remain
  -- valid, but readability and cast exclusions still change on each scan.
  local previous=reuse and self.snapshot
  local byName=previous and previous.byName or {}
  local byGuid=previous and previous.byGuid or {}
  local byUnit=previous and previous.byUnit or {}
  local classOf=previous and previous.classOf or {}
  local excluded={}
  local bgCasts
  if bgReads and self.isPaladin and not self.simulation then
    bgCasts=reason~="PLAYER_ENTERING_WORLD" and self.snapshot and self.snapshot.bgCasts or {}
  end
  for _, row in ipairs(rows) do
    if not previous then
      byName[row.character_name]=row
      classOf[row.character_name]=row.class
      if row.guid then byGuid[row.guid]=row end
      if row.unit then byUnit[row.unit]=row end
      if row.isPlayer then byUnit.player=row end
    end
    local states=bgReads and bgReads[row.character_name]
    if bgCasts then
      local id=row.guid or row.character_name
      local family=bgCasts[id]
      if row.dead or (family~=nil and states and states[family]=="live") then bgCasts[id]=nil end
    end
    if row.connected == false or row.dead or row.visible == false or (not states and readable[row.character_name]==false) then excluded[row.character_name] = true end
  end
  local settling,observedFamilies=self.postCombatBlessings
  if settling and not bgReads and now<settling.deadline then
    observedFamilies=LiveAuras.carryMissingHealthyBlessings(live,readable,byName,settling.previous,now,excluded,self.viewer)
  end
  local displayLive=live
  if not bgReads and reason~="PLAYER_ENTERING_WORLD" then
    displayLive=LiveAuras.displayBuffs(live,readable,byName,self.snapshot,now,observedFamilies)
  end
  watchDeaths(self,bgCasts,displayLive~=live or (inCombat and #displayLive>0))
  local symbols=Casting.Symbols(self.globals)
  local forceSingles={}
  if self.viewer and symbols<=0 and not (self.isPaladin and Casting.HasUsableGreaterWithoutSymbols(g)) then
    forceSingles[self.viewer]=true
  end
  local castTarget,castAuras,authority=target,auras,shared
  local adaptive=unconfirmedPaladins
  if shared or self.peerSync and next(self.peerSync.legacy) then
    adaptive={}
    for name,value in pairs(unconfirmedPaladins) do adaptive[name]=value end
    for name in pairs(self.peerSync.legacy) do adaptive[name]=true end
    if shared then
      for name,caps in pairs(self.peerSync.partners) do adaptive[name]=caps end
      local peer=next(pbfPeers)
      if peer and self.peerSync.partners[peer] and not next(pbfPeers,peer) then onlyOther=peer end
    end
  end
  if not shared then castTarget,castAuras,authority=self:_castPlan(target,auras,rows,now) end
  local fallbackOrder, fallbackKnown
  if self.isPaladin and not self.simulation and self.db.blessingMode=="Auto" and castTarget==target then
    local priorityOptions={profile=profile,priorities=self.db.priorities}
    fallbackKnown={}
    for _, family in ipairs(Rules.ACTIVE_FAMILIES) do
      fallbackKnown[family]=Casting.HighestKnown(g,Flavor.Blessing(family).normal_ids)~=nil
    end
    fallbackOrder=function(name) return target.orders and target.orders[name] or Rules.wishlist(byName[name],priorityOptions) end
  end
  local allowSpare=false
  if fallbackOrder and profile~="PvP" then
    local others=0
    for _ in pairs(pbfPeers) do
      others=others+1
      if others==3 then allowSpare=true; break end
    end
  end
  local schedule,observed = Schedule.plan(castTarget, live, {
    allowSpare=allowSpare,
    inCombat=inCombat,
    exclude=excluded, classOf=classOf, forceSingles=forceSingles,
    viewer=self.viewer, fallbackOrder=fallbackOrder, fallbackKnown=fallbackKnown,onlyOther=onlyOther,
    adaptive=adaptive, bgCasts=bgCasts, bgReads=bgReads, readable=readable, byName=byName,
  })
  local wireOptions=previous and previous.wireOptions or self:_wireOptions(rows)
  local previousPanel=self.snapshot and self.snapshot.panel
  self.snapshot = { reason=reason, scannedAt=now, rows=rows, byName=byName, live=live, target=target, castTarget=castTarget, schedule=schedule, auras=auras,
    localTarget=localTarget,localAuras=localAuras,shared=shared,adaptive=adaptive,allowSpare=allowSpare,
    displayLive=displayLive, byGuid=byGuid, byUnit=byUnit, classOf=classOf, readable=readable, symbols=symbols, wireOptions=wireOptions, profile=profile, bgCasts=bgCasts, bgReads=bgReads,
    pbfPeers=pbfPeers, unconfirmedPaladins=unconfirmedPaladins, fallbackOrder=fallbackOrder,
    fallbackKnown=fallbackKnown,onlyOther=onlyOther }
  local flags = self:_flags(rows,now,readable)
  -- Followers cast only their accepted lane. Check the full group plan
  -- separately so an empty local lane cannot certify raid coverage.
  flags.groupTarget=target
  flags.bgRestricted=bgCasts~=nil
  flags.bgReads=bgReads
  if bgCasts and flags.auraActive==nil then flags.manualAuraId=castAuras[self.viewer] end
  if authority then flags.recommendedAuraId=(flags.playerReadable~=false or bgCasts) and flags.auraActive~=nil and castAuras[self.viewer] or nil end
  self.snapshot.flags=flags
  local widgetVM = WidgetVM.build(castTarget, schedule, rows, self.viewer, flags, live, displayLive, classOf, observed)
  widgetVM.scannedAt,widgetVM.byName=now,byName
  if not reuse and not inCombat and reason~="rescan" and not self.simulation and not self.options.disableSync then
    local retried=PPSync.retryPendingManual and PPSync.retryPendingManual(target,auras,rows,now,wireOptions)
    if retried and self.reportPendingPush then
      local status=PPSync.status()
      if status and status.state~="blocked" and status.state~="retry" and status.state~="unavailable" then
        self:_reportPush(status)
      end
    end
    if not retried and self.isPaladin and self.db.pp_sync and self.db.pp_auto_push then
      PPSync.maybePush(target, auras, rows, now, wireOptions)
    end
  end
  local panelVM = previousPanel
  if changed or not panelVM then
    panelVM=PanelVM.buildResolved(target, rows, { mode=self.db.blessingMode,auraLocks=self.db.auraLocks,auras=auras,
      ppSync=self.db.pp_sync,pallyPowerDetected=self.globals.PallyPower~=nil,profile=profile,priorities=self.db.priorities })
  end
  panelVM.authority=authority
  panelVM.profile, panelVM.priorities = profile,self.db.priorities
  local priorSync=panelVM.syncStatus or {}
  panelVM.syncStatus=PPSync.status and PPSync.status() or {}
  panelVM.settings={
    widgetEnabled=self.db.widget.enabled,pvpAutoswap=self.db.pvp_autoswap,tooltips=self.db.tooltips,
    ppSync=self.db.pp_sync,ppAutoPush=self.db.pp_auto_push,widgetLocked=self.db.widget.locked,
    widgetOrientation=self.db.widget.orientation,widgetScale=self.db.widget.scale,widgetShowSolo=self.db.widget.showSolo,
    preferSingleBlessings=self.db.widget.preferSingleBlessings,whisperOnHover=self.db.widget.whisperOnHover,
    profileOverride=self.db.profileOverride,righteousFury=self.db.righteousFury,
  }
  self.snapshot.widget, self.snapshot.panel = widgetVM, panelVM
  if self.nativePulse and not inCombat and not bgReads and not settling then
    preparePulse(self,self.snapshot,now)
    if reuse then self.snapshot.deadline=math.min(self.snapshot.deadline,self.nextFullCheck)
    else self.nextFullCheck=self.snapshot.deadline end
  end

  if self.panel then
    local cadence=reason=="visible-tick" or reason=="widget-tick" or reason=="hidden-heartbeat"
    local widgetOnly=not changed and (cadence or reason=="UNIT_AURA" or reason=="AURA_POLL" or reason=="PLAYER_REGEN_ENABLED")
    local syncChanged=priorSync.state~=panelVM.syncStatus.state or priorSync.accepted~=panelVM.syncStatus.accepted
    if not widgetOnly or (syncChanged and self.panel.tab=="PallyPower") then
      if self.panel:IsShown() then self.panel:Refresh() else self.panel:UpdateModel() end
    end
  end
  if self.widget then
    local shouldShow=self.isPaladin and self.db.widget.enabled and self.db.widget.shown and (self.db.widget.showSolo or #rows>1)
    if shouldShow and not self.widget:IsShown() then self.widget:Show()
    elseif not shouldShow and self.widget:IsShown() then self.widget:Hide()
    else self.widget:Refresh() end
  end
  self:RequestInspection(false)
  return self.snapshot
end

function Core:RequestInspection(force)
  local g=self.globals
  if not self.specApi or not g.CanInspect or not g.NotifyInspect or not g.UnitGUID then return false end
  if g.InCombatLockdown and g.InCombatLockdown() then return false end
  if (g.InspectFrame and g.InspectFrame:IsShown()) or (g.PlayerSpellsFrame and g.PlayerSpellsFrame.IsInspecting and
      g.PlayerSpellsFrame:IsInspecting() and g.PlayerSpellsFrame:IsShown()) then return false end
  local now=g.GetTime and g.GetTime() or 0
  local pending=self.pendingInspect
  if pending and now-pending.sentAt<5 then return false end
  if pending then self.pendingInspect=nil end
  if self.rescanUntil and now>=self.rescanUntil then
    if self.rescanQueue and next(self.rescanQueue) then self:_chat("Scan ended. Some group members could not be inspected.") end
    self.rescanUntil,self.rescanQueue=nil,nil
  end
  if not force and self.lastInspectAt and now-self.lastInspectAt<2 then return false end
  local best
  for _,row in ipairs((self.snapshot and self.snapshot.rows) or {}) do
    local attempt=self.inspectAttempts[row.character_name]
    local requested=self.rescanQueue and self.rescanQueue[row.character_name]
    if row.character_name~=self.viewer and row.unit and row.connected~=false and row.visible~=false and not row.dead
        and (not attempt or now-attempt>=20) and (requested or not SpecDetect.get(row.character_name,now,180))
        and plain(g,g.CanInspect(row.unit,false))==true then
      local guid=plain(g,g.UnitGUID(row.unit))
      if guid and (not best or (row.class=="PALADIN" and best.row.class~="PALADIN")) then best={row=row,guid=guid} end
    end
  end
  if not best then return false end
  self.pendingInspect={unit=best.row.unit,guid=best.guid,name=best.row.character_name,sentAt=now}
  self.lastInspectAt=now
  self.inspectAttempts[best.row.character_name]=now
  local sent=pcall(g.NotifyInspect,best.row.unit)
  if not sent then self.pendingInspect=nil end
  return sent
end

function Core:_resolveBuffAll(entry, normalOnly, canSelect, prepare)
  local action=Casting.Select(self,entry,normalOnly,canSelect,prepare)
  return action,action and action.label
end

function Core:_resolveCell(cell)
  local hint = cell.unverified and "unknown" or "healthy"
  if (cell.count or 0)==0 then return nil,nil,nil,hint end
  local selector={class=cell.class}
  local left,right=Casting.Select(self,selector),Casting.Select(self,selector,true)
  return left,right,left and left.label,not left and "unavailable" or nil
end

function Core:SetMode(mode)
  mode = mode == "Manual" and "Manual" or "Auto"
  if mode == "Manual" and not self.db.manualSeeded then
    local target = self.snapshot and self.snapshot.target or self:Refresh("manual-seed", true).target
    local manual, votes = {}, {}
    for class, entries in pairs(target.greaters or {}) do
      for _, entry in ipairs(entries) do
        manual[entry.paladin] = manual[entry.paladin] or {}
        if manual[entry.paladin][class] == nil then manual[entry.paladin][class] = entry.family end
      end
    end
    for name, entries in pairs(target.singles or {}) do
      local row=self.snapshot.byName[name]
      if row then
        for _,entry in ipairs(entries) do
          votes[entry.paladin]=votes[entry.paladin] or {}
          local byClass=votes[entry.paladin]
          byClass[row.class]=byClass[row.class] or {}
          local families=byClass[row.class]
          families[entry.family]=(families[entry.family] or 0)+1
        end
      end
    end
    for paladin,byClass in pairs(votes) do
      manual[paladin]=manual[paladin] or {}
      for class,families in pairs(byClass) do
        if manual[paladin][class]==nil then
          local winner, count
          for _,family in ipairs(Rules.ACTIVE_FAMILIES) do
            if families[family] and (not count or families[family]>count) then winner,count=family,families[family] end
          end
          manual[paladin][class]=winner
        end
      end
    end
    self.db.blessingManual, self.db.manualSeeded = manual, true
  end
  self.db.blessingMode = mode
  self:Refresh("mode", true)
  return mode
end

function Core:SetSetting(key,value)
  if key=="profileOverride" then
    self.db.profileOverride=Rules.isProfile(value) and value or nil
    self:Refresh("profile",true)
    return true
  elseif key=="righteousFury" then
    self.db.righteousFury=(value=="Tank" or value=="Off") and value or "Auto"
    self:Refresh("fury",true)
    return true
  end
  value=value and true or false
  if key=="widgetEnabled" then
    self.db.widget.enabled=value; self.db.widget.shown=value
    if self.widget then if value then self.widget:Show() else self.widget:Hide() end end
  elseif key=="pvpAutoswap" then self.db.pvp_autoswap=value
  elseif key=="tooltips" then self.db.tooltips=value
  elseif key=="ppSync" then
    self.db.pp_sync=value
    if not value and PPSync and PPSync.withdraw then PPSync.withdraw(self.viewer) end
  elseif key=="ppAutoPush" then
    self.db.pp_auto_push=value
    if not value and PPSync and PPSync.withdraw then PPSync.withdraw(self.viewer) end
  elseif key=="widgetLocked" then self.db.widget.locked=value; if self.widget then self.widget:SetLocked(value) end
  elseif key=="widgetShowSolo" then self.db.widget.showSolo=value
  elseif key=="whisperOnHover" then
    self.db.widget.whisperOnHover=value
    if self.widget then self.widget:SetWhisperOnHover(value) end
  elseif key=="preferSingleBlessings" then self.db.widget.preferSingleBlessings=value
  else return false end
  self:Refresh("setting",true)
  return true
end

function Core:CycleWidgetOrientation()
  return self.widget:SetOrientation(self.db.widget.orientation=="Vertical" and "Horizontal" or "Vertical")
end

function Core:CycleWidgetScale(delta)
  local scales=Widget.SCALES; local current=self.db.widget.scale or 1; local index=1
  for i,value in ipairs(scales) do if value==current then index=i end end
  index=((index-1+(delta or 1))%#scales)+1
  local chosen=self.widget:SetScale(scales[index])
  local settings=self.snapshot and self.snapshot.panel and self.snapshot.panel.settings
  if settings then settings.widgetScale=chosen end
  if self.panel and self.panel:IsShown() then self.panel:Refresh() end
  return chosen
end

function Core:OpenWidgetMenu(anchor)
  local menuUtil=self.globals.MenuUtil
  if menuUtil and menuUtil.CreateContextMenu and anchor then
    menuUtil.CreateContextMenu(anchor,function(_,root)
      root:CreateButton("Settings",function() self.panel:SetTab("Priorities"); self.panel:Open() end)
      root:CreateButton(self.db.widget.locked and "Unlock widget" or "Lock widget",function() self:SetSetting("widgetLocked",not self.db.widget.locked) end)
      root:CreateButton("Orientation: "..self.db.widget.orientation,function() self:CycleWidgetOrientation() end)
      root:CreateButton(string.format("Scale: %.0f%%",self.db.widget.scale*100),function() self:CycleWidgetScale(1) end)
    end)
    return true
  end
  self.panel:SetTab("Priorities"); self.panel:Open(); return false
end

function Core:SetPin(member, family, paladin)
  if type(member)~="string" or member=="" then return false,"invalid_member" end
  if family~=nil and not Flavor.FAMILY_KEY[family] then return false,"invalid_family" end
  if family == nil then self.db.blessingOverrides[member] = nil
  else self.db.blessingOverrides[member] = { family=family, paladin=paladin } end
  self:Refresh("pin", true); return true
end

function Core.PinChoices()
  local ids={0,1,4}
  local labels={[0]="Wisdom",[1]="Might",[4]="Kings"}
  local out={}
  for _,family in ipairs(ids) do out[#out+1]={label=labels[family],family=family} end
  out[#out+1]={label="Clear pin",family=nil}
  return out
end

function Core:OpenPinChooser(member, anchor)
  local choices=Core.PinChoices()
  local menuUtil=self.globals.MenuUtil
  if menuUtil and menuUtil.CreateContextMenu and anchor then
    menuUtil.CreateContextMenu(anchor,function(_,root)
      for _,choice in ipairs(choices) do
        if choice.family~=nil then
          local menu=root:CreateButton(choice.label)
          menu:CreateButton("Automatic caster",function() self:SetPin(member,choice.family) end)
          for _,row in ipairs(self.snapshot.rows) do
            if row.class=="PALADIN" and row.connected~=false then
              menu:CreateButton(row.character_name,function() self:SetPin(member,choice.family,row.character_name) end)
            end
          end
        else root:CreateButton(choice.label,function() self:SetPin(member,nil) end) end
      end
    end)
    return true
  end
  if self.globals.EasyMenu and self.globals.CreateFrame then
    self.pinMenuFrame=self.pinMenuFrame or self.globals.CreateFrame("Frame","PallyBuffsForeverPinMenu",anchor,"UIDropDownMenuTemplate")
    local menu={}
    for _,choice in ipairs(choices) do menu[#menu+1]={text=choice.label,func=function() self:SetPin(member,choice.family) end} end
    self.globals.EasyMenu(menu,self.pinMenuFrame,"cursor",0,0,"MENU")
    return true
  end
  return false,"menu_unavailable"
end

function Core:_chat(message)
  local g=self.globals
  local line="[Pally Buffs Forever] "..message
  if g.DEFAULT_CHAT_FRAME and g.DEFAULT_CHAT_FRAME.AddMessage then g.DEFAULT_CHAT_FRAME:AddMessage(line)
  elseif g.print then g.print(line) end
end

function Core:Rescan()
  local g=self.globals
  if self.simulation then self:_chat("Scan is disabled in simulation."); return self.snapshot end
  if g.InCombatLockdown and g.InCombatLockdown() then
    self.pendingRescan=true
    self:_chat("Scan queued until combat ends.")
    return self.snapshot
  end
  self.pendingRescan=nil
  local detected=self.specApi and SpecDetect.detect("player",false,self.specApi)
  local spec=detected and detected.spec
  local result=spec and ("Detected %s."):format(spec) or "Your spec could not be confirmed."
  local count=0
  if self.specApi and g.CanInspect and g.NotifyInspect and g.UnitGUID then
    self.rescanQueue={}
    for _,row in ipairs((self.snapshot and self.snapshot.rows) or {}) do
      if row.character_name~=self.viewer then
        self.rescanQueue[row.character_name]=true
        count=count+1
      end
    end
    self.rescanUntil=count>0 and ((g.GetTime and g.GetTime() or 0)+120) or nil
    self.inspectAttempts={}
  end
  if self.options.onRescan then self.options.onRescan() end
  local snapshot=self:Refresh("rescan", true)
  self:RequestInspection(true)
  if count>0 then
    local group=count==1 and "group member" or "group members"
    self:_chat(("Scan started. %s Inspecting %d %s when available."):format(result,count,group))
  else self:_chat("Scan complete. "..result) end
  return snapshot
end

function Core:_reportPush(status)
  local state=status and status.state
  self.reportPendingPush=state=="blocked" or state=="retry" or state=="unavailable"
  if state=="sent" then
    local count=status.accepted
    self:_chat(("Push complete. The client accepted %d assignment %s for your group."):format(count,count==1 and "message" or "messages"))
  elseif state=="local" then self:_chat("Push complete. Applied the assignments to your PallyPower.")
  elseif state=="empty" then self:_chat("Push found no assignments to send.")
  elseif state=="no-pallypower" then self:_chat("Push couldn't apply the plan. PallyPower is unavailable and you're solo.")
  elseif state=="blocked" then self:_chat("Push queued. The client is blocking group addon messages.")
  elseif self.reportPendingPush then self:_chat("Push waiting to retry group addon messages.")
  else self:_chat("Push status is unavailable.") end
end

function Core:Push()
  if self.simulation then self:_chat("Push is disabled in simulation."); return false,0 end
  if self.globals.InCombatLockdown and self.globals.InCombatLockdown() then
    self.pendingPush=true
    if self.snapshot and self.snapshot.panel then self.snapshot.panel.syncStatus={state="queued-combat"} end
    if self.panel and self.panel:IsShown() then self.panel:Refresh() end
    self:_chat("Push queued until combat ends.")
    return false,0
  end
  local s = self.snapshot or self:Refresh("push", true)
  local ok,count,status=PPSync.forcePush(s.target, s.auras, s.rows, nil, s.wireOptions)
  if s.panel then s.panel.syncStatus=PPSync.status and PPSync.status() end
  if self.panel and self.panel:IsShown() then self.panel:Refresh() end
  self:_reportPush(status)
  return ok,count,status
end

function Core:WhisperAssignments()
  if not self.isPaladin or self.whispering then return false end
  local g = self.globals
  if self.simulation then self:_chat("Whisper is disabled in simulation."); return false end
  if g.InCombatLockdown and plain(g,g.InCombatLockdown())~=false then
    self:_chat("Whisper is available outside combat.")
    return false
  end
  local snapshot = self.snapshot
  local partners=snapshot.shared and self.peerSync and self.peerSync.confirmed
  local reports = Whisper.build(snapshot.target,snapshot.rows,self.viewer,partners)
  if #reports==0 then
    self:_chat("No online Paladins need assignment whispers.")
    return false
  end

  local now=g.GetTime and g.GetTime() or 0
  if self.lastWhisperAt and now-self.lastWhisperAt<2 then return false end
  local caption=self.widget and self.widget.whisper and self.widget.whisper.caption
  if caption then caption:SetText("Sending") end
  self.whispering = true
  return Whisper.send(g,reports,function()
    return not self.simulation and (not g.IsInGroup or plain(g,g.IsInGroup())==true)
      and (not g.InCombatLockdown or plain(g,g.InCombatLockdown())==false)
  end,function(completed,reason)
    self.whispering = nil
    if not reason and completed>0 then
      self.lastWhisperAt=g.GetTime and g.GetTime()
      if caption then
        caption:SetText("Sent "..completed)
        g.C_Timer.After(2,function()
          if not self.whispering and (not self.lastWhisperAt or g.GetTime()-self.lastWhisperAt>=2) then
            caption:SetText("Whisper")
          end
        end)
      end
      return
    end
    if caption then caption:SetText("Whisper") end
    local recipients = ("%d %s"):format(completed,completed==1 and "Paladin" or "Paladins")
    if reason=="unavailable" then self:_chat("Whisper is unavailable in this client.")
    elseif reason=="blocked" then self:_chat("The client stopped accepting whispers. Completed "..recipients..".")
    elseif reason=="stopped" then self:_chat("Whisper batch stopped. Completed "..recipients..".")
    else self:_chat("No assigned Paladins are still available to whisper.") end
  end)
end

function Core:Debug()
  local snapshot=self.snapshot or self:Refresh("debug",false)
  local lines={ ("%s / %s · %d players · %d planned refreshes"):format(snapshot.profile,self.db.blessingMode,
    #snapshot.rows,#snapshot.schedule.actions) }
  local messages,channel=PPSync.dryRun(snapshot.target,snapshot.auras,snapshot.rows,snapshot.wireOptions)
  lines[#lines+1]=("PallyPower: %s · %d planned messages"):format(channel or "solo",#messages)
  local peers, coverage, seen = {}, {}, {}
  for name,status in pairs(snapshot.pbfPeers) do peers[#peers+1]=name.." ("..status..")" end
  table.sort(peers)
  if #peers>0 then lines[#lines]=lines[#lines].." · PBF peers: "..table.concat(peers,", ") end
  if snapshot.shared then lines[#lines]=lines[#lines].." · "..snapshot.shared end
  for _,entry in ipairs(snapshot.schedule.actions) do
    if entry.coverageBy then coverage[entry.target]=entry end
  end
  for _,buff in ipairs(snapshot.live) do
    local blessing=Flavor.Blessing(buff.family)
    if blessing then
      local list=seen[buff.player] or {}
      local caster=buff.camp and "campfire" or buff.paladin or (buff.fromPlayer==false and "other" or "unknown")
      list[#list+1]=blessing.name:gsub("^Blessing of ","").." ("..caster..")"
      seen[buff.player]=list
    end
  end
  for _,row in ipairs(snapshot.rows) do
    local blessings={}
    for _,assignment in ipairs(snapshot.target.perPlayer[row.character_name] or {}) do
      local blessing=Flavor.Blessing(assignment.family)
      if blessing then blessings[#blessings+1]=blessing.name:gsub("Blessing of ","").." ("..assignment.paladin..")" end
    end
    local cover = coverage[row.character_name]
    if cover then
      local blessing = Flavor.Blessing(cover.family)
      blessings[#blessings+1]=blessing.name:gsub("Blessing of ","").." ("..cover.paladin..", temporary)"
    end
    local actual=seen[row.character_name]
    local observed=actual and table.concat(actual,", ") or (snapshot.readable[row.character_name] and "none" or "unavailable")
    local spec=row.meleeSurvival and "Survival (melee)" or row.spec or "Class fallback"
    lines[#lines+1]=row.character_name.." · "..spec.." · Plan "..table.concat(blessings,", ").." · Seen "..observed
  end
  local g=self.globals
  if g.IsInInstance and select(2,g.IsInInstance())=="pvp" then
    local counts,total={[0]=0,[1]=0,[4]=0},0
    for _,row in ipairs(snapshot.rows) do
      if row.visible and row.connected and not row.dead then
        local name=row.character_name
        local states=snapshot.bgReads and snapshot.bgReads[name]
        total=total+1
        for _,family in ipairs(Rules.ACTIVE_FAMILIES) do
          if snapshot.readable[name] or (states and states[family]=="live") then
            counts[family]=counts[family]+1
          end
        end
      end
    end
    lines[#lines+1]=("BG readable at last scan (%s): Kings %d/%d, Wisdom %d/%d, Might %d/%d"):format(
      snapshot.bgReads and "per spell" or "standard",counts[4],total,counts[0],total,counts[1],total)
  end
  self.db.lastDebug=lines
  for _,line in ipairs(lines) do if self.globals.print then self.globals.print("[Pally Buffs Forever] "..line) end end
  return lines
end

function Core:ToggleSimulation()
  if self.globals.InCombatLockdown and self.globals.InCombatLockdown() then return false end
  if self.simulation then
    self.simulation=nil
    self:Refresh("simulation-ended",true)
    return false
  end
  local samples={ {"WARRIOR","Fury"},{"ROGUE","Combat"},{"PRIEST","Holy"},{"DRUID","Feral"},
    {"PALADIN","Holy"},{"HUNTER","Survival"},{"MAGE","Frost"},{"WARLOCK","Affliction"},{"SHAMAN","Enhancement"} }
  local rows,readable,classes={}, {}, {}
  local viewer=self.viewer or "Practice Paladin"
  for index=1,40 do
    local sample=samples[(index-1)%#samples+1]
    local class=index==1 and "PALADIN" or sample[1]
    local name=index==1 and viewer or ("Practice %s %02d"):format(class:sub(1,1)..class:sub(2):lower(),index)
    local spec=index==1 and "Protection" or sample[2]
    local role=index==1 and "Tank" or ((spec=="Holy" and "Healer") or "DPS")
    rows[#rows+1]={character_name=name,class=class,spec=spec,role=role,level=60,group_number=math.ceil(index/5),
      meleeSurvival=class=="HUNTER" and index%2==0, canKings=class=="PALADIN" or nil}
    readable[name],classes[name]=true,class
  end
  local opts={profile="Raid",priorities=self.db.priorities,viewer=viewer}
  local target=Solver.compute(rows,{},opts)
  local auras=Auras.assign(rows,{})
  local live={}
  for index,row in ipairs(rows) do
    if index%3~=0 then
      for _,assignment in ipairs(target.perPlayer[row.character_name] or {}) do
        live[#live+1]={player=row.character_name,family=assignment.family,remaining=120+index*80,isGreater=assignment.via=="greater"}
      end
    end
  end
  local flags={isTank=true,rfRemaining=720,rfActive=true,recommendedAuraId=auras[viewer],readable=readable}
  local widget=WidgetVM.build(target,Schedule.plan(target,live,{classOf=classes}),rows,viewer,flags,live)
  local panel=PanelVM.buildResolved(target,rows,{mode="Auto",profile="Raid",auras=auras, priorities=self.db.priorities})
  panel.profile, panel.authority, panel.priorities="Raid","40-player simulation · casting and sync disabled",self.db.priorities
  self.simulation={widget=widget,panel=panel}
  self.panel:SetTab("Assignments"); self.panel:Open()
  self.widget:Refresh()
  return true
end

function Core:KingsOverrideCommand(args)
  local name,action=tostring(args or ""):match("^%s*(.-)%s+(%S+)%s*$")
  local messages={}
  if not name then
    local names={}; for key in pairs(self.db.capsOverrides) do names[#names+1]=key end; table.sort(names)
    if #names==0 then messages[1]="No Kings capability overrides." else
      messages[1]="Kings capability overrides:"
      for _,key in ipairs(names) do messages[#messages+1]=key..": "..(self.db.capsOverrides[key].canKings and "on" or "off") end
    end
  else
    action=string.lower(action); local key=nameKey(name)
    if action=="on" or action=="off" then
      self.db.capsOverrides[key]={canKings=action=="on"}; messages[1]=name.." Kings capability: "..action
    elseif action=="clear" then
      self.db.capsOverrides[key]=nil; messages[1]=name.." Kings capability override cleared."
    else messages[1]="Usage: /pbf kings <paladin> on|off|clear" end
  end
  for _,message in ipairs(messages) do if self.globals.print then self.globals.print("[Pally Buffs Forever] "..message) end end
  self:Refresh("kings-override",true)
  return messages
end

function Core:Slash(args)
  args = tostring(args or ""):match("^%s*(.-)%s*$")
  local command = string.lower(args:match("^(%S+)") or "")
  if command == "widget" then
    if not self.isPaladin then return false end
    self.db.widget.enabled=true
    self.db.widget.shown=not self.widget:IsShown()
    return self:Refresh("widget",true)
  elseif command == "show" then return self.panel:Open()
  elseif command == "hide" then self.panel:Close(); self.db.widget.shown=false; return self.widget:Hide()
  elseif command == "rescan" then return self:Rescan()
  elseif command == "push" then return self:Push()
  elseif command == "debug" then return self:Debug()
  elseif command == "sim" then return self:ToggleSimulation()
  elseif command == "kings" then return self:KingsOverrideCommand(args:match("^%S+%s*(.-)$"))
  elseif command == "reset" then self.panel:SetTab("Widget"); self.panel:Open(); return self.panel:RequestReset("positions")
  elseif command == "manual" then return self:SetMode("Manual")
  elseif command == "auto" then return self:SetMode("Auto") end
  return self.panel:Toggle()
end

local function handleEvent(self,event,arg1,arg2,arg3,arg4)
  if event=="INSPECT_READY" then
    local pending=self.pendingInspect
    local supplied=plain(self.globals,arg1)
    if not pending or not supplied or pending.guid~=supplied then return false end
    self.pendingInspect=nil
    local current=self.globals.UnitGUID and plain(self.globals,self.globals.UnitGUID(pending.unit))
    if current~=pending.guid then return false end
    local prior=self.snapshot and self.snapshot.byName[pending.name]
    local detected=SpecDetect.detect(pending.unit,true,self.specApi,prior)
    if detected and self.rescanQueue and self.rescanQueue[pending.name] then
      self.rescanQueue[pending.name]=nil
      if not next(self.rescanQueue) then
        self.rescanQueue,self.rescanUntil=nil,nil
        self:_chat("Group talent scan complete.")
      end
    end
    if self.globals.ClearInspectPlayer then self.globals.ClearInspectPlayer() end
    self:Refresh(event,true)
    return true
  end
  if event=="CHAT_MSG_ADDON" and PPSync and PPSync.onAddonMessage then
    if not self.isPaladin or self.options.disableSync or self.simulation then return false end
    local message=plain(self.globals,arg2)
    if type(message)=="string" and message:sub(1,2)=="C1" then
      if self.snapshot and LiveAuras.campsEnabled(self.globals) and
          PeerSync.receiveCamp(self.snapshot.rows,message,arg4,arg3,self.globals.GetTime()) then
        self:Refresh(event,false)
      end
      return true
    end
    local handled, changed = PPSync.onAddonMessage(arg1,arg2,arg4,nil,self.viewer,arg3)
    if not handled then
      handled,changed=PeerSync.receive(self.peerSync,plain(self.globals,arg2),arg4,
        arg3,self.viewer,self.globals.GetTime())
    end
    if changed then self:Refresh(event,false) end
    return handled
  end
  if event=="GROUP_ROSTER_UPDATE" and self.isPaladin and self.globals.IsInGroup then
    local inGroup = plain(self.globals, self.globals.IsInGroup())
    if type(inGroup)=="boolean" then
      local joined = inGroup and not self.wasInGroup
      self.wasInGroup = inGroup
      if joined and self.db.blessingMode=="Manual" then
        self:_chat("Manual mode is active. This group may have missing or unintended blessing assignments. Check Group Plan with /pbf or type /pbf auto to switch to Auto.")
      end
    end
  end
  if (event=="PLAYER_TALENT_UPDATE" or event=="SPELLS_CHANGED" or event=="TRAIT_CONFIG_UPDATED"
      or event=="ACTIVE_PLAYER_SPECIALIZATION_CHANGED" or event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="PLAYER_REGEN_ENABLED") and self.specApi then
    SpecDetect.detect("player",false,self.specApi)
  end
  if event == "UNIT_AURA" then
    local unit=plain(self.globals,arg1)
    if unit~="player" and not (type(unit)=="string" and (unit:match("^party%d+$") or unit:match("^raid%d+$"))) then return end
    local timer=self.globals.C_Timer
    if timer and timer.After then
      self.dirtyUnits=self.dirtyUnits or {}
      self.dirtyUnits[unit]=true
      if not self.auraPending then
        self.auraPending=true
        timer.After(0.12,self.pollAuras)
      end
      return
    end
  end
  local snapshot=self:Refresh(event, event == "SPELLS_CHANGED")
  if event=="PLAYER_REGEN_ENABLED" then
    if self.pendingRescan then snapshot=self:Rescan() end
    if self.pendingPush then self.pendingPush=nil; self:Push() end
  end
  return snapshot
end

function Core:OnEvent(event, ...)
  if event=="UNIT_AURA" and self.globals.InCombatLockdown and self.globals.InCombatLockdown() then return true end
  if event=="CHAT_MSG_ADDON" and plain(self.globals,...)~=PPSync.ELECTION_PREFIX then return false end
  -- Catch short deaths between ticks without rebuilding the plan on health changes.
  if event=="PLAYER_REGEN_DISABLED" and self.snapshot then
    watchDeaths(self,self.snapshot.bgCasts,#self.snapshot.displayLive>0)
  end
  if event=="UNIT_FLAGS" or event=="UNIT_HEALTH" then
    if self.snapshot and self.watchingDeaths then
      local unit=plain(self.globals,...)
      if type(unit)=="string" and (unit=="player" or unit:match("^raid%d+$") or unit:match("^party%d+$")) then
        observeDeath(self.options.rosterApi,self.snapshot,unit)
      end
    end
    return true
  end
  local ok, result = pcall(handleEvent,self,event,...)
  if not ok and self.globals.print then
    local message=tostring(result)
    if self.lastError~=message then self.globals.print("[Pally Buffs Forever] "..message) end
    self.lastError=message
  end
  return ok, result
end

local EVENTS = { "PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","PARTY_LEADER_CHANGED","UNIT_AURA",
  "UPDATE_SHAPESHIFT_FORM",
  "PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","SPELLS_CHANGED","PLAYER_TALENT_UPDATE","INSPECT_READY","CHAT_MSG_ADDON",
  "BAG_UPDATE_DELAYED","TRAIT_CONFIG_UPDATED","ACTIVE_PLAYER_SPECIALIZATION_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","UNIT_CONNECTION" }

function Core.bootstrap(globals, options)
  globals, options = globals or _G, options or {}
  globals.PallyBuffsForeverDB = Core.normalizeDB(globals.PallyBuffsForeverDB)
  local isPaladin=not globals.UnitClass or select(2,globals.UnitClass("player"))=="PALADIN"
  local self = setmetatable({ globals=globals, options=options, db=globals.PallyBuffsForeverDB, viewer=playerName(globals),
    isPaladin=isPaladin, inspectAttempts={} }, Core)
  self.pollAuras=function()
    self.auraPending=false
    self:OnEvent("AURA_POLL")
  end
  self.wasInGroup = isPaladin and globals.IsInGroup and plain(globals, globals.IsInGroup()) == true
  if not options.rosterApi and not options.rows then
    self.nativePulse=isPaladin and not options.live and not options.virtual
    local rosterApi=Roster.defaultApi(globals)
    self.specApi=SpecDetect.defaultAPI(globals)
    SpecDetect.detect("player",false,self.specApi)
    rosterApi.capsOf=function(unit)
      local now=globals.GetTime and globals.GetTime() or 0
      local name=rosterApi.unitName(unit)
      local fresh=SpecDetect.get(name,now,name~=self.viewer and 180 or nil)
      if fresh then return fresh end
      -- Expiration schedules a new inspection. Keep the last confirmed
      -- build for this group member until the new talents arrive.
      -- RequestInspection still checks the expiring cache directly.
      local prior=self.snapshot and self.snapshot.byName[name]
      if prior and (prior.spec or prior.meleeSurvival) and prior.guid and prior.guid==rosterApi.unitGUID(unit) then
        return prior.detection
      end
    end
    options.rosterApi=rosterApi
  end
  local virtual = options.virtual and true or false
  self.panel = Panel.new({ virtual=virtual, createFrame=globals.CreateFrame,position=self.db.panel.position,
    onPosition=function(position) self.db.panel.position=position end,
    viewModel=function() return self.simulation and self.simulation.panel or self.snapshot and self.snapshot.panel or {} end,
    onAction=function(action,anchor)
      if action.type == "rescan" then return self:Rescan() end
      if action.type == "push" then return self:Push() end
      if self.simulation then return end
      if action.type == "editPin" then
        self:OpenPinChooser(action.member,anchor)
      elseif action.type == "setAura" then
        if action.aura==nil or Flavor.AURAS[action.aura] then
          self.db.auraLocks[action.paladin]=action.aura
          self:Refresh("aura",true)
        end
      elseif action.type == "selectAura" then
        self.db.auraLocks[action.paladin] = ((self.db.auraLocks[action.paladin] or 0) % #Flavor.AURAS) + 1
        self:Refresh("aura", true)
      elseif action.type == "cycleAura" then
        local current=self.db.auraLocks[action.paladin] or 1
        self.db.auraLocks[action.paladin]=((current-1+(action.delta or 1))%#Flavor.AURAS)+1
        self:Refresh("aura",true)
      elseif action.type == "cycleAssignment" and self.db.blessingMode=="Manual" then
        local lane=self.db.blessingManual[action.paladin] or {}; self.db.blessingManual[action.paladin]=lane
        local taken={}
        for paladin,assignments in pairs(self.db.blessingManual) do
          if paladin~=action.paladin and type(assignments)=="table" and assignments[action.class]~=nil then
            taken[assignments[action.class]]=true
          end
        end
        local current=lane[action.class]; if current==nil then current=false end
        local nextFamily=GridEdit.nextFamily(current,{false,4,0,1},taken,action.delta or 1)
        lane[action.class]=nextFamily
        self:Refresh("assignment",true)
      elseif action.type == "setMode" then self:SetMode(action.mode)
      elseif action.type == "setSetting" then self:SetSetting(action.key,action.value)
      elseif action.type == "setPriority" then self:SetPriority(action.profile,action.key,action.order)
      elseif action.type == "resetProfile" then
        if Rules.isProfile(action.profile) then self.db.priorities[action.profile]={}; self:Refresh("reset-priorities",true) end
      elseif action.type == "cycleOrientation" then self:CycleWidgetOrientation()
      elseif action.type == "cycleScale" then self:CycleWidgetScale(action.delta)
      end
    end,
    onReset=function(kind)
      if self.simulation then return end
      if kind=="positions" then self.panel:ResetPosition(); self.widget:ResetPosition()
      elseif kind=="manual" then self.db.blessingManual={}; self.db.manualSeeded=false
      elseif kind=="pins" then self.db.blessingOverrides={} end
      self:Refresh("reset",true)
    end,
  })
  self.widget = Widget.new({ virtual=virtual or not isPaladin, live=true, createFrame=globals.CreateFrame, inCombat=globals.InCombatLockdown,position=self.db.widget.position,
    timer=not virtual and globals.C_Timer or nil,
    viewModel=function() return self.simulation and self.simulation.widget or self.snapshot and self.snapshot.widget or {cells={},buffAll={}} end,
    memberRows=function(cache)
      if not self.simulation then return ClassFlyout.BuildRows(globals,self.snapshot,self.viewer,cache) end
    end,
    onWhisper=function() self:WhisperAssignments() end,
    onHeartbeat=function(cadence) self:Refresh(cadence=="visible" and "widget-tick" or "hidden-heartbeat") end,
    tooltipsEnabled=function() return self.db.tooltips end,
    onMenu=function(anchor) self:OpenWidgetMenu(anchor) end,
    resolveBuffAllMacro=function(entry,normalOnly,canSelect,prepare)
      if not self.simulation then return self:_resolveBuffAll(entry,normalOnly,canSelect,prepare) end
    end,
    resolveCellMacros=function(cell) if not self.simulation then return self:_resolveCell(cell) end end,
    resolveSelf=function(kind,auraId) if not self.simulation and self.snapshot then return Casting.Self(self,kind,auraId) end end,
    validateCast=function(choice) return not self.simulation and Casting.Validate(self,choice) end,
    onBattlegroundCast=function(action) self:_confirmBattlegroundCast(action) end,
    onConfigChange=function(key,value) self.db.widget[key]=value end,
  }, self.db.widget)
  self:Refresh("bootstrap", true)
  if globals.SlashCmdList then
    globals.SLASH_PALLYBUFFSFOREVER1 = "/pbf"
    globals.SLASH_PALLYBUFFSFOREVER2 = "/pallybuffs"
    globals.SlashCmdList.PALLYBUFFSFOREVER = function(args) return self:Slash(args) end
  end
  if not virtual and globals.CreateFrame then
    self.eventFrame = globals.CreateFrame("Frame")
    for _, event in ipairs(EVENTS) do pcall(self.eventFrame.RegisterEvent,self.eventFrame,event) end
    self.eventFrame:SetScript("OnEvent", function(_, event, ...) self:OnEvent(event, ...) end)
  end
  globals.PallyBuffsForever = self
  return self
end

if type(ns) == "table" then
  ns.Blessings = ns.Blessings or {}; ns.Blessings.Core = Core
  local frame = _G.CreateFrame and _G.CreateFrame("Frame")
  if frame then
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", function(_, _)
      if not _G.PallyBuffsForever then Core.bootstrap(_G) end
    end)
  end
end

return Core
