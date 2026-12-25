local _, ns = ...
local Rules = require and require('Blessings.Rules') or (ns and ns.Blessings.Rules)
local Flavor = require and require('Flavor') or (ns and ns.Blessings.Flavor)
local SpecDetect = require and require('SpecDetect') or (ns and ns.Blessings.SpecDetect)
local Roster = require and require('Roster') or (ns and ns.Blessings.Roster)

local LiveAuras = {}
local plain = SpecDetect.plain
local auraBySpell, furyBySpell = {}, {}
for _, aura in ipairs(Flavor.AURAS) do
  for _, id in ipairs(aura.spell_ids or { aura.spell_id }) do auraBySpell[id] = aura.id end
end
for _, id in ipairs(Flavor.RF.spell_ids) do furyBySpell[id] = true end

-- A battleground can keep the aura restriction active between fights.
-- This is independent of the user's priority profile.
function LiveAuras.restrictedBattleground(g)
  if not g.IsInInstance then return false end
  local inside,kind=g.IsInInstance()
  local secrets=g.C_Secrets
  return inside and kind=="pvp" and secrets and secrets.ShouldAurasBeSecret
    and plain(g,secrets.ShouldAurasBeSecret())==true
end

local function allowed(g)
  if g.InCombatLockdown and plain(g, g.InCombatLockdown()) ~= false then return false end
  local secrets = g.C_Secrets
  if secrets and secrets.ShouldAurasBeSecret and plain(g, secrets.ShouldAurasBeSecret()) ~= false then return false end
  return true
end

local function available(g,unit)
  if g.UnitExists and plain(g, g.UnitExists(unit)) ~= true then return nil end
  if g.UnitIsVisible and plain(g, g.UnitIsVisible(unit)) ~= true then return nil end
  if g.UnitIsConnected and plain(g, g.UnitIsConnected(unit)) ~= true then return nil end
  if g.UnitIsDeadOrGhost and plain(g, g.UnitIsDeadOrGhost(unit)) ~= false then return nil end
  return true
end

local function getAuras(g, unit, filter)
  if not available(g,unit) then return end
  local api = g.C_UnitAuras
  if not api then return nil end
  filter = filter or 'HELPFUL'
  if api.GetUnitAuras then
    local auras = plain(g, api.GetUnitAuras(unit, filter))
    if type(auras) == 'table' then return auras end
    return nil
  end
  if not api.GetAuraDataByIndex then return nil end
  local auras = {}
  for index = 1, 80 do
    local aura = api.GetAuraDataByIndex(unit, index, filter)
    if g.issecretvalue and g.issecretvalue(aura) then return nil end
    if not aura then return auras end
    auras[#auras+1] = aura
  end
  return nil -- A truncated scan cannot prove a blessing is absent.
end

local function appendBuff(g, buffs, player, now, id, aura, record, scratch)
  local expires = plain(g, aura.expirationTime)
  if type(expires) ~= 'number' or expires <= 0 then return false end
  if expires > now then
    record = record or Flavor.Spell(id)
    local source = plain(g, aura.sourceUnit)
    local fromPlayer = plain(g, aura.isFromPlayerOrPlayerPet)
    local caster = type(source) == 'string' and SpecDetect.unitName(g, source) or nil
    if not caster and fromPlayer == true then caster = SpecDetect.unitName(g, 'player') end
    local index = #buffs+1
    local buff = scratch and scratch[index] or {}
    buff.player, buff.paladin, buff.fromPlayer = player, caster, fromPlayer
    buff.family, buff.remaining = Rules.BLESSING[record.family], expires-now
    buff.isGreater, buff.spellId = record.greater, id
    buffs[index] = buff
  end
  return true
end

-- The raid profile can also be selected outdoors. Only the instance
-- disables camp benefits, independently of the saved priorities.
function LiveAuras.campsEnabled(g)
  if not g.IsInInstance then return true end
  local inside,kind=g.IsInInstance()
  return not inside or kind~="raid"
end

local CAMP_BENEFITS=1229741
local campEffects={[1230098]=Rules.BLESSING.KINGS,[1230164]=Rules.BLESSING.MIGHT,[1230587]=Rules.BLESSING.WISDOM}
-- C1 wire order. Only three blessing equivalents are shared.
local campIDs={1230098,1230587,1230164}
local reports={}
local reportChannel
local campNames
local function initCampNames(g)
  campNames={}
  local function register(effect,id,english)
    campNames[english]=effect
    local name=g.C_Spell and g.C_Spell.GetSpellName and plain(g,g.C_Spell.GetSpellName(id))
    if type(name)=="string" and name~="" then campNames[name]=effect end
  end
  register(1230098,1229745,"Fish Bowl")
  register(1230098,1262990,"Fishing Rack")
  register(1230098,1262998,"Fishing Hut")
  register(1230164,1230161,"Lodestone")
  register(1230164,1262975,"Rock Garden")
  register(1230164,1263071,"Molten Foundry")
  register(1230587,1230564,"Mana Well")
  register(1230587,1263005,"Fermenter")
  register(1230587,1263078,"Alchemy Laboratory")
end

local function addCamp(buffs,player,id,remaining)
  for _,b in ipairs(buffs) do
    if b.spellId==id then b.remaining=math.max(b.remaining,remaining); return end
  end
  -- No caster. A perk never consumes a Paladin's slot.
  buffs[#buffs+1]={player=player,family=campEffects[id],camp=true,spellId=id,
    remaining=remaining,isGreater=false}
end

-- Camp Benefits groups the features under a single aura. Its presence
-- alone says nothing about which blessings the player can skip.
local function readCamp(g,unit,index,aura,buffs,player,remaining)
  local api=g.C_TooltipInfo
  if not api then return end
  local instance=plain(g,aura.auraInstanceID)
  local data
  if instance and api.GetUnitBuffByAuraInstanceID then
    data=plain(g,api.GetUnitBuffByAuraInstanceID(unit,instance,"HELPFUL"))
  end
  if not data and api.GetUnitAura then data=plain(g,api.GetUnitAura(unit,index,"HELPFUL")) end
  local lines=data and plain(g,data.lines)
  if not lines then return end
  if not campNames then initCampNames(g) end
  for _,line in ipairs(lines) do
    local text=plain(g,line.leftText)
    if type(text)=="string" then
      for name,effect in pairs(campNames) do
        if text:find(name,1,true) then addCamp(buffs,player,effect,remaining) end
      end
    end
  end
end

-- Other players' Camp Benefits tooltips can mirror the viewer's own
-- choices (Forever bug 2433158). Only read tooltip text for ourselves.
-- A report augments a live matching aura, never creates one by itself.
function LiveAuras.campRoster(rows,channel,now)
  if reportChannel~=channel then
    reportChannel=channel
    if next(reports) then reports={} end
  end
  for guid,report in pairs(reports) do
    local keep=false
    if now<report.untilAt then
      for _,row in ipairs(rows) do
        if row.guid==guid and row.connected~=false and not row.dead then keep=true; break end
      end
    end
    if not keep then reports[guid]=nil end
  end
end

function LiveAuras.campDeadline(deadline)
  for _,report in pairs(reports) do deadline=math.min(deadline,report.untilAt) end
  return deadline
end

function LiveAuras.reportCamp(guid,channel,mask,seconds,now)
  if not guid or not channel or channel~=reportChannel then return false end
  local old=reports[guid]
  if mask==0 then reports[guid]=nil; return old~=nil end
  local expires=now+seconds
  if old and old.mask==mask and now<old.untilAt and math.abs(old.expires-expires)<=2 then
    old.untilAt=now+90
    return false
  end
  reports[guid]={mask=mask,expires=expires,untilAt=now+90}
  return true
end

function LiveAuras.ownCamp(live,viewer)
  local mask,remaining=0,0
  for _,b in ipairs(live) do
    if b.camp and b.player==viewer and b.remaining>0 then
      for i,id in ipairs(campIDs) do
        if b.spellId==id then
          mask=mask+2^(i-1)
          remaining=math.max(remaining,b.remaining)
        end
      end
    end
  end
  return mask,math.ceil(remaining)
end

local function combinedCamp(g,unit,index,aura,buffs,player,now,expires)
  if unit=="player" or (g.UnitIsUnit and plain(g,g.UnitIsUnit(unit,"player"))==true) then
    return readCamp(g,unit,index,aura,buffs,player,expires-now)
  end
  local guid=g.UnitGUID and plain(g,g.UnitGUID(unit))
  local report=reports[guid]
  if not report or now>=report.untilAt then return end
  local instance=plain(g,aura.auraInstanceID)
  if math.abs(report.expires-expires)>5 or (report.instance and instance~=report.instance) then
    -- A report can arrive just before UNIT_AURA. Discard an already
    -- matched report when the client observes a replacement aura.
    if report.matched then reports[guid]=nil end
    return
  end
  report.matched,report.instance=true,instance
  for i,id in ipairs(campIDs) do
    if math.floor(report.mask/2^(i-1))%2==1 then addCamp(buffs,player,id,expires-now) end
  end
end

local function readBuffs(g, unit, player, now, scratch)
  local auras = getAuras(g, unit)
  if not auras then return nil end
  local hasCamp
  local buffs = scratch and scratch.list or {}
  for i=#buffs,1,-1 do buffs[i]=nil end
  for index, aura in ipairs(auras) do
    aura = plain(g, aura)
    local id = aura and plain(g, aura.spellId)
    if type(id) ~= 'number' then return nil end
    local record = Flavor.Spell(id)
    if record then
      if not appendBuff(g,buffs,player,now,id,aura,record,scratch) then return nil end
    elseif (id==CAMP_BENEFITS or campEffects[id]) and LiveAuras.campsEnabled(g) then
      local expires=plain(g,aura.expirationTime)
      if type(expires)=="number" and expires>now then
        if id==CAMP_BENEFITS then
          hasCamp=true
          combinedCamp(g,unit,index,aura,buffs,player,now,expires)
        else addCamp(buffs,player,id,expires-now) end
      end
    end
  end
  if not hasCamp and next(reports) and g.UnitGUID then
    local guid=plain(g,g.UnitGUID(unit))
    if reports[guid] and reports[guid].matched then reports[guid]=nil end
  end
  return buffs
end

-- Spell permissions can change mid-match. Share them only within one scan.
-- false means a permitted lookup found nothing. nil means unknown.
local function bySpell(g, unit, id, permissions)
  local api,check=g.C_UnitAuras,g.C_Secrets and g.C_Secrets.ShouldSpellAuraBeSecret
  if not api or not check then return end
  if permissions[id]==nil then
    local ok,secret=pcall(check,id)
    permissions[id]=ok and plain(g,secret)==false
  end
  if not permissions[id] then return end
  local ok,aura
  if unit=="player" and api.GetPlayerAuraBySpellID then
    ok,aura=pcall(api.GetPlayerAuraBySpellID,id)
  elseif api.GetUnitAuraBySpellID then
    ok,aura=pcall(api.GetUnitAuraBySpellID,unit,id)
  end
  if not ok or (g.issecretvalue and g.issecretvalue(aura)) then return end
  if aura==nil then return false end
  if type(aura)=="table" then return aura end
end

-- Absence needs a readable result for every regular and Greater rank.
-- A positive match with no usable timer still prevents blind rebuffing.
local function readBG(g,unit,player,now,permissions,only)
  if not available(g,unit) then return end
  if g.UnitIsUnit and plain(g,g.UnitIsUnit(unit,"player"))==true then unit="player" end
  local buffs,states,complete={},{},true
  for _,family in ipairs(Rules.ACTIVE_FAMILIES) do
    if only==nil or family==only then
      local blessing=Flavor.Blessing(family)
      local known,present=true,false
      for _,ids in ipairs({blessing.normal_ids,blessing.greater_ids}) do
        for _,id in ipairs(ids) do
          local aura=bySpell(g,unit,id,permissions)
          if aura==nil then known=false
          elseif aura then
            present=true
            if not appendBuff(g,buffs,player,now,id,aura) then known=false end
          end
        end
      end
      states[family]=known and "live" or (present and "present" or "hidden")
      complete=complete and known
    end
  end
  return buffs,states,complete
end

local function canProbeBG(g)
  return (not g.InCombatLockdown or plain(g,g.InCombatLockdown())==false)
    and LiveAuras.restrictedBattleground(g)
end

local function nowOrCurrent(g, now)
  return now or (g.GetTime and plain(g, g.GetTime())) or 0
end

-- Nil means the client could not prove the unit's current blessings. An empty
-- list means the unit is readable and has no active supported blessing.
function LiveAuras.unitBuffs(unit, now, globals, family, scratch)
  local g = globals or _G
  local full=allowed(g)
  if not full and not canProbeBG(g) then return nil end
  local name = SpecDetect.unitName(g, unit)
  if not name then return nil end
  if not full then
    local ok,buffs,states,complete=pcall(readBG,g,unit,name,nowOrCurrent(g,now),{},family)
    if ok and states then return complete and buffs or nil,states[family] end
    return nil
  end
  local ok, buffs = pcall(readBuffs, g, unit, name, nowOrCurrent(g, now), scratch)
  if ok then return buffs end
end

function LiveAuras.scan(now, rows, globals)
  local g = globals or _G
  rows = rows or Roster.rows(Roster.defaultApi(g))
  now = nowOrCurrent(g, now)
  local out, readable = {}, {}
  local canRead = allowed(g)
  local bg=not canRead and canProbeBG(g) and {} or nil
  local permissions=bg and {} or nil
  for _, row in ipairs(rows) do
    readable[row.character_name] = false
    if (canRead or bg) and row.unit and row.visible ~= false and row.connected ~= false and not row.dead then
      local ok,buffs,states,complete=pcall(bg and readBG or readBuffs,g,row.unit,row.character_name,now,permissions)
      if ok and buffs then
        if bg then bg[row.character_name]=states end
        readable[row.character_name] = not bg or complete
        for _, buff in ipairs(buffs) do out[#out+1] = buff end
      end
    end
  end
  return out, readable, bg
end

-- The rotating sweep consumes one unit immediately. Reuse its three
-- normal blessing records. Events, snapshots and clicks own their data.
local sweep = {list={}, {}, {}, {}}

-- Compare only supported blessings. Raw client aura tables never enter the
-- cache. A changed caster, rank, expiration, or read permission invalidates it.
function LiveAuras.unchanged(row,snapshot,now,g,updates)
  local name=row.character_name
  local buffs=LiveAuras.unitBuffs(row.unit,now,g,nil,not updates and sweep or nil)
  if updates then updates[row]=buffs or false end
  if not buffs then return snapshot.readable[name]==false end
  if not snapshot.readable[name] then return false end
  local index=snapshot.firstBuff[name]
  if not index then return #buffs==0 end
  for _,buff in ipairs(buffs) do
    local prior=snapshot.live[index]
    if not prior or prior.player~=name or prior.spellId~=buff.spellId
      or prior.paladin~=buff.paladin or prior.fromPlayer~=buff.fromPlayer
      or math.abs((prior.remaining+snapshot.scannedAt)-(buff.remaining+now))>0.001 then return false end
    index=index+1
  end
  return not snapshot.live[index] or snapshot.live[index].player~=name
end

function LiveAuras.canScan(g) return allowed(g) end

-- Keep only player and countdown on each incremental record. Share the
-- immutable spell and caster fields, never an older snapshot or timer.
-- The lookup lasts one merge and holds at most one caster per rank.
local function advanceBuff(buff,remaining,bySpell)
  local meta=getmetatable(buff)
  if not meta then
    local id=buff.spellId
    meta=bySpell[id]
    local info=meta and meta.__index
    if not info or info.paladin~=buff.paladin or info.fromPlayer~=buff.fromPlayer
        or info.family~=buff.family or info.isGreater~=buff.isGreater or info.camp~=buff.camp then
      meta={__index={spellId=id, family=buff.family, isGreater=buff.isGreater,
        paladin=buff.paladin, fromPlayer=buff.fromPlayer, camp=buff.camp}}
      if id then bySpell[id]=meta end
    end
  end
  return setmetatable({player=buff.player,remaining=remaining},meta)
end

-- Merge a batch of changed unit tokens. Only used on an identical roster
-- before the next expiration/refresh threshold. Keep the prior scan intact.
function LiveAuras.updated(previous,updates,now)
  local out,readable,metadata={},{},{}
  local elapsed=now-previous.scannedAt
  for _,row in ipairs(previous.rows) do
    local name=row.character_name
    local fresh=updates[row]
    if fresh~=nil then
      readable[name]=fresh~=false
      if fresh then for _,b in ipairs(fresh) do out[#out+1]=b end end
    else
      readable[name]=previous.readable[name]
      local i=previous.firstBuff[name]
      while i and previous.live[i] and previous.live[i].player==name do
        local b=previous.live[i]
        out[#out+1]=advanceBuff(b,b.remaining-elapsed,metadata)
        i=i+1
      end
    end
  end
  return out,readable
end

-- Display only. Never give old observations to the scheduler or cast checks.
-- A readable scan (even an empty one) always replaces the previous display.
function LiveAuras.displayBuffs(live, readable, byName, previous, now, observed)
  if not previous or previous.bgReads then return live end
  local display=live
  for _,buff in ipairs(previous.displayLive or previous.live or {}) do
    local name=buff.player
    local row,prior=byName[name],previous.byName[name]
    if not buff.camp and readable[name]==false and row and not row.dead and row.connected~=false
        and row.guid and prior and row.guid==prior.guid and not prior.timersLost
        and not (observed and observed[name] and observed[name][buff.family]) then
      local remaining=buff.remaining-(now-previous.scannedAt)
      if remaining>0 then
        if display==live then
          display={}
          for i,item in ipairs(live) do display[i]=item end
        end
        display[#display+1]={player=name,family=buff.family,isGreater=buff.isGreater,remaining=remaining,camp=buff.camp}
      end
    end
  end
  return display
end

function LiveAuras.carryMissingHealthyBlessings(live, readable, byName, previous, now, excluded, viewer)
  local observed = {}
  for _, buff in ipairs(live) do
    local families = observed[buff.player] or {}
    if not buff.camp or not families[buff.family] then families[buff.family] = buff end
    observed[buff.player] = families
  end

  local elapsed = now - previous.scannedAt
  for _, buff in ipairs(previous.displayLive or previous.live) do
    local name = buff.player
    local row, prior = byName[name], previous.byName[name]
    local remaining = buff.remaining - elapsed
    local refreshAt = buff.isGreater and Flavor.GREATER_REFRESH or Flavor.NORMAL_REFRESH
    if not buff.camp and remaining > refreshAt and readable[name] and row and row.guid and prior and not prior.timersLost and not row.dead and row.guid == prior.guid then
      local current=observed[name] and observed[name][buff.family]
      if current then
        -- An unchanged blessing can briefly lose its caster on unlock.
        -- Wait for the settled scan before an anonymous flag authorizes
        -- replacing our own cast. A named caster or fresh timer wins now.
        if viewer and buff.paladin==viewer and not current.camp and not current.paladin
            and current.fromPlayer==false and current.spellId==buff.spellId
            and math.abs(current.remaining-remaining)<0.01 then
          current.fromPlayer=nil
        end
      elseif previous.readable[name]==false then
        -- A last-seen timer can flag a partial read, never establish coverage.
        readable[name],excluded[name]=false,true
      else
        -- Incremental records can inherit their spell and caster fields.
        live[#live+1] = {player=name,remaining=remaining,spellId=buff.spellId,family=buff.family,
          paladin=buff.paladin,fromPlayer=buff.fromPlayer,isGreater=buff.isGreater,camp=buff.camp}
      end
    end
  end
  return observed
end

local function isMine(g, aura)
  local source, fromPlayer = plain(g, aura.sourceUnit), plain(g, aura.isFromPlayerOrPlayerPet)
  if source == 'player' or fromPlayer == true then return true end
  if type(source) == 'string' then
    if g.UnitIsUnit then return plain(g, g.UnitIsUnit(source, 'player')) end
    return false
  end
  if fromPlayer == false then return false end
  return nil
end

local function filteredOwnAura(g)
  local ok, auras = pcall(getAuras, g, 'player', 'HELPFUL|PLAYER')
  if not ok or not auras then return end
  for _, aura in ipairs(auras) do
    aura = plain(g, aura)
    local id = aura and plain(g, aura.spellId)
    if type(id) == 'number' and auraBySpell[id] and isMine(g, aura) ~= false then
      return auraBySpell[id]
    end
  end
end

local function auraFormCount(g)
  if not (g.GetNumShapeshiftForms and g.GetShapeshiftFormInfo) then return 0 end
  local ok,count=pcall(g.GetNumShapeshiftForms)
  count=ok and plain(g,count)
  return type(count)=='number' and count or 0
end

local function auraForm(g,slot)
  local ok,_,active,_,spell=pcall(g.GetShapeshiftFormInfo,slot)
  if not ok then return end
  return plain(g,active),auraBySpell[plain(g,spell)]
end

-- The player's own aura bar carries no group-buff caster ambiguity.
function LiveAuras.playerAuraForm(g)
  local hasAura,unknown=false,false
  for slot=1,auraFormCount(g) do
    local active,id=auraForm(g,slot)
    if active==true then
      if id then return true,id end
      return
    end
    hasAura=hasAura or id~=nil
    unknown=unknown or active~=false
  end
  if hasAura and not unknown then return false end
end

function LiveAuras.playerAuraSlot(g,id)
  if not id then return end
  for slot=1,auraFormCount(g) do
    local _,form=auraForm(g,slot)
    if form==id then return slot end
  end
end

local function readPlayer(g, now, auraActive, auraId)
  local auras = getAuras(g, 'player')
  if not auras then return nil end
  local fromForm=auraActive~=nil
  local out = { readable=true, rfActive=false, rfRemaining=0, auraActive=auraActive or false,
    auraId=auraId, auraFromForm=fromForm }
  local partial = false
  for _, aura in ipairs(auras) do
    aura = plain(g, aura)
    local id = aura and plain(g, aura.spellId)
    if type(id) ~= 'number' then
      partial = true
    elseif not fromForm and auraBySpell[id] then
      local myAura = isMine(g, aura)
      if myAura == true then out.auraActive, out.auraId = true, auraBySpell[id]
      elseif myAura == nil and out.auraActive ~= true then out.auraActive = nil end
    elseif furyBySpell[id] then
      local mine = isMine(g, aura)
      local expires = plain(g, aura.expirationTime)
      if mine == true and type(expires) == 'number' and expires >= 0 then
        if expires == 0 then out.rfActive, out.rfRemaining = true, math.huge
        elseif expires > now then out.rfActive, out.rfRemaining = true, expires-now end
      elseif mine ~= false and out.rfActive ~= true then out.rfActive, out.rfRemaining = nil, nil end
    end
  end
  if not fromForm and out.auraActive ~= true then
    local ownId = filteredOwnAura(g)
    if ownId then out.auraActive, out.auraId = true, ownId
    elseif partial then out.auraActive = nil end
  end
  if partial and out.rfActive ~= true then out.rfActive, out.rfRemaining = nil, nil end
  return out
end

function LiveAuras.playerState(now, globals)
  local g = globals or _G
  local auraActive,auraId=LiveAuras.playerAuraForm(g)
  if allowed(g) then
    local ok, out = pcall(readPlayer, g, nowOrCurrent(g, now),auraActive,auraId)
    if ok and out then return out end
  elseif canProbeBG(g) and available(g,"player") then
    local permissions={}
    local out={readable=false,auraActive=auraActive,auraId=auraId,auraFromForm=auraActive~=nil}
    if auraActive==nil then
      local complete=true
      for spell,id in pairs(auraBySpell) do
        local aura=bySpell(g,"player",spell,permissions)
        if aura==nil then complete=false
        elseif aura then
          local mine=isMine(g,aura)
          if mine==true then out.auraActive,out.auraId=true,id; break end
          if mine==nil then complete=false end
        end
      end
      if complete and out.auraActive==nil then out.auraActive=false end
    end
    local fury=bySpell(g,"player",Flavor.RF.spell_ids[1],permissions)
    if fury==false then out.rfActive,out.rfRemaining=false,0
    elseif fury then
      local expires=plain(g,fury.expirationTime)
      if type(expires)=="number" and expires>=0 then
        out.rfRemaining=expires==0 and math.huge or math.max(0,expires-nowOrCurrent(g,now))
        out.rfActive=out.rfRemaining>0
      end
    end
    return out
  end
  return { readable=false, auraActive=auraActive, auraId=auraId, auraFromForm=auraActive~=nil }
end

-- Nil means unavailable. Zero means the client confirmed the aura is absent.
function LiveAuras.combatFuryExpiration(g)
  local api,secrets=g.C_UnitAuras,g.C_Secrets
  if not (api and api.GetPlayerAuraBySpellID and secrets and secrets.ShouldSpellAuraBeSecret) then return end
  local spell=Flavor.RF.spell_ids[1]
  local allowed, restricted=pcall(secrets.ShouldSpellAuraBeSecret,spell)
  if not allowed or plain(g,restricted)~=false then return end
  local ok,aura=pcall(api.GetPlayerAuraBySpellID,spell)
  if not ok or (g.issecretvalue and g.issecretvalue(aura)) then return end
  if aura==nil then return 0 end
  if type(aura)~='table' then return end
  local expires=plain(g,aura.expirationTime)
  if type(expires)~='number' or expires<0 then return end
  return expires==0 and math.huge or expires
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.LiveAuras = LiveAuras end
return LiveAuras
