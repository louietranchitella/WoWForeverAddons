local _, ns = ...
local Rules = require and require("Blessings.Rules") or (ns and ns.Blessings.Rules)

local Solver = {}
local B = Rules.BLESSING
local families = Rules.ACTIVE_FAMILIES
local bit = { [B.WISDOM]=1, [B.MIGHT]=2, [B.KINGS]=4 }
local normalLevel = { [B.WISDOM]=14, [B.MIGHT]=4, [B.KINGS]=20 }
local greaterLevel = { [B.WISDOM]=54, [B.MIGHT]=52, [B.KINGS]=60 }

local function includes(mask, family)
  return math.floor(mask / bit[family]) % 2 == 1
end

local function capability(row, family, observed, inferred, minimum)
  if observed and observed[family] ~= nil then return observed[family] and 2 or nil end
  if inferred and inferred[family] ~= nil then return inferred[family] and 1 or nil end
  if not row.level or row.level >= minimum[family] then return 1 end
end

local function improvedRank(value, rank)
  if type(rank) == "number" and rank > 0 then return rank end
  if type(value) == "number" then return math.max(0, value) end
  return value == true and 1 or 0
end

function Solver.paladinCaps(row)
  local caps = { normal={}, greater={}, improved={} }
  caps.improved[B.MIGHT] = improvedRank(row.impMight, row.mightRank)
  caps.improved[B.WISDOM] = improvedRank(row.impWisdom, row.wisdomRank)
  caps.improved[B.KINGS] = 0
  for _, family in ipairs(families) do
    if family ~= B.KINGS or row.canKings ~= false then
      caps.normal[family] = capability(row, family, row.normalKnown, row.normalPossible, normalLevel)
      caps.greater[family] = capability(row, family, row.greaterKnown, row.greaterPossible, greaterLevel)
    end
  end
  if row.canKings == true and (not row.normalKnown or row.normalKnown[B.KINGS] == nil) then
    caps.normal[B.KINGS] = row.capsKnown and 2 or 1
  end
  caps.canKings = caps.normal[B.KINGS] ~= nil or caps.greater[B.KINGS] ~= nil
  caps.impWisdom = caps.improved[B.WISDOM] > 0
  caps.impMight = caps.improved[B.MIGHT] > 0
  caps.hasSanctuary = false
  return caps
end

local function targetState()
  return { perPlayer={}, greaters={}, singles={}, uncovered={}, rejectedPins={}, autoPins={},
    managedClasses={}, managedTargets={} }
end

local function population(rows)
  local byClass, pals = {}, {}
  for _, row in ipairs(rows or {}) do
    if not row.bench and row.character_name and Rules.canReceive(B.KINGS, row) then
      local class = row.class
      if not byClass[class] then byClass[class] = {} end
      byClass[class][#byClass[class]+1] = row
      if class == "PALADIN" and row.connected ~= false then
        pals[#pals+1] = { name=row.character_name, level=row.level or 60, caps=Solver.paladinCaps(row) }
      end
    end
  end
  local function rosterOrder(a, b) return a.character_name < b.character_name end
  for _, members in pairs(byClass) do table.sort(members, rosterOrder) end
  table.sort(pals, function(a, b) return a.name < b.name end)
  return byClass, pals
end

-- Score in whole hundredths so equivalent plans tie regardless of addition order.
local function ownerQuality(pal, family, kind)
  return pal.caps.improved[family] * 10000 + pal.caps[kind][family] * 1000 + pal.level
end

local function addUncovered(target, member, family, reason)
  target.uncovered[#target.uncovered+1] = { player=member.character_name, family=family, reason=reason }
end

local function addEntry(target, member, family, pal, via, pinned, extra)
  local name = member.character_name
  local entry = { family=family, paladin=pal.name, via=via, improved=pal.caps.improved[family] > 0,
    pinned=pinned and true or nil, extra=extra or nil }
  target.perPlayer[name] = target.perPlayer[name] or {}
  target.perPlayer[name][#target.perPlayer[name]+1] = entry
  if via == "single" then
    target.singles[name] = target.singles[name] or {}
    target.singles[name][#target.singles[name]+1] = entry
  end
end

local function recordLane(target, class, family, pal)
  target.greaters[class] = target.greaters[class] or {}
  target.greaters[class][#target.greaters[class]+1] = { family=family, paladin=pal.name,
    improved=pal.caps.improved[family] > 0 }
end

local function validPin(target, member, pin, pals)
  if type(pin) ~= "table" or pin.family == nil then return end
  local reason
  if not Rules.canReceive(pin.family, member) then
    reason = "This blessing is unavailable in Forever."
  else
    for _, pal in ipairs(pals) do
      if (not pin.paladin or pin.paladin == pal.name) and pal.caps.normal[pin.family] then return pin end
    end
    reason = pin.paladin and "The pinned Paladin cannot currently cast this blessing."
      or "No available Paladin can cast this single-target blessing."
  end
  target.rejectedPins[#target.rejectedPins+1] = { player=member.character_name, family=pin.family,
    reason=reason, paladin=pin.paladin }
end

-- Members with the same spec and role use the same priorities for this
-- solve. Rebuild the cache on the next solve so edits apply immediately.
local function wishList(member, opts, pin, priorities)
  local key = Rules.archetypeOf(member) or member.class
  local template = priorities[key]
  if not template then
    local order, weights = Rules.filteredWishlist(member, opts), {}
    for index, family in ipairs(order) do weights[family] = 2 ^ (#order - index) end
    template = { order=order, weights=weights }
    priorities[key] = template
  end
  return { member=member, order=template.order, weights=template.weights, pin=pin }
end

-- A mask represents one of eight possible sets of blessings. For a given
-- set, preference is fixed, so only caster quality can improve. Consider
-- parents in ascending mask order to keep the original tie break.
local parents = {}
for mask = 0, 7 do
  local list = {}
  for i = #families, 1, -1 do
    local family = families[i]
    if includes(mask, family) then list[#list+1] = family end
  end
  parents[mask] = list
end

local function allocate(subject, pals, lanes, occupied, states, scores)
  local pin, weights = subject.pin, subject.weights
  local forced, preference, quality = 0, 0, 0
  for _, family in ipairs(families) do
    local pal = lanes[family]
    if pal then
      if not weights[family] or pin and (pin.family == family or pin.paladin == pal.name) then return end
      forced = forced + bit[family]
      preference = preference + weights[family]
      quality = quality + ownerQuality(pal, family, "greater") * weights[family]
    end
  end

  for mask = 0, 7 do states[mask].quality = nil end
  local start = states[forced]
  start.quality, start.preference = quality, preference
  for _, family in ipairs(families) do start[family] = lanes[family] end

  -- Visit larger masks first. Each parent still describes the previous
  -- Paladin, so one caster cannot take two slots on the same player.
  for _, pal in ipairs(pals) do
    if not occupied[pal.name] then
      for _, family in ipairs(families) do
        local pinned = pin and pin.family == family
        local permitted = not pinned or not pin.paladin or pin.paladin == pal.name
        scores[family] = (weights[family] or pinned) and permitted and pal.caps.normal[family]
          and ownerQuality(pal, family, "normal") * (weights[family] or 1)
      end
      for mask = 7, forced + 1, -1 do
        local dest = states[mask]
        local options = parents[mask]
        for i = 1, #options do
          local family = options[i]
          local base = states[mask - bit[family]]
          if base.quality and scores[family] then
            local score = base.quality + scores[family]
            if not dest.quality or score > dest.quality then
              dest.quality = score
              dest.preference = base.preference + (weights[family] or 0)
              dest[B.WISDOM], dest[B.MIGHT], dest[B.KINGS] = base[B.WISDOM], base[B.MIGHT], base[B.KINGS]
              dest[family] = pal
            end
          end
        end
      end
    end
  end

  local best
  for mask = forced, 7 do
    local state = states[mask]
    if state.quality and (not pin or state[pin.family]) and
        (not best or state.preference > best.preference or
         state.preference == best.preference and state.quality > best.quality) then best = state end
  end
  return best
end

-- At most three equivalent casters can occupy the three Greater lanes.
-- A pinned caster always keeps a distinct identity.
local function casterKey(pal, constrained)
  if constrained[pal.name] then return pal.name end
  if not pal.signature then
    local signature = { pal.level }
    for _,slot in ipairs(families) do
      signature[#signature+1] = pal.caps.normal[slot] or 0
      signature[#signature+1] = pal.caps.greater[slot] or 0
      signature[#signature+1] = pal.caps.improved[slot]
    end
    pal.signature = table.concat(signature, ":")
  end
  return pal.signature
end

local function classCandidates(subjects, pals)
  local options, constrained = {}, {}
  for _, subject in ipairs(subjects) do
    if subject.pin and subject.pin.paladin then constrained[subject.pin.paladin] = true end
  end
  for _, family in ipairs(families) do
    local allowed = #subjects > 1
    if allowed then
      for _, subject in ipairs(subjects) do
        if not subject.weights[family] or subject.pin and subject.pin.family == family then allowed = false; break end
      end
    end
    local candidates = {}
    if allowed then
      local counts = #pals>3 and {}
      for _, pal in ipairs(pals) do
        if pal.caps.greater[family] then
          local key = counts and casterKey(pal, constrained)
          if not key or (counts[key] or 0)<3 then
            candidates[#candidates+1] = pal
            if key then counts[key] = (counts[key] or 0)+1 end
          end
        end
      end
    end
    options[family] = candidates
  end
  return options
end

local function sameWishes(subject)
  local pin = subject.pin
  local signature = table.concat(subject.order, ",")
  if pin then signature = signature .. ":" .. pin.family .. ":" .. tostring(pin.paladin) end
  return signature
end

local function classPlan(subjects, pals)
  local lanes, occupied, best = {}, {}, nil
  local candidates = classCandidates(subjects, pals)
  local groups, groupByKey = {}, {}
  for _, subject in ipairs(subjects) do
    local key = sameWishes(subject)
    if not groupByKey[key] then
      groupByKey[key] = { representative=subject, count=0 }
      groups[#groups+1] = groupByKey[key]
    end
    subject.group = groupByKey[key]
    subject.group.count = subject.group.count + 1
  end
  -- Scratch storage belongs to this solve. Copy just the winning owners.
  local states, scores = {}, {}
  for mask = 0, 7 do states[mask] = { count=#parents[mask] } end
  local function consider(laneCount)
    local quality, preference, casts = 0, 0, laneCount
    for _, group in ipairs(groups) do
      local plan = allocate(group.representative, pals, lanes, occupied, states, scores)
      -- A Greater must never cost a player any of the blessings they could have had with singles.
      if not plan or group.baseline and plan.preference < group.baseline then return end
      if not group.baseline then group.baseline = plan.preference end
      quality = quality + plan.quality * group.count
      preference = preference + plan.preference * group.count
      casts = casts + (plan.count - laneCount) * group.count
      group.wisdom, group.might, group.kings = plan[B.WISDOM], plan[B.MIGHT], plan[B.KINGS]
    end
    if not best or preference > best.preference or preference == best.preference and
        (quality > best.quality or quality == best.quality and
        (casts < best.casts or casts == best.casts and laneCount < best.laneCount)) then
      local selected, allocations = {}, {}
      for _, group in ipairs(groups) do
        allocations[group] = { [B.WISDOM]=group.wisdom, [B.MIGHT]=group.might, [B.KINGS]=group.kings }
      end
      for family, pal in pairs(lanes) do selected[family] = pal end
      best = { lanes=selected, allocations=allocations, preference=preference,
        quality=quality, casts=casts, laneCount=laneCount }
    end
  end
  local function walk(index, laneCount)
    local family = families[index]
    if not family then consider(laneCount); return end
    walk(index + 1, laneCount)
    for _, pal in ipairs(candidates[family]) do
      if not occupied[pal.name] then
        lanes[family], occupied[pal.name] = pal, true
        walk(index + 1, laneCount + 1)
        lanes[family], occupied[pal.name] = nil, nil
      end
    end
  end
  walk(1, 0)
  return best
end

-- Give class-wide jobs to Paladins outside Auto. Keep the general
-- solver for pins, unusual spellbooks and incompatible priorities.
local jobs = {B.KINGS, B.MIGHT, B.WISDOM}
-- An uninspected Paladin wants Wisdom and Kings. If a custom Ret
-- order excludes Kings from the top two, keep Wisdom after inspection
-- when both Wisdom and Might become possible.
local paladinPair = {B.KINGS, B.WISDOM, B.MIGHT}
local function groupCasters(pals, opts)
  if not opts or not opts.viewer or #pals<2 then return end
  if opts.profile~="Raid" and opts.profile~="Dungeon" and opts.profile~="World" then return end
  local sorted = {}
  for _,pal in ipairs(pals) do
    local trained=true
    for _,f in ipairs(jobs) do
      if pal.caps.improved[f]>0 then return end
      if not pal.caps.greater[f] or not pal.caps.normal[f] then trained=false end
    end
    if trained then
      pal.auto = pal.name==opts.viewer or opts.partners and opts.partners[pal.name]~=nil or false
      sorted[#sorted+1]=pal
    end
  end
  -- A fourth, partially trained Paladin need not disrupt three full jobs.
  if #sorted<math.min(3,#pals) then return end
  table.sort(sorted,function(a,b)
    if a.auto~=b.auto then return b.auto end
    return a.name<b.name
  end)
  if opts.profile~="Raid" and sorted[1].auto then return end
  return sorted
end

local function groupClass(subjects, pals, index, allowExtras)
  for _,s in ipairs(subjects) do
    if s.pin then return end
    if #s.order<2 then
      if #pals==2 then return end
      -- A deliberately shortened priority list must not receive extras.
      allowExtras=false
    end
  end
  local lanes, allocations = {}, {}
  if #pals==2 then
    -- One shared top-two choice keeps every individual exception on Auto.
    local common
    local choices=subjects[1].member.class=="PALADIN" and paladinPair or jobs
    for _,f in ipairs(choices) do
      common=f
      for _,s in ipairs(subjects) do
        if s.order[1]~=f and s.order[2]~=f then common=nil; break end
      end
      if common then break end
    end
    if not common then return end
    local other
    for _,s in ipairs(subjects) do
      local f = s.order[1]==common and s.order[2] or s.order[1]
      if other==nil then other=f elseif other~=f then other=false end
      s.group=s
      allocations[s]={[common]=pals[1],[f]=pals[2]}
    end
    if #subjects>1 or not pals[1].auto then lanes[common]=pals[1] end
    if other and #subjects>1 then lanes[other]=pals[2] end
  else
    -- Keep one owner per family. Only rotate surplus Auto clients in
    -- all-PBF raids, where no one has to follow a whispered class list.
    local owners,partial={},nil
    for i,f in ipairs(jobs) do
      local pal=pals[i]
      if i==3 and pals[1].auto then pal=pals[3+(index-1)%(#pals-2)] end
      local needed=0
      for _,s in ipairs(subjects) do if s.weights[f] then needed=needed+1 end end
      if not allowExtras and needed>0 and needed<#subjects then
        partial=partial or {}
        partial[f]=pal
      elseif needed>0 or allowExtras and not pal.auto then
        if #subjects>1 or not pal.auto then lanes[f]=pal end
        owners[f]=pal
      end
    end
    if partial then
      -- Mixed classes may need singles to respect their priority lists.
      -- Give its exceptions to free Auto casters before asking for singles.
      for _,s in ipairs(subjects) do
        local assigned,used={},{}
        for f,pal in pairs(owners) do assigned[f],used[pal]=pal,true end
        -- Reserve Auto's own partial job first. One caster cannot
        -- give a Cat both Might and Wisdom.
        for f,pal in pairs(partial) do
          if s.weights[f] and pal.auto then assigned[f],used[pal]=pal,true end
        end
        for _,f in ipairs(jobs) do
          if partial[f] and s.weights[f] and not assigned[f] then
            local owner=partial[f]
            for _,pal in ipairs(pals) do
              if pal.auto and not used[pal] then owner=pal; break end
            end
            assigned[f],used[owner]=owner,true
          end
        end
        s.group=s
        allocations[s]=assigned
      end
    else
      for _,s in ipairs(subjects) do s.group=subjects end
      allocations[subjects]=owners
    end
  end
  return {lanes=lanes,allocations=allocations}
end

function Solver.compute(rows, pins, opts)
  local target = targetState()
  target.orders = {}
  local priorities = {}
  local byClass, pals = population(rows)
  local casters=groupCasters(pals,opts)
  pins = pins or {}
  for index, group in ipairs(Rules.GROUPS) do
    local class = group.class
    local members = byClass[class]
    if members then
      local subjects = {}
      for _, member in ipairs(members) do
        local pin = validPin(target, member, pins[member.character_name], pals)
        local subject = wishList(member, opts, pin, priorities)
        target.orders[member.character_name] = subject.order
        if #pals > 0 then
          target.managedTargets[member.character_name], target.managedClasses[class] = true, true
        end
        subjects[#subjects+1] = subject
      end
      local best = casters and groupClass(subjects,casters,index,opts.profile=="Raid") or classPlan(subjects, pals)
      for _, family in ipairs(families) do
        if best.lanes[family] then recordLane(target, class, family, best.lanes[family]) end
      end
      for _, subject in ipairs(subjects) do
        local member, pin = subject.member, subject.pin
        local owners = best.allocations[subject.group]
        for _, family in ipairs(families) do
          local pal = owners[family]
          if pal then
            local isPinned = pin and pin.family == family
            local via = best.lanes[family] and "greater" or "single"
            addEntry(target, member, family, pal, via, isPinned, not subject.weights[family] and not isPinned)
            if via == "single" and not isPinned and #subjects > 1 then
              local shared = true
              for _, other in ipairs(subjects) do
                if best.allocations[other.group][family] ~= pal then shared = false; break end
              end
              if not shared then target.autoPins[#target.autoPins+1] = { player=member.character_name,
                family=family, paladin=pal.name, reason="Individual class assignment" } end
            end
          end
        end
        local unpinnedSlots = #pals - (pin and 1 or 0)
        local rank = 0
        for _, family in ipairs(subject.order) do
          if not pin or pin.family ~= family then
            rank = rank + 1
            if rank <= unpinnedSlots and not owners[family] then
              addUncovered(target, member, family, "No available caster for this priority.")
            end
          end
        end
      end
    end
  end
  return target
end

local function manualPinOwner(pin, pals, assigned)
  if not pin then return end
  local best, score
  for _, pal in ipairs(pals) do
    if pal.caps.normal[pin.family] and (not pin.paladin or pin.paladin == pal.name) then
      local candidate = ownerQuality(pal, pin.family, "normal")
      if assigned[pal] == pin.family then candidate = candidate + 1000000
      elseif assigned[pal] == nil then candidate = candidate + 500000 end
      if not score or candidate > score then best, score = pal, candidate end
    end
  end
  return best
end

function Solver.computeManual(rows, manual, pins)
  local target = targetState()
  local byClass, pals = population(rows)
  target.manual = manual or {}
  pins = pins or {}
  for _, group in ipairs(Rules.GROUPS) do
    local class = group.class
    local members = byClass[class] or {}
    local assigned, allocations, pinOwners, laneCount = {}, {}, {}, {}
    for _, pal in ipairs(pals) do
      local family = (target.manual[pal.name] or {})[class]
      if Rules.isFamily(family) then
        target.managedClasses[class] = true
        if pal.caps.greater[family] or pal.caps.normal[family] then
          assigned[pal] = family
        else
          for _, member in ipairs(members) do addUncovered(target, member, family, "Assigned Paladin cannot cast this blessing.") end
        end
      elseif family == false then
        target.managedClasses[class] = true
      end
    end
    for _, member in ipairs(members) do
      local name = member.character_name
      local selection = {}
      local pin = validPin(target, member, pins[name], pals)
      local owner = manualPinOwner(pin, pals, assigned)
      if owner then
        selection[pin.family], pinOwners[name] = owner, pin
        target.managedClasses[class] = true
      end
      for _, pal in ipairs(pals) do
        local family = assigned[pal]
        if family and pal ~= owner and not selection[family] then selection[family] = pal end
      end
      allocations[name] = selection
      for family, pal in pairs(selection) do
        if not pin or pin.family ~= family then laneCount[pal] = (laneCount[pal] or 0) + 1 end
      end
    end
    local lanes = {}
    for _, pal in ipairs(pals) do
      local family = assigned[pal]
      if family and pal.caps.greater[family] and laneCount[pal] == #members
          and (#members > 1 or not pal.caps.normal[family]) then
        lanes[pal] = true
        recordLane(target, class, family, pal)
      end
    end
    for _, member in ipairs(members) do
      local name = member.character_name
      -- A later pin may be the first assignment that puts this class in scope.
      if target.managedClasses[class] then target.managedTargets[name] = true end
      for _, family in ipairs(families) do
        local pal, pin = allocations[name][family], pinOwners[name]
        if pal then
          if lanes[pal] or pal.caps.normal[family] then
            addEntry(target, member, family, pal, lanes[pal] and "greater" or "single", pin and pin.family == family)
          else
            addUncovered(target, member, family, "A player exception prevents a class-wide cast, and the Paladin lacks the single-target rank.")
          end
        end
      end
    end
  end
  return target
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Solver = Solver end
return Solver
