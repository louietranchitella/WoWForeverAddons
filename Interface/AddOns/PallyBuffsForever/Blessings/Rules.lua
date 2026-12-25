local _, ns = ...
local Rules = {}

-- Keep the historical family IDs for saved layouts and PallyPower projections.
local B = { WISDOM=0, MIGHT=1, SALVATION=2, LIGHT=3, KINGS=4, SANCTUARY=5 }
Rules.BLESSING = B
Rules.ACTIVE_FAMILIES = { B.WISDOM, B.MIGHT, B.KINGS }
Rules.PROFILES = { "World", "Dungeon", "Raid", "PvP" }
local valid = { [B.WISDOM]=true, [B.MIGHT]=true, [B.KINGS]=true }
local profiles = { World=true, Dungeon=true, Raid=true, PvP=true }

local physical = { B.MIGHT, B.KINGS }
local kingsWisdom = { B.KINGS, B.WISDOM, B.MIGHT }
local mana = { B.WISDOM, B.KINGS }
local tank = { B.KINGS, B.MIGHT }
local manaWithMight = { B.WISDOM, B.KINGS, B.MIGHT }
local melee = { B.KINGS, B.MIGHT, B.WISDOM }
local PALADIN_PROTECTION = "PALADIN_PROT_TANK"
local defaults, classOf = {}, {}

local function spec(key, label, priority)
  defaults[key] = priority
  return { key=key, label=label }
end

local function group(class, label, priority, specs)
  defaults[class] = priority
  classOf[class] = class
  for _, entry in ipairs(specs) do classOf[entry.key] = class end
  return { key=class, class=class, label=label, specs=specs }
end

Rules.GROUPS = {
  group("WARRIOR", "Warrior", tank, {
    spec("WARRIOR_ARMS", "Arms", tank), spec("WARRIOR_FURY", "Fury", tank),
    spec("WARRIOR_PROT_TANK", "Protection / Tank", tank),
  }),
  group("ROGUE", "Rogue", physical, {
    spec("ROGUE_ASSASSINATION", "Assassination", physical), spec("ROGUE_COMBAT", "Combat", physical),
    spec("ROGUE_SUBTLETY", "Subtlety", physical),
  }),
  group("PRIEST", "Priest", mana, {
    spec("PRIEST_DISCIPLINE", "Discipline", mana), spec("PRIEST_HOLY", "Holy", mana),
    spec("PRIEST_SHADOW", "Shadow", mana),
  }),
  group("DRUID", "Druid", manaWithMight, {
    spec("DRUID_BALANCE", "Balance", mana), spec("DRUID_FERAL_DPS", "Feral Cat", melee),
    spec("DRUID_FERAL_TANK", "Feral Bear / Tank", tank), spec("DRUID_RESTORATION", "Restoration", mana),
  }),
  group("PALADIN", "Paladin", manaWithMight, {
    spec("PALADIN_HOLY", "Holy", mana), spec(PALADIN_PROTECTION, "Protection / Tank", kingsWisdom),
    spec("PALADIN_RET_DPS", "Retribution", manaWithMight),
  }),
  group("HUNTER", "Hunter", manaWithMight, {
    spec("HUNTER_BM", "Beast Mastery", manaWithMight), spec("HUNTER_MM", "Marksmanship", manaWithMight),
    spec("HUNTER_SURV", "Survival · melee", melee), spec("HUNTER_SURV_RANGED", "Survival · ranged / hybrid", manaWithMight),
  }),
  group("MAGE", "Mage", mana, {
    spec("MAGE_ARCANE", "Arcane", mana), spec("MAGE_FIRE", "Fire", mana), spec("MAGE_FROST", "Frost", mana),
  }),
  group("WARLOCK", "Warlock", mana, {
    spec("WARLOCK_AFFLICTION", "Affliction", mana), spec("WARLOCK_DEMONOLOGY", "Demonology", mana),
    spec("WARLOCK_DESTRUCTION", "Destruction", mana),
  }),
  group("SHAMAN", "Shaman", manaWithMight, {
    spec("SHAMAN_ELEMENTAL", "Elemental", mana), spec("SHAMAN_ENH_DPS", "Enhancement", manaWithMight),
    spec("SHAMAN_RESTORATION", "Restoration", mana),
  }),
}

local specKey = {
  WARRIOR = { Arms="WARRIOR_ARMS", Fury="WARRIOR_FURY", Protection="WARRIOR_PROT_TANK" },
  ROGUE = { Assassination="ROGUE_ASSASSINATION", Combat="ROGUE_COMBAT", Subtlety="ROGUE_SUBTLETY" },
  PRIEST = { Discipline="PRIEST_DISCIPLINE", Holy="PRIEST_HOLY", Shadow="PRIEST_SHADOW" },
  DRUID = { Balance="DRUID_BALANCE", Feral="DRUID_FERAL_DPS", Restoration="DRUID_RESTORATION" },
  PALADIN = { Holy="PALADIN_HOLY", Protection=PALADIN_PROTECTION, Retribution="PALADIN_RET_DPS" },
  HUNTER = { ["Beast Mastery"]="HUNTER_BM", Marksmanship="HUNTER_MM", Survival="HUNTER_SURV_RANGED" },
  MAGE = { Arcane="MAGE_ARCANE", Fire="MAGE_FIRE", Frost="MAGE_FROST" },
  WARLOCK = { Affliction="WARLOCK_AFFLICTION", Demonology="WARLOCK_DEMONOLOGY", Destruction="WARLOCK_DESTRUCTION" },
  SHAMAN = { Elemental="SHAMAN_ELEMENTAL", Enhancement="SHAMAN_ENH_DPS", Restoration="SHAMAN_RESTORATION" },
}

function Rules.archetypeOf(row)
  local class, build, role = row.class, row.spec, row.role
  local archetypes=specKey[class]
  if not archetypes then return end
  if class == "HUNTER" and row.meleeSurvival == true then return "HUNTER_SURV" end
  local spec=archetypes[build]
  if spec then
    -- Bear and Cat share the Feral tree, so the Tank role can distinguish them.
    if spec == "DRUID_FERAL_DPS" and role == "Tank" then return "DRUID_FERAL_TANK" end
    return spec
  end
  if role == "Tank" then
    if class == "WARRIOR" then return "WARRIOR_PROT_TANK" end
    if class == "PALADIN" then return PALADIN_PROTECTION end
    if class == "DRUID" then return "DRUID_FERAL_TANK" end
  elseif role == "Healer" then
    if class == "PALADIN" then return "PALADIN_HOLY" end
    if class == "DRUID" then return "DRUID_RESTORATION" end
    if class == "SHAMAN" then return "SHAMAN_RESTORATION" end
  end
  return class
end

function Rules.isFamily(family) return valid[family] == true end
function Rules.isProfile(profile) return profiles[profile] == true end

function Rules.cleanPriority(order)
  local list, seen = {}, {}
  if type(order) == "table" then
    for _, family in ipairs(order) do
      if valid[family] and not seen[family] then
        list[#list+1], seen[family] = family, true
      end
    end
  end
  return list
end

function Rules.defaultPriority(key, profile)
  -- Protection prioritizes Kings only in raids.
  if key==PALADIN_PROTECTION and profile~="Raid" then
    return Rules.cleanPriority(manaWithMight)
  end
  local list = Rules.cleanPriority(defaults[key])
  if profile == "PvP" then
    for index, family in ipairs(list) do
      if family == B.KINGS then
        table.remove(list, index)
        table.insert(list, 1, B.KINGS)
        break
      end
    end
  end
  return list
end

function Rules.priorityForKey(key, profile, priorities)
  local custom = type(priorities) == "table" and priorities[profile]
  -- archetypeOf already chooses the class key when no specialization rule applies.
  if type(custom) == "table" and type(custom[key]) == "table" then
    return Rules.cleanPriority(custom[key]), "custom"
  end
  return Rules.defaultPriority(key, profile), "default"
end

local context
function Rules.setContext(value) context = value end

function Rules.wishlist(row, opts)
  opts = opts or context or {}
  local key = Rules.archetypeOf(row)
  if not key then return {} end
  local profile = opts.profile or (opts.pvp and "PvP") or (opts.party and "Dungeon") or "World"
  return Rules.priorityForKey(key, profile, opts.priorities)
end

-- Default reach is governed by the editable wishlist. All three active blessings may be explicitly
-- assigned to any player class. This also leaves room for off-meta builds and deliberate player pins.
function Rules.canReceive(family, row)
  return valid[family] == true and row and classOf[row.class] ~= nil or false
end

function Rules.filteredWishlist(row, opts)
  local result = Rules.wishlist(row, opts)
  return result
end

function Rules.improvable(family) return family == B.MIGHT or family == B.WISDOM end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Rules = Rules end
return Rules
