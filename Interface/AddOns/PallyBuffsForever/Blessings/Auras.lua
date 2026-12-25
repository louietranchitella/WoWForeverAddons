local _, ns = ...
local Rules = require and require("Blessings.Rules") or (ns and ns.Blessings.Rules)

local Auras = {}
local A = { DEVOTION=1, RETRIBUTION=2, CONCENTRATION=3, SHADOWRES=4, FROSTRES=5, FIRERES=6 }
Auras.AURA = A

local levelNeeded = { 1, 16, 22, 28, 32, 36 }
local armor = { A.DEVOTION, A.RETRIBUTION, A.CONCENTRATION }
local healer = { A.CONCENTRATION, A.DEVOTION, A.RETRIBUTION }
local melee = { A.RETRIBUTION, A.DEVOTION, A.CONCENTRATION }

local function roleOrder(row, profile)
  local spec = Rules.archetypeOf(row)
  if spec == "PALADIN_PROT_TANK" then
    local preferRetribution = profile == "Dungeon" or profile == "World"
    return 1, preferRetribution and melee or armor
  end
  if spec == "PALADIN_HOLY" then return 2, healer end
  if spec == "PALADIN_RET_DPS" then return 3, melee end
  return 4, armor
end

local function available(row, id, canUse)
  if canUse and canUse(row.character_name, id) == false then return false end
  if row.auraKnown and row.auraKnown[id] ~= nil then return row.auraKnown[id] == true end
  return not row.level or row.level >= levelNeeded[id]
end

function Auras.assign(rows, locks, opts)
  locks = locks or {}
  local canUse = opts and opts.canUse
  local profile = opts and opts.profile
  local groupByNumber, assigned = {}, {}
  for _, row in ipairs(rows or {}) do
    if not row.bench and row.class == "PALADIN" and row.character_name and row.connected ~= false then
      local subgroup = row.group_number or 1
      local group = groupByNumber[subgroup] or { pending={}, used={} }
      groupByNumber[subgroup] = group
      local locked = locks[row.character_name]
      if levelNeeded[locked] then
        assigned[row.character_name] = locked
        group.used[locked] = true
      else
        local priority, order = roleOrder(row, profile)
        group.pending[#group.pending+1] = { row=row, priority=priority, order=order }
      end
    end
  end
  for _, group in pairs(groupByNumber) do
    table.sort(group.pending, function(a, b)
      if a.priority ~= b.priority then return a.priority < b.priority end
      return a.row.character_name < b.row.character_name
    end)
    for _, entry in ipairs(group.pending) do
      local nextAura, fallback
      for _, id in ipairs(entry.order) do
        if available(entry.row, id, canUse) then
          fallback = fallback or id
          if not group.used[id] then nextAura = id; break end
        end
      end
      nextAura = nextAura or fallback
      if nextAura then
        assigned[entry.row.character_name] = nextAura
        group.used[nextAura] = true
      end
    end
  end
  return assigned
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Auras = Auras end
return Auras
