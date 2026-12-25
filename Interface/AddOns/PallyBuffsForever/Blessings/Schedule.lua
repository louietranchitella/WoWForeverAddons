local _, ns = ...
local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)

local Schedule = { GREATER_REFRESH=Flavor.GREATER_REFRESH, SINGLE_REFRESH=Flavor.NORMAL_REFRESH }

local function healthy(buff)
  if buff.camp then return buff.remaining>0 end
  return buff.remaining > (buff.isGreater and Schedule.GREATER_REFRESH or Schedule.SINGLE_REFRESH)
end

-- Prefer the same named source shown by /pbf debug. Only fall back to
-- the client flag for anonymous casts. Nil means ownership is unknown.
local function mine(buff, viewer)
  if buff.camp then return false end
  if buff.paladin then return buff.paladin==viewer end
  return buff.fromPlayer
end

local function external(buff, viewer)
  return mine(buff,viewer)==false
end

function Schedule.campCovered(buffs,family)
  if not buffs then return false end
  for _,b in ipairs(buffs) do
    if b.camp and b.family==family and b.remaining>0 then return true end
  end
  return false
end

local function externalCoverage(buffs, viewer, family, caster, untilExpiry)
  for _, buff in ipairs(buffs) do
    if buff.family==family and external(buff,viewer) and (healthy(buff) or untilExpiry and buff.remaining>0)
        and (not caster or buff.paladin==caster) then return true end
  end
  return false
end

local function ownsFamily(assignments, family)
  for _,entry in ipairs(assignments or {}) do
    if entry.family==family and not entry.extra then return entry end
  end
end

function Schedule.canSubstitute(buffs, viewer, original, candidate, caster, assignments, paired)
  if not externalCoverage(buffs,viewer,original,caster,paired) then return false end
  local held=false
  for _, buff in ipairs(buffs) do
    if buff.family==candidate and healthy(buff) then
      if not paired or not mine(buff,viewer) then return false end
      held=true
    end
    if buff.family~=candidate and buff.remaining>0 and not external(buff,viewer) then
      if not mine(buff,viewer) then return false end
      -- Replacing our blessing frees its matching camp effect. Check the
      -- actual blessing being replaced, including a previous fallback.
      if not Schedule.campCovered(buffs,buff.family)
          and not (caster and assignments and not ownsFamily(assignments,buff.family)) then
        return false
      end
    end
  end
  return true,held
end

function Schedule.liveIndex(buffs)
  local observed = {}
  for _, buff in ipairs(buffs or {}) do
    if buff.player and buff.family ~= nil and type(buff.remaining) == "number" then
      local playerBuffs = observed[buff.player] or {}
      playerBuffs[#playerBuffs+1] = buff
      observed[buff.player] = playerBuffs
    end
  end
  return observed
end

-- A recipient can have just three families. Read their short list instead
-- of allocating another nested table for every family on every update.
local function durations(buffs,family)
  local single,greater=0,0
  if buffs then
    for _,buff in ipairs(buffs) do
      if buff.family==family then
        if buff.isGreater then greater=math.max(greater,buff.remaining)
        else single=math.max(single,buff.remaining) end
      end
    end
  end
  return single,greater
end

local function protectClass(plan,class,family)
  if class then
    local protected=plan.protectedGreater[class] or {}
    protected[family]=true
    plan.protectedGreater[class]=protected
  end
end

-- Trading away our own higher-priority blessing would still leave only
-- one buff. Leave the second slot for the other Paladin.
function Schedule.keepHigher(buffs,viewer,assignments,order,family)
  local localEntry=ownsFamily(assignments,family)
  if not localEntry or localEntry.pinned or localEntry.paladin~=viewer then return end
  for _,higher in ipairs(order) do
    if higher==family then return end
    local owner=ownsFamily(assignments,higher)
    if owner and not owner.pinned and owner.paladin~=viewer and not Schedule.campCovered(buffs,higher) then
      for _,buff in ipairs(buffs) do
        if buff.family==higher and healthy(buff) and mine(buff,viewer) then return owner.paladin end
      end
    end
  end
end

-- Follow the actual caster of our blessing to the slot they left open.
-- With three Paladins that slot can itself be occupied by the third.
local function displaced(buffs,viewer,original,assignments,known,available,onlyOther)
  local family=original
  for _=1,#assignments do
    local source
    for _,b in ipairs(buffs) do
      if b.family==family and b.remaining>0 then
        if source or not external(b,viewer) then return end
        source=b
      end
    end
    if not source then return end
    local caster=source.paladin or (source.fromPlayer==false and onlyOther)
    if not caster or not available[caster] then return end
    local nextFamily
    for _,entry in ipairs(assignments) do
      if entry.paladin==caster and not entry.pinned and not entry.extra then nextFamily=entry.family end
    end
    if not nextFamily or nextFamily==original or nextFamily==family then return end
    local occupied=false
    for _,b in ipairs(buffs) do
      if b.family==nextFamily and b.remaining>0 and not mine(b,viewer) then occupied=true end
    end
    if not occupied then
      if not known[nextFamily] then return end
      local allowed,held=Schedule.canSubstitute(buffs,viewer,family,nextFamily,source.paladin,assignments,true)
      if allowed then return nextFamily,caster,family,not source.paladin,held end
      return
    end
    family=nextFamily
  end
end

function Schedule.swap(buffs,viewer,original,assignments,order,known,available,onlyOther)
  if Schedule.campCovered(buffs,original) then return end
  local localEntry=ownsFamily(assignments,original)
  if not localEntry or localEntry.pinned or localEntry.paladin~=viewer then return end
  if externalCoverage(buffs,viewer,original,nil,true) then
    return displaced(buffs,viewer,original,assignments,known,available,onlyOther)
  end
  -- The other Auto client can see our cast too. Hold our live slot
  -- while they fill the gap, even if our blessing is lower priority.
  for _,b in ipairs(buffs) do
    if mine(b,viewer) and b.remaining>0 and b.family~=original and known[b.family]
        and not Schedule.campCovered(buffs,b.family) then
      local owner=ownsFamily(assignments,b.family)
      local caps=owner and available[owner.paladin]
      if owner and not owner.pinned and type(caps)=="table" and caps[original] then
        return b.family,owner.paladin,b.family,false,healthy(b)
      end
    end
  end
  -- An off-plan third blessing can also occupy a partner's slot.
  for _,family in ipairs(order) do
    if family==original then return end
    local owner=ownsFamily(assignments,family)
    if known[family] and owner and not owner.pinned and available[owner.paladin]==true then
      for _,b in ipairs(buffs) do
        local named=b.paladin==owner.paladin
        local outside=not b.paladin and b.fromPlayer==false and onlyOther==owner.paladin
        if (named or outside) and external(b,viewer) and b.family~=family
            and not ownsFamily(assignments,b.family) then
          local allowed,held=Schedule.canSubstitute(buffs,viewer,b.family,family,named and owner.paladin or nil,
            assignments,false)
          if allowed then return family,owner.paladin,b.family,not named,held end
        end
      end
    end
  end
end

-- A spare Auto caster may close the last gap when its named owner
-- spent their slot on a different blessing. Never take an untouched
-- assignment just because its caster hasn't buffed yet.
function Schedule.spare(buffs,viewer,assignments,known,available)
  if not buffs or not assignments or #assignments<2 or not available then return end
  local missing
  for _,entry in ipairs(assignments) do
    if entry.paladin==viewer or entry.pinned or type(available[entry.paladin])=="table" then return end
    if not entry.extra and not externalCoverage(buffs,viewer,entry.family,nil,true) then
      if missing or not known[entry.family] then return end
      missing=entry
    end
  end
  if not missing or available[missing.paladin]~=true then return end
  local evidence
  for _,b in ipairs(buffs) do
    if b.remaining>0 then
      if not external(b,viewer) or b.family==missing.family then return end
      if not b.camp and b.paladin==missing.paladin then evidence=b.family end
    end
  end
  if not evidence then return end
  -- Use one volunteer, even when several PBF clients have no job.
  for name,caps in pairs(available) do
    if type(caps)=="table" and caps[missing.family] and name<viewer then return end
  end
  return missing.family,missing.paladin,evidence
end

local function addFallback(plan, ctx, name, entry, assignments, buffs, class)
  if not (ctx.fallbackOrder and entry.paladin==ctx.viewer and not entry.pinned) then return end
  if not externalCoverage(buffs,ctx.viewer,entry.family) then return end
  protectClass(plan,class,entry.family)
  -- The other caster may have supplied our SECOND priority. Start at
  -- the top so a missing first choice wins over any spare third choice.
  for _, family in ipairs(ctx.fallbackOrder(name)) do
    local owner = ownsFamily(assignments,family)
    if not owner and ctx.fallbackKnown[family] and Schedule.canSubstitute(buffs,ctx.viewer,entry.family,family) then
      local action={kind="single", family=family, paladin=entry.paladin, target=name,
        isGreater=false, remaining=0, temporaryFor=entry.family, campSwap=buffs.campSwap,
        reason="Assigned blessing already covered"}
      plan.actions[#plan.actions+1]=action
      plan.effective=plan.effective or {}
      plan.effective[name]=action
      return
    end
    -- During discovery, never spend the free slot on a lower priority
    -- if the Paladin covering us still owes the player this blessing.
    if owner and owner.paladin~=ctx.viewer and Schedule.canSubstitute(buffs,ctx.viewer,entry.family,family) then
      for _,buff in ipairs(buffs) do
        if not buff.camp and buff.family==entry.family and (not buff.paladin or buff.paladin==owner.paladin) then return end
      end
    end
  end
end

-- A confirmed cast marks this assignment done until new evidence arrives.
-- Never infer a refresh time when the client has hidden the expiration.
function Schedule.bgPending(casts,id,family)
  return casts[id]~=family
end

-- Only open a split class with a Greater while every classmate still
-- needs our cast. A single already in place must survive later refreshes.
function Schedule.splitSafe(buffs,viewer,family)
  if buffs then
    for _,b in ipairs(buffs) do
      if b.remaining>0 and (b.camp or not external(b,viewer) or b.family==family) then return false end
    end
  end
  return true
end

local function batchSplits(plan,ctx,observed)
  local groups
  for _,a in ipairs(plan.actions) do
    if a.paladin==ctx.viewer and not (a.isGreater or a.temporaryFor or a.pinned or a.campSwap) then
      local class=ctx.classOf[a.target]
      if class and ctx.readable[a.target] then
        groups=groups or {}
        local g=groups[class] or {size=0,count=0}
        groups[class]=g
        g.size=g.size+1
        g[a.family]=(g[a.family] or 0)+1
        if g[a.family]>g.count then g.family,g.count=a.family,g[a.family] end
      end
    end
  end
  if not groups then return end
  for class,g in pairs(groups) do
    if g.count>=2 and g.size>g.count and not plan.protectedGreater[class] then
      local n=0
      for name,c in pairs(ctx.classOf) do
        if c==class then
          if not Schedule.splitSafe(observed[name],ctx.viewer,g.family) then n=-1; break end
          n=n+1
        end
      end
      if n==g.size then
        for _,a in ipairs(plan.actions) do
          if a.paladin==ctx.viewer and ctx.classOf[a.target]==class and a.family==g.family then
            a.kind,a.isGreater,a.split="greater",true,true
          end
        end
        plan.batch[class]=plan.batch[class] or {}
        plan.batch[class][g.family]=true
      end
    end
  end
end

function Schedule.plan(target, liveBuffs, ctx)
  ctx = ctx or {}
  local observed = Schedule.liveIndex(liveBuffs)
  local exclude, forceSingles = ctx.exclude or {}, ctx.forceSingles or {}
  local plan = { actions={}, rebuff={ raid=false, paladins={}, reasons={} }, batch={}, protectedGreater={}, waitingFor={} }
  -- Greater hits classmates even when this particular recipient is
  -- pinned, assigned to another caster or has no remaining fallback.
  for _,buff in ipairs(liveBuffs or {}) do
    if buff.camp and buff.remaining>0 then
      protectClass(plan,ctx.classOf and ctx.classOf[buff.player],buff.family)
      -- A longer blessing can hide this benefit in the display timers.
      -- Keep the live evidence for the flyout's pre-combat check.
      plan.campBuffs=plan.campBuffs or {}
      plan.campBuffs[buff.player]=observed[buff.player]
      -- Only the current scan can authorize replacing our active blessing.
      -- Mark the local per-player list, never the saved or shared plan.
      local buffs=observed[buff.player]
      if ctx.fallbackOrder and buffs then
        for _,b in ipairs(buffs) do
          if b.family==buff.family and b.remaining>0 and mine(b,ctx.viewer) then
            buffs.campSwap=true
            break
          end
        end
      end
    end
  end
  local names = {}
  for name in pairs(target.perPlayer or {}) do names[#names+1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    if not exclude[name] then
      local assignments=target.perPlayer[name]
      local class=ctx.classOf and ctx.classOf[name]
      if ctx.allowSpare and observed[name] and not ctx.inCombat and not ctx.bgReads then
        local family,caster,evidence=Schedule.spare(observed[name],ctx.viewer,assignments,ctx.fallbackKnown,ctx.adaptive)
        if family then
          local fill={kind="single",family=family,paladin=ctx.viewer,target=name,isGreater=false,remaining=0,
            spare=true,temporaryFor=evidence,coverageBy=caster,evidence=evidence,reason="Spare Paladin covering a missed blessing"}
          plan.actions[#plan.actions+1]=fill
          plan.effective=plan.effective or {}
          plan.effective[name]=fill
        end
      end
      for _, entry in ipairs(assignments) do
        -- Wait until either rank expires or is close to expiring before spending mana or a reagent again.
        local single,greater=durations(observed[name],entry.family)
        local states=ctx.bgReads and ctx.bgReads[name]
        local state=states and states[entry.family]
        local row=state=="hidden" and ctx.byName[name] or nil
        if states and entry.paladin==ctx.viewer then
          plan.bgAssigned=true
          if state~="live" then plan.bgHidden=true end
        end
        local pending=not entry.extra and state~="present" and (not row or (entry.paladin==ctx.viewer and
          Schedule.bgPending(ctx.bgCasts,row.guid or name,entry.family)))
        local due=pending and single <= Schedule.SINGLE_REFRESH and greater <= Schedule.GREATER_REFRESH
          and not Schedule.campCovered(observed[name],entry.family)
        local swap,caster,evidence,anonymous,held
        if not states and ctx.fallbackOrder and entry.paladin==ctx.viewer and observed[name] and #assignments>1
            and (due or externalCoverage(observed[name],ctx.viewer,entry.family)) then
          swap,caster,evidence,anonymous,held=Schedule.swap(observed[name],ctx.viewer,entry.family,assignments,
            ctx.fallbackOrder(name),ctx.fallbackKnown,ctx.adaptive or ctx.unconfirmedPaladins or {},ctx.onlyOther)
        end
        local other=due and not states and ctx.fallbackOrder and entry.paladin==ctx.viewer and observed[name]
          and Schedule.keepHigher(observed[name],ctx.viewer,assignments,ctx.fallbackOrder(name),entry.family)
        if swap then
          protectClass(plan,class,entry.family)
          local effective={kind="single",family=swap,paladin=ctx.viewer,target=name,
            isGreater=false,remaining=0,temporaryFor=entry.family,coverageBy=caster,evidence=evidence,
            anonymous=anonymous,reason="Other Paladin supplied a different blessing"}
          plan.effective=plan.effective or {}
          plan.effective[name]=effective
          if not held then plan.actions[#plan.actions+1]=effective end
        elseif other then
          protectClass(plan,class,entry.family)
          plan.waitingFor[name]=other
        elseif due then
          local campSwap=entry.paladin==ctx.viewer and observed[name] and observed[name].campSwap
          local useGreater = entry.via == "greater" and not forceSingles[entry.paladin] and not campSwap
          if campSwap then protectClass(plan,class,entry.family) end
          local action = { kind=useGreater and "greater" or "single", family=entry.family,
            paladin=entry.paladin, target=name, isGreater=useGreater, pinned=entry.pinned, campSwap=campSwap,
            remaining=math.max(single, greater), bgClass=row and row.class,
            reason=row and "Assigned, buffs hidden" or "Missing or expiring soon" }
          plan.actions[#plan.actions+1] = action
          if useGreater and class then
            if not plan.batch[class] then plan.batch[class] = {} end
            plan.batch[class][entry.family] = true
          end
          if not ctx.inCombat and useGreater and greater > 0 then
            plan.rebuff.paladins[entry.paladin] = true
            plan.rebuff.raid = true
          end
        elseif not entry.extra and (not states or ctx.readable[name]) then
          addFallback(plan,ctx,name,entry,assignments,observed[name] or {},class)
        end
      end
    end
  end
  if target.profile=="Raid" and ctx.fallbackOrder and ctx.classOf and ctx.readable and not ctx.inCombat
      and not ctx.bgReads and not forceSingles[ctx.viewer] and next(target.singles or {}) then
    batchSplits(plan,ctx,observed)
  end
  table.sort(plan.actions,function(a,b)
    if a.remaining~=b.remaining then return a.remaining<b.remaining end
    if a.target~=b.target then return a.target<b.target end
    return a.family<b.family
  end)
  if plan.rebuff.raid then plan.rebuff.reasons[1] = "greater near expiry" end
  return plan,observed
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Schedule = Schedule end
return Schedule
