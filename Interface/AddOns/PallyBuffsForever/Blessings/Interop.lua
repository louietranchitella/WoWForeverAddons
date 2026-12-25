local _, ns = ...
local Interop = {}

-- PallyPower 1.6.14 Camelot protocol. Its ninth class is Shaman, not Era's pet slot.
local Flavor = require and require("Flavor") or ns.Blessings.Flavor
local classToWire, wireToClass = Flavor.CLASS_TO_WIRE, Flavor.CLASS_ORDER
local blessingToWire = { [0]=1, [1]=2, [4]=3 }
local wireToBlessing = { [1]=0, [2]=1, [3]=4 }

function Interop.blessingIdToWire(id) return blessingToWire[id] end
function Interop.classWire(class) return classToWire[class] end
function Interop.wireToBlessingId(id) return wireToBlessing[id] end

local function plain(value)
  return not (_G.issecretvalue and _G.issecretvalue(value))
end

-- Reject malformed names instead of deleting delimiters and potentially targeting someone else.
function Interop.wireSafe(name)
  if not plain(name) or type(name)~="string" or name=="" or #name>100
      or name:find("[%c@_]") or name:find("^ ") or name:find(" $") then return nil end
  return name
end

local function targetKey(class, name) return class .. "\0" .. name end

local function sortedKeys(t)
  local keys = {}
  for key in pairs(t) do keys[#keys+1] = key end
  table.sort(keys)
  return keys
end

-- The same plan deltas drive the local PallyPower grid and the wire. Only managed class columns,
-- the per-player exceptions, and explicitly set auras are touched. Roster range does not change
-- the solve; it temporarily defers override writes for targets PallyPower cannot currently see.
function Interop.planDeltas(target, roster, opts)
  target, opts = target or {}, opts or {}
  local unavailable, offline = opts.unreachable or {}, opts.offline or {}
  local classOf, pals, present = {}, {}, {}
  for _, row in ipairs(roster or {}) do
    local name = Interop.wireSafe(row.character_name)
    local class = plain(row.class) and classToWire[row.class]
    if name and class then
      classOf[name] = class
      if class==5 and not present[name] and plain(row.connected) and row.connected~=false and not offline[name] then
        pals[#pals+1], present[name] = name, true
      end
    end
  end
  table.sort(pals)

  local greaters, classClears, singles, normalClasses = {}, {}, {}, {}
  for class, managed in pairs(target.managedClasses or {}) do
    if managed and classToWire[class] then greaters[classToWire[class]] = {} end
  end
  for class, assignments in pairs(target.greaters or {}) do
    local wire = classToWire[class]
    if wire then
      for _, assignment in ipairs(assignments) do
        local pal = Interop.wireSafe(assignment.paladin)
        local family = plain(assignment.family) and blessingToWire[assignment.family]
        if pal and present[pal] and family then
          greaters[wire] = greaters[wire] or {}
          greaters[wire][pal] = family
        end
      end
    end
  end

  local function addSingle(pal, name, family)
    name, pal = Interop.wireSafe(name), Interop.wireSafe(pal)
    local class = name and classOf[name]
    local wire = plain(family) and blessingToWire[family]
    if not (class and wire and pal and present[pal]) then return end
    normalClasses[class] = true
    -- A caster with only singles in this class must lose its conflicting class-wide assignment.
    if not greaters[class] then
      classClears[class] = classClears[class] or {}
      classClears[class][pal] = true
    end
    if unavailable[name] then return end
    local key = targetKey(class, name)
    singles[key] = singles[key] or { cw=class, tname=name, by={} }
    singles[key].by[pal] = wire
  end
  for name, assignments in pairs(target.singles or {}) do
    for _, assignment in ipairs(assignments) do addSingle(assignment.paladin, name, assignment.family) end
  end
  for _, pin in ipairs(target.autoPins or {}) do addSingle(pin.paladin, pin.player, pin.family) end

  return { greaters=greaters, classClears=classClears, normalClasses=normalClasses, singles=singles,
    pals=pals, present=present, classOf=classOf, managedTargets=target.managedTargets }
end

-- PallyPower's normal table is keyed by GetUnitName/GetRaidRosterInfo. The caster key follows
-- PallyPower's own RemoveRealmName in local tables; NASSIGN deliberately leaves its target full.
function Interop.staleSingleClears(deltas, normal, pals, opts)
  local clears, seen = {}, {}
  if type(deltas)~="table" then return clears end
  opts = opts or {}
  local unavailable = opts.unreachable or {}
  local casterKey = opts.casterKey or function(name) return name end
  local managed = {}
  for class in pairs(deltas.greaters) do managed[class] = true end
  for class in pairs(deltas.normalClasses) do managed[class] = true end

  local function consider(pal, class, name)
    if not Interop.wireSafe(name) or unavailable[name] then return end
    local key = targetKey(class, name)
    if deltas.singles[key] then return end
    local fullKey = pal .. "\0" .. key
    if seen[fullKey] then return end
    clears[#clears+1], seen[fullKey] = { pal=pal, cw=class, tname=name }, true
  end

  for _, pal in ipairs(pals or {}) do
    local assignments = normal and normal[casterKey(pal)]
    if type(assignments)=="table" then
      for class in pairs(managed) do
        local byTarget = assignments[class]
        if type(byTarget)=="table" then
          for name, family in pairs(byTarget) do
            if plain(family) and family and family~=0
                and (not deltas.managedTargets or deltas.managedTargets[name]) then
              consider(pal,class,name)
            end
          end
        end
      end
    end
  end
  -- Retain explicit clears until submission succeeds. Local application already removed these rows.
  for _, clear in ipairs(opts.pendingClears or {}) do
    if deltas.present[clear.pal] and deltas.classOf[clear.tname]==clear.cw then
      consider(clear.pal,clear.cw,clear.tname)
    end
  end
  table.sort(clears,function(a,b)
    if a.pal~=b.pal then return a.pal<b.pal end
    if a.cw~=b.cw then return a.cw<b.cw end
    return a.tname<b.tname
  end)
  return clears
end

local function singleEntry(pal, class, name, value)
  -- ASSIGN/AASSIGN accept spaces. Only NASSIGN officially encodes spaces as underscores.
  return string.format("%s %d %s %d", pal:gsub(" ","_"), class, name:gsub(" ","_"), value)
end

local function appendSingleBatches(messages, entries)
  for _, pal in ipairs(sortedKeys(entries)) do
    local line, count = "NASSIGN", 0
    for _, entry in ipairs(entries[pal]) do
      if count>=5 or #line+#entry+1>249 then
        messages[#messages+1], line, count = line, "NASSIGN", 0
      end
      line = line .. (count==0 and " " or "@") .. entry
      count = count+1
    end
    if count>0 then messages[#messages+1] = line end
  end
end

function Interop.nassignClearMessages(clears)
  local messages, entries = {}, {}
  for _, clear in ipairs(clears or {}) do
    local pal, name = Interop.wireSafe(clear.pal), Interop.wireSafe(clear.tname)
    if pal and name and wireToClass[clear.cw] then
      entries[pal] = entries[pal] or {}
      entries[pal][#entries[pal]+1] = singleEntry(pal,clear.cw,name,0)
    end
  end
  appendSingleBatches(messages,entries)
  return messages
end

function Interop.filteredAuras(auras,deltas)
  local out = {}
  for name, aura in pairs(auras or {}) do
    if Interop.wireSafe(name) and deltas.present[name] and plain(aura)
        and type(aura)=="number" and aura==math.floor(aura) and aura>=1 and aura<=6 then
      out[name] = aura
    end
  end
  return out
end

function Interop.projectDeltas(deltas,auras,clears)
  local messages = Interop.nassignClearMessages(clears)
  for _, class in ipairs(sortedKeys(deltas.greaters)) do
    for _, pal in ipairs(deltas.pals) do
      messages[#messages+1] = string.format("ASSIGN %s %d %d",pal,class,deltas.greaters[class][pal] or 0)
    end
  end
  for _, class in ipairs(sortedKeys(deltas.classClears)) do
    for _, pal in ipairs(sortedKeys(deltas.classClears[class])) do
      messages[#messages+1] = string.format("ASSIGN %s %d 0",pal,class)
    end
  end

  -- Keep each NASSIGN batch to one caster. The stock decoder stops processing on the first
  -- unauthorized caster, which must not also suppress a later allowed entry in the batch.
  local entries = {}
  for _, key in ipairs(sortedKeys(deltas.singles)) do
    local entry = deltas.singles[key]
    for _, pal in ipairs(deltas.pals) do
      entries[pal] = entries[pal] or {}
      entries[pal][#entries[pal]+1] = singleEntry(pal,entry.cw,entry.tname,entry.by[pal] or 0)
    end
  end
  appendSingleBatches(messages,entries)

  auras = Interop.filteredAuras(auras,deltas)
  for _, pal in ipairs(sortedKeys(auras)) do
    messages[#messages+1] = string.format("AASSIGN %s %d",pal,auras[pal])
  end
  return messages
end

function Interop.projectTarget(target, auras, roster, normal, opts)
  local deltas = Interop.planDeltas(target,roster,opts)
  return Interop.projectDeltas(deltas,auras,Interop.staleSingleClears(deltas,normal,deltas.pals,opts))
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Interop = Interop end
return Interop
