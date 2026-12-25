local _, ns = ...
local PaladinCaps = require and require('Blessings.PaladinCaps') or (ns and ns.Blessings.PaladinCaps)

local SpecDetect = { cache = {} }

-- WoW Forever uses one class TraitTree with the three specializations exposed
-- as ordered display groups. Compare the active config's tree against the class
-- so a stale inspect config for another class cannot be attributed to this row.
local trees = {
  WARRIOR = { 1117, 'Arms', 'Fury', 'Protection' },
  PALADIN = { 1100, 'Holy', 'Protection', 'Retribution' },
  HUNTER = { 1091, 'Beast Mastery', 'Marksmanship', 'Survival' },
  ROGUE = { 1111, 'Assassination', 'Combat', 'Subtlety' },
  PRIEST = { 1114, 'Discipline', 'Holy', 'Shadow' },
  SHAMAN = { 1082, 'Elemental', 'Enhancement', 'Restoration' },
  MAGE = { 1112, 'Arcane', 'Fire', 'Frost' },
  WARLOCK = { 1116, 'Affliction', 'Demonology', 'Destruction' },
  DRUID = { 1089, 'Balance', 'Feral', 'Restoration' },
}
local healer = { Holy = true, Discipline = true, Restoration = true }
local meleeHunterSpells = { 1317257, 129648 } -- Strider Kick, Lacerating Strikes

local function plain(g, value)
  if g.issecretvalue and g.issecretvalue(value) then return nil end
  return value
end
SpecDetect.plain = plain

local function key(name)
  return type(name) == 'string' and name ~= '' and name:lower() or nil
end

function SpecDetect.unitName(g, unit)
  local display = g.GetUnitName and plain(g, g.GetUnitName(unit, true))
  if type(display) == 'string' and display ~= '' and display ~= g.UNKNOWNOBJECT then return display end
  if not g.UnitName and not g.UnitFullName then return nil end
  local name, realm
  if g.UnitFullName then name, realm = g.UnitFullName(unit) end
  name = plain(g, name)
  if not name and g.UnitName then name, realm = g.UnitName(unit) end
  name, realm = plain(g, name), plain(g, realm)
  if type(name) ~= 'string' or name == '' or name == g.UNKNOWNOBJECT then return nil end
  if type(realm) == 'string' and realm ~= '' then return name .. '-' .. realm end
  return name
end

local function readKnownSpell(g, ids)
  local spellbook, bank = g.C_SpellBook, g.Enum and g.Enum.SpellBookSpellBank
  local known = spellbook and bank and spellbook.IsSpellKnown
  if not (known or g.IsPlayerSpell or g.IsSpellKnown) then return nil end
  local unreadable = false
  for _, id in ipairs(ids or {}) do
    local result
    if known then result = plain(g, known(id, bank.Player))
    elseif g.IsPlayerSpell then result = plain(g, g.IsPlayerSpell(id))
    else result = plain(g, g.IsSpellKnown(id)) end
    if result == true then return true, id end
    if result == nil then unreadable = true end
  end
  if not unreadable then return false end
end

function SpecDetect.knownSpell(ids, globals)
  local ok, known, spell = pcall(readKnownSpell, globals or _G, ids)
  if ok then return known, spell end
end

local function dominantGroup(g, configId, treeId)
  local traits = g.C_Traits
  local display = plain(g, traits.GetGroupDisplayInfoByTreeID(treeId))
  if type(display) ~= 'table' or #display ~= 3 then return nil end
  local groups, byId, ids = {}, {}, {}
  for _, info in ipairs(display) do
    info = plain(g, info)
    local id = info and plain(g, info.groupID)
    local order = info and plain(g, info.orderIndex)
    if type(id) ~= 'number' or type(order) ~= 'number' or byId[id] then return nil end
    local group = { id = id, order = order, points = 0 }
    groups[#groups+1], ids[#ids+1], byId[id] = group, id, group
  end
  table.sort(groups, function(a, b) return a.order < b.order end)
  if groups[1].order == groups[2].order or groups[2].order == groups[3].order then return nil end
  local currencies = plain(g, traits.GetGroupCurrencyInfo(configId, ids))
  if type(currencies) ~= 'table' then return nil end
  for _, info in ipairs(currencies) do
    info = plain(g, info)
    local id = info and plain(g, info.traitNodeGroupID)
    local list = info and plain(g, info.currencyInfos)
    local currency = list and plain(g, list[1])
    local spent = currency and plain(g, currency.spent)
    if not id or not byId[id] or type(spent) ~= 'number' or spent < 0 then return nil end
    byId[id].points = spent
  end
  local winner, best = nil, 0
  for i, group in ipairs(groups) do
    if group.points > best then winner, best = i, group.points
    elseif group.points == best then winner = nil end
  end
  -- A valid tie has no winner. An empty or unreadable response has
  -- no evidence that the player's last confirmed build changed.
  return winner, #currencies>0
end

local function selectedSpells(g, configId, treeId)
  local traits = g.C_Traits
  if not (traits.GetTreeNodes and traits.GetNodeInfo and traits.GetEntryInfo and traits.GetDefinitionInfo) then return nil end
  local ids = plain(g, traits.GetTreeNodes(treeId))
  if type(ids) ~= 'table' then return nil end
  local spells, complete = {}, #ids>0
  for _, id in ipairs(ids) do
    id = plain(g, id)
    if not id then return nil end
    local node = plain(g, traits.GetNodeInfo(configId, id))
    local entry = node and plain(g, node.activeEntry)
    local rank = entry and plain(g, entry.rank) or (node and plain(g, node.activeRank))
    if type(rank) ~= 'number' then
      complete = false
    elseif rank > 0 then
      local entryId = entry and plain(g, entry.entryID)
      local info = entryId and plain(g, traits.GetEntryInfo(configId, entryId))
      local definitionId = info and plain(g, info.definitionID)
      local definition = definitionId and plain(g, traits.GetDefinitionInfo(definitionId))
      local spellId = definition and plain(g, definition.spellID)
      if type(spellId) == 'number' then spells[spellId] = math.max(rank, spells[spellId] or 0)
      else complete = false end
    end
  end
  return spells, complete
end

local function readTraits(g, class, isInspect)
  local tree, traits = trees[class], g.C_Traits
  if not (tree and traits and traits.GetConfigInfo and traits.GetGroupDisplayInfoByTreeID and traits.GetGroupCurrencyInfo) then return end
  local configId
  if isInspect then
    if traits.HasValidInspectData and plain(g, traits.HasValidInspectData()) ~= true then return end
    local constants = g.Constants and g.Constants.TraitConsts
    configId = constants and constants.INSPECT_TRAIT_CONFIG_ID or -1
  elseif g.C_ClassTalents and g.C_ClassTalents.GetActiveConfigID then
    configId = plain(g, g.C_ClassTalents.GetActiveConfigID())
  end
  if type(configId) ~= 'number' then return end
  if not isInspect and traits.ConfigHasStagedChanges and plain(g, traits.ConfigHasStagedChanges(configId)) ~= false then
    return nil, configId
  end

  local config = plain(g, traits.GetConfigInfo(configId))
  local treeIds = config and plain(g, config.treeIDs)
  if type(treeIds) ~= 'table' then return end
  for _, id in ipairs(treeIds) do
    if plain(g, id) == tree[1] then
      local group, pointsRead = dominantGroup(g, configId, id)
      local spellRanks, complete
      if class == 'PALADIN' or class == 'HUNTER' then
        local ok, result, full = pcall(selectedSpells, g, configId, id)
        if ok then spellRanks, complete = result, full end
      end
      return { configId = configId, spec = group and tree[group+1], spellRanks = spellRanks,
        incompleteSpec = not pointsRead or nil,
        incompleteHunter = class=='HUNTER' and not complete or nil }
    end
  end
end

function SpecDetect.defaultAPI(globals)
  local g = globals or _G
  return {
    unitName = function(unit) return SpecDetect.unitName(g, unit) end,
    unitClass = function(unit)
      if g.UnitClass then
        local localized, class = g.UnitClass(unit)
        return plain(g, localized), plain(g, class)
      end
    end,
    unitGUID = function(unit) return g.UnitGUID and plain(g, g.UnitGUID(unit)) end,
    now = function() return g.GetTime and plain(g, g.GetTime()) end,
    readTraits = function(class, isInspect)
      local ok, result, stagedId = pcall(readTraits, g, class, isInspect)
      if ok then return result, stagedId end
    end,
    known = function(ids) return SpecDetect.knownSpell(ids, g) end,
  }
end

function SpecDetect.detect(unit, isInspect, api, prior)
  api = api or SpecDetect.defaultAPI()
  local name = api.unitName(unit)
  local _, class = api.unitClass(unit)
  local cacheKey = key(name)
  if not cacheKey or not trees[class] then return nil end
  local talents, stagedId = api.readTraits(class, isInspect)
  if isInspect and not talents then return nil end
  local previous = SpecDetect.cache[cacheKey]
  local guid = api.unitGUID and api.unitGUID(unit)
  if isInspect and talents.incompleteSpec and prior and (prior.spec or prior.meleeSurvival)
      and guid and prior.guid==guid and prior.class==class then return nil end
  -- Keep the applied local build through a transient talent read failure.
  -- Spell availability is still checked against the current spellbook below.
  if not isInspect and (not talents or talents.incompleteSpec) and previous and previous.traits
      and previous.class==class and guid and previous.guid==guid
      and (not stagedId or previous.traits.configId==stagedId) then
    talents = previous.traits
  end
  local spec = talents and talents.spec
  local spells = talents and talents.spellRanks
  local result = {
    name = name, class = class, spec = spec, traits = talents,
    specSource = spec and (isInspect and 'inspected' or 'talents') or nil,
    role = spec and (spec == 'Protection' and 'Tank' or (healer[spec] and 'Healer' or 'DPS')) or nil,
    observedAt = api.now and api.now() or 0,
    guid = guid,
  }
  if class == 'HUNTER' then
    result.meleeSurvival = false
    for _, id in ipairs(meleeHunterSpells) do
      if spells and (spells[id] or 0) > 0 then result.meleeSurvival = true; break end
    end
    -- Missing node data cannot disprove a known melee talent. Let the
    -- normal inspection retry run without resetting the freshness timer.
    if isInspect and talents.incompleteHunter and not result.meleeSurvival
        and prior and prior.meleeSurvival and prior.guid and prior.guid==result.guid then return nil end
  elseif class == 'PALADIN' then
    local known
    if not isInspect then known = api.known end
    for field, value in pairs(PaladinCaps.derive({ known = known, talents = spells })) do result[field] = value end
  end
  SpecDetect.cache[cacheKey] = result
  return result
end

function SpecDetect.get(name, now, maxAge)
  local hit = SpecDetect.cache[key(name)]
  if hit and now and maxAge and now - hit.observedAt >= maxAge then return nil end
  return hit
end

function SpecDetect.prune(now,viewer)
  for name,hit in pairs(SpecDetect.cache) do
    if hit.name~=viewer and now-hit.observedAt>=180 then SpecDetect.cache[name]=nil end
  end
end

function SpecDetect.clear(name)
  local cacheKey = key(name)
  if name == nil then SpecDetect.cache = {}
  elseif cacheKey then SpecDetect.cache[cacheKey] = nil end
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.SpecDetect = SpecDetect end
return SpecDetect
