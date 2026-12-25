local _, ns = ...
local Flavor = require and require("Flavor") or ns.Blessings.Flavor
local LiveAuras = require and require("Blessings.LiveAuras") or ns.Blessings.LiveAuras
local Schedule = require and require("Blessings.Schedule") or ns.Blessings.Schedule
local SpecDetect = require and require("SpecDetect") or ns.Blessings.SpecDetect
local Casting = {}

local plain = SpecDetect.plain

function Casting.IsMacroValue(value)
  return type(value)=="string" and value:match("%S")~=nil and not value:find("[%c%[%]@,;|\\]")
end

function Casting.NamedMacro(g, target, spell, combatOnly, inactiveAuraSlot)
  if not Casting.IsMacroValue(target) or not Casting.IsMacroValue(spell) then return end
  local conditions=""
  if target~="player" then
    if g.IsInRaid and g.IsInRaid() then conditions=",raid"
    elseif g.IsInGroup and g.IsInGroup() then conditions=",party"
    else return end
  end
  if combatOnly then conditions=conditions..",combat" end
  if inactiveAuraSlot then conditions=conditions..",noform:"..inactiveAuraSlot end
  return ("/cast [@%s,help,nodead%s] %s"):format(target,conditions,spell)
end

function Casting.CombatMacro(g, action)
  if not action then return end
  local api=g.C_Spell
  local spell=api and api.GetSpellName and plain(g,api.GetSpellName(action.spell))
  if not Casting.IsMacroValue(spell) then return end
  local rank=api.GetSpellSubtext and plain(g,api.GetSpellSubtext(action.spell))
  if Casting.IsMacroValue(rank) then spell=spell.."("..rank..")" end
  -- Freeze the recipient's name, since the raid or party slot may be reused in combat.
  local target=action.unit=="player" and "player" or plain(g,action.label)
  local auraSlot=action.selfKind=="aura" and LiveAuras.playerAuraSlot(g,action.auraId)
  return Casting.NamedMacro(g,target,spell,true,auraSlot)
end

function Casting.CombatRosterName(g, action)
  if not action or action.unit=="player" then return end
  if SpecDetect.unitName(g,action.unit)~=action.label then return end
  local raidIndex=action.unit:match("^raid(%d+)$")
  local name
  if raidIndex and g.GetRaidRosterInfo then
    name=plain(g,g.GetRaidRosterInfo(tonumber(raidIndex)))
  elseif g.UnitName then
    -- SecureGroupHeaderTemplate uses the native roster key, which can differ from the displayed name.
    local first, suffix=g.UnitName(action.unit)
    first,suffix=plain(g,first),plain(g,suffix)
    name=first and suffix and suffix~="" and (first.."-"..suffix) or first
  end
  if not Casting.IsMacroValue(name) or name==g.UNKNOWNOBJECT then return end
  if action.label:find("%s") and name:gsub("%s+","-")~=action.label:gsub("%s+","-") then return end
  return name
end

local function matchesPreparedTarget(g,action,unit)
  local guid=g.UnitGUID and plain(g,g.UnitGUID(unit))
  if action.guid and guid then return guid==action.guid end
  return SpecDetect.unitName(g,unit)==action.label
end

function Casting.PreparedRange(g, action)
  if action.unit=="player" then return true end
  local check=g.C_Spell and g.C_Spell.IsSpellInRange
  if not check then return end
  local unit=action.unit
  if not matchesPreparedTarget(g,action,unit) then
    -- The macro is bound to the player by name, while range checks take a unit token.
    if not (action.guid and g.UnitTokenFromGUID) then return end
    local ok, current=pcall(g.UnitTokenFromGUID,action.guid)
    unit=ok and plain(g,current)
    if type(unit)~="string" or not matchesPreparedTarget(g,action,unit) then return end
  end
  local ok,inRange=pcall(check,action.spell,unit)
  if ok then return plain(g,inRange) end
end

function Casting.HighestKnown(g, ranks)
  local spellbook = g.C_SpellBook
  local bank = g.Enum and g.Enum.SpellBookSpellBank
  for _, spell in ipairs(ranks or {}) do
    local known = spellbook and spellbook.IsSpellKnown and bank and spellbook.IsSpellKnown(spell, bank.Player)
    if plain(g, known) == true then return spell end
  end
end

function Casting.Symbols(g)
  return g.C_Item and g.C_Item.GetItemCount and plain(g, g.C_Item.GetItemCount(Flavor.SYMBOL_OF_KINGS, false, false)) or 0
end

local function canUseGreater(g, spell, symbols)
  if symbols > 0 then return true end
  local usable = g.C_Spell and g.C_Spell.IsSpellUsable
  if not usable then return false end
  -- The client can waive the reagent cost through Reagent Economy.
  local ok, result = pcall(usable, spell)
  return ok and plain(g, result) == true
end

function Casting.HasUsableGreaterWithoutSymbols(g)
  if not (g.C_Spell and g.C_Spell.IsSpellUsable) then return false end
  for _, family in ipairs(Flavor.FAMILY_ORDER) do
    local spell = Casting.HighestKnown(g, Flavor.BLESSINGS[family].greater_ids)
    if spell and canUseGreater(g, spell, 0) then return true end
  end
  return false
end

local function eligible(g, row, spell, prepare)
  if not row or row.dead or row.connected == false or row.visible == false then return false end
  if not row.unit then return false end
  if row.unit == "player" or (g.UnitIsUnit and plain(g, g.UnitIsUnit(row.unit, "player")) == true) then return true end
  if prepare then
    return not g.UnitCanAssist or plain(g, g.UnitCanAssist("player", row.unit)) == true
  end
  return g.C_Spell and g.C_Spell.IsSpellInRange and plain(g, g.C_Spell.IsSpellInRange(spell, row.unit)) == true
end

local function action(g, row, ranks, family, greater, remaining, prepare)
  local spell = Casting.HighestKnown(g, ranks)
  if not spell or not eligible(g, row, spell, prepare) then return end
  local unit=row.unit
  if g.UnitIsUnit and plain(g,g.UnitIsUnit(unit,"player"))==true then unit="player" end
  local guid = g.UnitGUID and plain(g, g.UnitGUID(unit))
  return { spell=spell, unit=unit, label=row.character_name, guid=guid, family=family, greater=greater, remaining=remaining }
end

-- Range changes without an aura or roster event. Store two booleans per
-- queued recipient so the secure buttons only need rebuilding on a change.
function Casting.rangeChanged(core,snapshot,initialize)
  local g=core.globals
  for _,pending in ipairs(snapshot.schedule.actions) do
    if pending.paladin==core.viewer then
      local row=snapshot.byName[pending.target]
      local blessing=Flavor.Blessing(pending.family)
      if initialize then
        pending.normalSpell=Casting.HighestKnown(g,blessing.normal_ids)
        pending.greaterSpell=Casting.HighestKnown(g,blessing.greater_ids)
      end
      local normal=pending.normalSpell and eligible(g,row,pending.normalSpell)
      local greater=pending.greaterSpell and eligible(g,row,pending.greaterSpell)
      if greater and snapshot.symbols==0 then greater=canUseGreater(g,pending.greaterSpell,0) end
      if initialize then pending.normalRange,pending.greaterRange=normal,greater
      elseif normal~=pending.normalRange or greater~=pending.greaterRange then return true end
    end
  end
  return false
end

function Casting.Self(core, kind, auraId)
  local g, snapshot = core.globals, core.snapshot
  local vm = snapshot.widget
  local manualAura=vm and kind=="aura" and auraId and vm.manualAuraId==auraId
  if vm and vm.playerReadable == false and not vm.bgRestricted then return end
  local row = snapshot.byName[core.viewer]
  if not row then return end
  local result
  if kind == "rf" then
    if not vm or not vm.showRF or snapshot.flags.rfRemaining==nil or snapshot.flags.rfRemaining>Flavor.RF_REFRESH then return end
    result = action(g, row, Flavor.RF.spell_ids)
  else
    local aura = Flavor.AURAS[auraId]
    if not aura or (vm and vm.aura.active and vm.aura.id == auraId) then return end
    result = action(g, row, aura.spell_ids)
    if result then result.manualAura=manualAura end
  end
  if result then result.selfKind, result.auraId = kind, auraId; result.unit = "player" end
  return result
end

local function canBuffClass(snapshot, class, family, viewer)
  local assigned = snapshot.castTarget and snapshot.castTarget.perPlayer
  if not assigned then return false end
  for name, member in pairs(snapshot.byName) do
    if member.class == class and member.connected ~= false and not member.bench then
      local matches = false
      for _, entry in ipairs(assigned[name] or {}) do
        if entry.paladin == viewer and entry.family == family and not entry.pinned then
          matches = true
          break
        end
      end
      if not matches then return false end
    end
  end
  return true
end

function Casting.Select(core, selector, normalOnly, canSelect, prepare)
  local g, snapshot = core.globals, core.snapshot
  if not snapshot then return end
  if selector.kind == "aura" or selector.kind == "rf" then
    local candidate=Casting.Self(core,selector.kind,selector.auraId)
    if candidate and (not canSelect or canSelect(candidate)) then return candidate end
    return
  end
  local preferred, fallback, greaterTargets = nil, nil, 0
  local preferSingle = not (core.db and core.db.widget and core.db.widget.preferSingleBlessings == false)
  local symbols = snapshot.symbols or 0
  local protectedGreater=snapshot.schedule.protectedGreater or {}
  for _, pending in ipairs(snapshot.schedule.actions or {}) do
    local row = snapshot.byName[pending.target]
    if row and pending.paladin == core.viewer and not (prepare and (pending.coverageBy or pending.campSwap))
      and (not selector.target or pending.target == selector.target)
      and (not selector.class or row.class == selector.class) and (selector.family == nil or pending.family == selector.family)
      and (selector.kind ~= "greater" or pending.isGreater) and (selector.kind ~= "single" or not pending.isGreater) then
      local blessing = Flavor.Blessing(pending.family)
      if blessing then
        if not fallback then
          local candidate=action(g,row,blessing.normal_ids,pending.family,false,pending.remaining,prepare)
          if candidate then
            candidate.temporaryFor,candidate.coverageBy=pending.temporaryFor,pending.coverageBy
            candidate.campSwap=pending.campSwap
            candidate.evidence,candidate.anonymous,candidate.spare=pending.evidence,pending.anonymous,pending.spare
            candidate.bgClass=pending.bgClass
          end
          if candidate and (not canSelect or canSelect(candidate)) then fallback=candidate end
        end
        local classSafe = pending.isGreater
        if not normalOnly and not preferSingle and not classSafe then
          classSafe = not pending.pinned and canBuffClass(snapshot, row.class, pending.family, core.viewer)
        end
        local protected=protectedGreater[row.class]
        if not normalOnly and classSafe and not (prepare and pending.split) and not pending.temporaryFor and not (protected and protected[pending.family]) then
          local candidate=action(g,row,blessing.greater_ids,pending.family,true,pending.remaining,prepare)
          if candidate then candidate.bgClass,candidate.split=pending.bgClass,pending.split end
          if candidate and (not preferred or preferred.family==candidate.family)
            and canUseGreater(g,candidate.spell,symbols) and (not canSelect or canSelect(candidate)) then
            preferred=preferred or candidate
            greaterTargets=greaterTargets+1
          end
        end
      end
    end
  end
  if preferred and (not preferSingle or greaterTargets>1 or not fallback) then return preferred end
  return fallback
end

function Casting.CampCovered(g,unit,family,now)
  if not LiveAuras.campsEnabled(g) or not LiveAuras.canScan(g) then return false end
  return Schedule.campCovered(LiveAuras.unitBuffs(unit,now,g),family)
end

function Casting.Validate(core, choice)
  local g = core.globals
  if not choice or (g.InCombatLockdown and g.InCombatLockdown()) then return false end
  if choice.greater and not canUseGreater(g,choice.spell,Casting.Symbols(g)) then return false end
  if choice.unit ~= "player" then
    local guid = g.UnitGUID and plain(g, g.UnitGUID(choice.unit))
    if choice.guid then
      if guid ~= choice.guid then return false end
    elseif not g.GetUnitName or plain(g, g.GetUnitName(choice.unit, true)) ~= choice.label then return false end
    if g.UnitIsVisible and plain(g, g.UnitIsVisible(choice.unit)) ~= true then return false end
    if g.UnitIsDeadOrGhost and plain(g, g.UnitIsDeadOrGhost(choice.unit)) ~= false then return false end
    if g.UnitIsConnected and plain(g,g.UnitIsConnected(choice.unit))~=true then return false end
    if g.UnitCanAssist and plain(g, g.UnitCanAssist("player", choice.unit)) ~= true then return false end
    if not (g.C_Spell and g.C_Spell.IsSpellInRange and plain(g, g.C_Spell.IsSpellInRange(choice.spell, choice.unit)) == true) then return false end
  end
  if choice.selfKind then
    local state = LiveAuras.playerState(nil,g)
    if choice.manualAura and state.auraActive==nil then return LiveAuras.restrictedBattleground(g) end
    if state.readable == false and not LiveAuras.restrictedBattleground(g) then return false end
    if choice.selfKind == "aura" then return state.auraActive~=nil and state.auraId ~= choice.auraId end
    return state.rfRemaining~=nil and state.rfRemaining<=Flavor.RF_REFRESH
  end
  if choice.bgClass then
    if not LiveAuras.restrictedBattleground(g) or not core.snapshot.bgCasts or choice.temporaryFor then return false end
    if g.UnitIsDeadOrGhost and plain(g,g.UnitIsDeadOrGhost("player"))~=false then return false end
    local _,state=LiveAuras.unitBuffs(choice.unit,g.GetTime(),g,choice.family)
    return state=="hidden" and Schedule.bgPending(core.snapshot.bgCasts,choice.guid or choice.label,choice.family)
  end
  if LiveAuras.unitBuffs then
    local now = g.GetTime and g.GetTime() or 0
    local family
    if not choice.temporaryFor then family=choice.family end
    local buffs = LiveAuras.unitBuffs(choice.unit, now,g,family)
    if not buffs then return false end
    if Schedule.campCovered(buffs,choice.family) then return false end
    -- A teammate may have finished resting after this Greater was queued.
    if choice.greater and (choice.split or LiveAuras.campsEnabled(g)) and not core.snapshot.bgReads then
      local recipient=core.snapshot.byName[choice.label]
      if choice.split and not Schedule.splitSafe(buffs,core.viewer,choice.family) then return false end
      for _,row in ipairs(core.snapshot.rows) do
        if row~=recipient and row.class==recipient.class and row.unit and not row.dead
            and row.connected~=false and row.visible~=false then
          local other=LiveAuras.unitBuffs(row.unit,now,g)
          if choice.split and (not other or not Schedule.splitSafe(other,core.viewer,choice.family)) then return false end
          if Schedule.campCovered(other,choice.family) then return false end
        end
      end
    end
    if choice.temporaryFor then
      local caster = choice.coverageBy
      local snapshot = core.snapshot
      if not snapshot.fallbackOrder then return false end
      if choice.spare then
        if not snapshot.allowSpare then return false end
        local family,owner,evidence=Schedule.spare(buffs,core.viewer,snapshot.castTarget.perPlayer[choice.label],
          snapshot.fallbackKnown,snapshot.adaptive)
        return family==choice.family and owner==caster and evidence==choice.evidence
      end
      if caster then
        local candidate,owner,evidence,anonymous,held=Schedule.swap(buffs,core.viewer,choice.temporaryFor,
          snapshot.castTarget.perPlayer[choice.label],snapshot.fallbackOrder(choice.label),snapshot.fallbackKnown,
          snapshot.adaptive or snapshot.unconfirmedPaladins,snapshot.onlyOther)
        return (not held or choice.manualRow) and candidate==choice.family and caster==owner
          and choice.evidence==evidence and choice.anonymous==anonymous
      end
      return Schedule.canSubstitute(buffs,core.viewer,choice.temporaryFor,choice.family,caster,
        snapshot.castTarget.perPlayer[choice.label])
    end
    local snapshot=core.snapshot
    if snapshot.fallbackOrder and not snapshot.bgReads then
      local entries=snapshot.castTarget.perPlayer[choice.label]
      local order=snapshot.fallbackOrder(choice.label)
      if Schedule.keepHigher(buffs,core.viewer,entries,order,choice.family)
          or Schedule.swap(buffs,core.viewer,choice.family,entries,order,snapshot.fallbackKnown,
            snapshot.adaptive or {},snapshot.onlyOther) then return false end
    end
    for _, buff in ipairs(buffs) do
      local refreshAt=buff.isGreater and Flavor.GREATER_REFRESH or Flavor.NORMAL_REFRESH
      if buff.family == choice.family and buff.remaining>refreshAt then return false end
    end
  end
  return true
end

if ns then ns.Blessings.Casting = Casting end
return Casting
