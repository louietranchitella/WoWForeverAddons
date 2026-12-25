local _, ns = ...
local WidgetVM = {}

local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)
local Schedule = require and require("Blessings.Schedule") or ns.Blessings.Schedule
local CLASS_RANK = Flavor.CLASS_TO_WIRE
local EMPTY = {}

-- Both the class minimum and the flyout display the longest visible timer.
-- This index may include last-seen buffs. It never authorizes a cast.
function WidgetVM.displayIndex(buffs)
  local index = {}
  for _, buff in ipairs(buffs or EMPTY) do
    if buff.remaining and buff.remaining > 0 then
      local active = index[buff.player] or {}
      index[buff.player] = active
      local current = active[buff.family]
      if not current or current.remaining < buff.remaining then active[buff.family] = buff end
    end
  end
  return index
end

-- For coverage and optional upgrades prefer a live Greater, then duration.
local function bestBuff(buffs,family)
  local best
  for _,buff in ipairs(buffs or EMPTY) do
    if buff.family == family and (not best or buff.isGreater and not best.isGreater
        or buff.isGreater == best.isGreater and buff.remaining > best.remaining) then best = buff end
  end
  return best
end

-- A known missing blessing contributes zero. Ignore a member after a
-- confirmed death or departure without discarding other members' timers.
local function earliest(timers)
  local minimum
  for member,remaining in pairs(timers) do
    if not member.timersLost and (not minimum or remaining<minimum) then minimum=remaining end
  end
  return minimum
end

function WidgetVM.classTimers(cell)
  return earliest(cell.greaterTimers),earliest(cell.singleTimers)
end

function WidgetVM.build(target, plan, rows, viewer, flags, live, displayLive, classOf, observed)
  flags, rows = flags or EMPTY, rows or EMPTY
  if not classOf then
    classOf = {}
    for _, r in ipairs(rows) do classOf[r.character_name] = r.class end
  end
  observed = observed or Schedule.liveIndex(live)
  local display = WidgetVM.displayIndex(displayLive or live)
  local readable = flags.readable or EMPTY
  local function canRead(name,family)
    local states=flags.bgReads and flags.bgReads[name]
    return readable[name]~=false or (states and states[family]=="live")
  end

  -- A healthy single makes a Greater upgrade optional.
  local function isOptionalUpgrade(a)
    if not a.isGreater then return false end
    local lb = bestBuff(observed[a.target],a.family)
    return lb and not lb.isGreater and lb.remaining > Flavor.NORMAL_REFRESH
  end

  local classPrimary = {}  -- class -> primary family (Greater preferred)
  local classHasGreater = {}
  for cls, list in pairs(target.greaters or EMPTY) do
    for _, g in ipairs(list) do
      if g.paladin == viewer then
        classHasGreater[cls]=true
        if classPrimary[cls] == nil then classPrimary[cls] = g.family end
      end
    end
  end
  for _, row in ipairs(rows) do
    local cls, list = row.class, (target.singles or EMPTY)[row.character_name]
    if cls then
      for _, s in ipairs(list or EMPTY) do
        if s.paladin == viewer and classPrimary[cls] == nil then classPrimary[cls] = s.family end
      end
    end
  end

  local classCount, greaters, optGreaters, singles = {}, {}, {}, {}
  local seen, optSeen = {}, {}
  for _, a in ipairs(plan.actions or EMPTY) do
    if a.paladin == viewer then
      local cls, rem = classOf[a.target], a.remaining or 0
      if a.spare and cls and not classPrimary[cls] then classPrimary[cls]=a.family end
      local optional = isOptionalUpgrade(a)
      if cls and not optional then classCount[cls] = (classCount[cls] or 0) + 1 end
      if a.isGreater then
        local list, index = optional and optGreaters or greaters, optional and optSeen or seen
        local key = (cls or "?").."|"..a.family
        local entry = index[key]
        if entry then
          entry.remaining = math.min(entry.remaining,rem)
        else
          entry = { kind="greater", class=cls, family=a.family, remaining=rem, optional=optional or nil }
          list[#list+1], index[key] = entry, entry
        end
      else
        singles[#singles+1] = { kind="single", target=a.target, family=a.family, remaining=rem }
      end
    end
  end

  local cells,unknown = {},target.waiting or false
  -- Check each distinct planned blessing against the live scan, regardless
  -- of who supplied it. Timers kept for display cannot establish coverage.
  local missing, missingByClass = {}, {}
  local group=flags.groupTarget or target
  local function checkCoverage(name,family,owner)
    if not canRead(name,family) then unknown=true; return end
    local active=bestBuff(observed[name],family)
    if active and active.remaining>0 then return end
    local gap={name=name,family=family,owner=owner}
    missing[#missing+1]=gap
    local class=classOf[name]
    if class and not missingByClass[class] then missingByClass[class]=gap end
  end
  if not flags.bgRestricted and not target.waiting then
    for _,row in ipairs(rows) do
      local name=row.character_name
      for _,entry in ipairs((group.perPlayer or EMPTY)[name] or EMPTY) do
        local other=entry.paladin==viewer and plan.waitingFor and plan.waitingFor[name]
        if not entry.extra then checkCoverage(name,entry.family,other or entry.paladin) end
      end
    end
    for _,gap in ipairs(group.uncovered or EMPTY) do checkCoverage(gap.player,gap.family) end
  end
  -- Fill all class timers in a single roster pass. Keep the member as
  -- the key so a death can invalidate only that member during combat.
  for cls,fam in pairs(classPrimary) do
    local cell={class=cls, family=fam, count=classCount[cls] or 0,
      batch=plan.batch and plan.batch[cls] and plan.batch[cls][fam] or false,
      hasGreater=classHasGreater[cls] or false, greaterTimers={}, singleTimers={}, missing=missingByClass[cls]}
    cells[#cells+1],classPrimary[cls]=cell,cell
  end
  for _,row in ipairs(rows) do
    local name,cell=row.character_name,classPrimary[row.class]
    if cell then
      local effective=plan.effective and plan.effective[name]
      if effective and effective.spare then cell.singleTimers[row]=0 end
      for _,entry in ipairs((target.perPlayer or EMPTY)[name] or EMPTY) do
        if entry.paladin==viewer and not entry.extra then
          local family=effective and effective.family or entry.family
          local timer=display[name] and display[name][family]
          local known=canRead(name,family)
          if not known then
            unknown,cell.unverified=true,true
            if not timer then cell.unknown=true end
          end
          if known or timer then
            local via=effective and "single" or entry.via
            local timers=via=="greater" and cell.greaterTimers or via=="single" and cell.singleTimers
            if timers then timers[row]=math.min(timers[row] or math.huge,timer and timer.remaining or 0) end
          end
        end
      end
    end
  end
  for _,cell in ipairs(cells) do cell.greaterRemaining,cell.singleRemaining=WidgetVM.classTimers(cell) end
  -- Urgent classes first, then remaining Greater time and class order.
  table.sort(cells, function(a, b)
    local aAct, bAct = (a.count or 0) > 0, (b.count or 0) > 0
    if aAct ~= bAct then return aAct end
    local ar = a.greaterRemaining or math.huge
    local br = b.greaterRemaining or math.huge
    if ar ~= br then return ar < br end
    return (CLASS_RANK[a.class] or 99) < (CLASS_RANK[b.class] or 99)
  end)

  local function greaterOrder(a,b)
    if a.remaining ~= b.remaining then return a.remaining < b.remaining end
    if a.family ~= b.family then return a.family < b.family end
    return (CLASS_RANK[a.class] or 99) < (CLASS_RANK[b.class] or 99)
  end
  table.sort(greaters, greaterOrder)
  table.sort(optGreaters, greaterOrder)
  table.sort(singles, function(a, b)
    if a.remaining ~= b.remaining then return a.remaining < b.remaining end
    if a.target ~= b.target then return a.target < b.target end
    return a.family < b.family
  end)
  -- Keep aura changes behind required blessings, then offer optional upgrades.
  local showRF = flags.isTank and true or false
  local rfRem  = flags.rfRemaining or math.huge
  local auraOn = flags.recommendedAuraId ~= nil and flags.auraId == flags.recommendedAuraId
  local buffAll = {}
  if showRF and rfRem < 60 then buffAll[#buffAll+1] = { kind="rf" } end            -- urgent RF (tank threat)
  for _, e in ipairs(greaters) do buffAll[#buffAll+1] = e end
  if showRF and rfRem >= 60 and rfRem <= Flavor.RF_REFRESH then buffAll[#buffAll+1] = { kind="rf" } end
  for _, e in ipairs(singles) do buffAll[#buffAll+1] = e end
  if not auraOn and flags.recommendedAuraId and (flags.playerReadable ~= false or flags.bgRestricted) then
    buffAll[#buffAll+1] = { kind="aura", auraId=flags.recommendedAuraId }
  end
  for _, e in ipairs(optGreaters) do buffAll[#buffAll+1] = e end                -- OPTIONAL upgrades, dead last

  local hidden=plan.bgHidden or flags.manualAuraId~=nil or (showRF and flags.rfRemaining==nil)
  if flags.bgReads and not plan.bgAssigned then
    -- An empty manual plan alone does not imply hidden data.
    if not next(flags.bgReads) then hidden=true end
    for name in pairs(flags.bgReads) do
      if not readable[name] then hidden=true; break end
    end
  end
  return {
    display=display,
    showRF = showRF,
    playerReadable = flags.playerReadable,
    bgRestricted = flags.bgRestricted,
    bgHidden = flags.bgRestricted and hidden,
    unknown = not flags.bgRestricted and unknown,
    waiting = target.waiting,
    missing = #missing>0 and missing or nil,
    manualAuraId = flags.manualAuraId,
    rf = { active = flags.rfActive and true or false, remaining = flags.rfRemaining },
    aura = { id = flags.auraId, active = flags.auraActive and true or false },
    recommendedAura = flags.recommendedAuraId and { id = flags.recommendedAuraId } or nil,
    cells = cells,
    buffAll = buffAll,
  }
end

-- PBF owns these labels. Avoid updating a font string when its text,
-- including any timer color or unknown marker, would be identical.
function WidgetVM.setText(font, value)
  if font.pbfText == value then return false end
  font:SetText(value)
  font.pbfText = value
  return true
end

-- Minute labels change less often than the half-second countdown.
-- Check color separately because a reminder can change within a minute.
function WidgetVM.paintTimer(font,remaining,color,empty)
  color=color or false
  local label=empty or ""
  if color then
    label=remaining>=60 and math.floor(remaining/60)*60 or math.floor(remaining)
  end
  if font.pbfTime==label and font.pbfColor==color then return false end
  font:SetText(color and "|cff"..color..WidgetVM.formatTimer(remaining).."|r" or label)
  font.pbfTime,font.pbfColor=label,color
  return true
end

function WidgetVM.formatTimer(remaining)
  remaining = math.max(0, math.floor(tonumber(remaining) or 0))
  if remaining >= 3600 then
    local hours = math.floor(remaining / 3600)
    local minutes = math.floor((remaining % 3600) / 60)
    return minutes == 0 and ("%dh"):format(hours) or ("%dh%02d"):format(hours, minutes)
  end
  if remaining >= 60 then return tostring(math.floor(remaining / 60)) .. "m" end
  return tostring(remaining) .. "s"
end

-- Only blessing casts participate in the recency debounce.
function WidgetVM.castKey(entry, tgt)
  if not entry then return nil end
  if entry.kind == "greater" then return "G:" .. tostring(entry.target or entry.class) .. "|" .. tostring(entry.family) end
  if entry.kind == "single"  then return "S:" .. tostring(entry.target or tgt) .. "|" .. tostring(entry.family) end
  return nil
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.WidgetVM = WidgetVM end
return WidgetVM
