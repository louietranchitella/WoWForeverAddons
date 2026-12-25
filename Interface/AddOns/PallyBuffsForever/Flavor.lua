local _, ns = ...

local Flavor = {
  INTERFACE = 16001,
  NORMAL_DURATION = 60 * 60,
  GREATER_DURATION = 60 * 60,
  NORMAL_REFRESH = 10 * 60,
  GREATER_REFRESH = 10 * 60,
  RF_REFRESH = 7 * 60,
  SYMBOL_OF_KINGS = 21177,
}

Flavor.CLASS_ORDER = {
  "WARRIOR", "ROGUE", "PRIEST", "DRUID", "PALADIN",
  "HUNTER", "MAGE", "WARLOCK", "SHAMAN",
}

Flavor.CLASS_TO_WIRE = {}
Flavor.WIRE_TO_CLASS = Flavor.CLASS_ORDER
for wire, class in ipairs(Flavor.CLASS_ORDER) do
  Flavor.CLASS_TO_WIRE[class] = wire
end

Flavor.CLASS_ICONS = {
  WARRIOR = "Interface\\Icons\\ClassIcon_Warrior",
  ROGUE = "Interface\\Icons\\ClassIcon_Rogue",
  PRIEST = "Interface\\Icons\\ClassIcon_Priest",
  DRUID = "Interface\\Icons\\ClassIcon_Druid",
  PALADIN = "Interface\\Icons\\ClassIcon_Paladin",
  HUNTER = "Interface\\Icons\\ClassIcon_Hunter",
  MAGE = "Interface\\Icons\\ClassIcon_Mage",
  WARLOCK = "Interface\\Icons\\ClassIcon_Warlock",
  SHAMAN = "Interface\\Icons\\ClassIcon_Shaman",
}

Flavor.FAMILY_ORDER = {
  "WISDOM", "MIGHT", "KINGS",
}

Flavor.COVERAGE_ORDER = {
  "KINGS", "WISDOM", "MIGHT",
}

Flavor.BLESSINGS = {
  WISDOM = {
    wire = 1,
    name = "Blessing of Wisdom",
    greater_name = "Greater Blessing of Wisdom",
    normal_ids = { 25290, 19854, 19853, 19852, 19850, 19742 },
    greater_ids = { 25918, 25894 },
    icon = "Interface\\Icons\\Spell_Holy_SealOfWisdom",
    greater_icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom",
  },
  MIGHT = {
    wire = 2,
    name = "Blessing of Might",
    greater_name = "Greater Blessing of Might",
    normal_ids = { 25291, 19838, 19837, 19836, 19835, 19834, 19740 },
    greater_ids = { 25916, 25782 },
    icon = "Interface\\Icons\\Spell_Holy_FistOfJustice",
    greater_icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
  },
  KINGS = {
    wire = 3,
    name = "Blessing of Kings",
    greater_name = "Greater Blessing of Kings",
    normal_ids = { 20217 },
    greater_ids = { 25898 },
    icon = "Interface\\Icons\\Spell_Magic_MageArmor",
    greater_icon = "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings",
  },
}

Flavor.FAMILY_KEY = { [0] = "WISDOM", [1] = "MIGHT", [4] = "KINGS" }

Flavor.AURAS = {
  { id = 1, name = "Devotion Aura", spell_id = 465, spell_ids = {10293,10292,1032,10291,643,10290,465},
    icon = "Interface\\Icons\\Spell_Holy_DevotionAura" },
  { id = 2, name = "Retribution Aura", spell_id = 7294, spell_ids = {10301,10300,10299,10298,7294},
    icon = "Interface\\Icons\\Spell_Holy_AuraOfLight" },
  { id = 3, name = "Concentration Aura", spell_id = 19746, spell_ids = {19746},
    icon = "Interface\\Icons\\Spell_Holy_MindSooth" },
  { id = 4, name = "Shadow Resistance Aura", spell_id = 19876, spell_ids = {19896,19895,19876},
    icon = "Interface\\Icons\\Spell_Shadow_SealOfKings" },
  { id = 5, name = "Frost Resistance Aura", spell_id = 19888, spell_ids = {19898,19897,19888},
    icon = "Interface\\Icons\\Spell_Frost_WizardMark" },
  { id = 6, name = "Fire Resistance Aura", spell_id = 19891, spell_ids = {19900,19899,19891},
    icon = "Interface\\Icons\\Spell_Fire_SealOfFire" },
}

Flavor.RF = {
  name = "Righteous Fury",
  spell_ids = { 25780 },
  icon = "Interface\\Icons\\Spell_Holy_SealOfFury",
}

local spellIndex = {}
for _, family in ipairs(Flavor.FAMILY_ORDER) do
  local blessing = Flavor.BLESSINGS[family]
  for _, spellID in ipairs(blessing.normal_ids) do
    spellIndex[spellID] = { family = family, greater = false }
  end
  for _, spellID in ipairs(blessing.greater_ids) do
    spellIndex[spellID] = { family = family, greater = true }
  end
end

function Flavor.Spell(spellID)
  return spellIndex[tonumber(spellID)]
end

function Flavor.Blessing(family)
  local key = type(family) == "string" and family:upper() or Flavor.FAMILY_KEY[family]
  return Flavor.BLESSINGS[key]
end

function Flavor.ClassWire(class)
  return Flavor.CLASS_TO_WIRE[type(class) == "string" and class:upper() or class]
end

if type(ns) == "table" then
  ns.Blessings = ns.Blessings or {}
  ns.Blessings.Flavor = Flavor
end

return Flavor
