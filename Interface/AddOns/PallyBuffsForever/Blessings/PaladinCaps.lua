local _, ns = ...
local Flavor = require and require('Flavor') or (ns and ns.Blessings.Flavor)

local PaladinCaps = {}
local familyId = { WISDOM = 0, MIGHT = 1, KINGS = 4 }
-- Forever has no Improved Might or Wisdom talents. Ignore legacy talent IDs.
function PaladinCaps.derive(snapshot)
  snapshot = snapshot or {}
  local self = {
    impMight = false, impWisdom = false,
    capsSource = snapshot.known and 'spellbook' or (snapshot.talents and 'inspected' or nil),
  }
  if not snapshot.known then return self end

  self.capsKnown = true
  self.normalKnown, self.greaterKnown, self.auraKnown = {}, {}, {}
  for family, id in pairs(familyId) do
    local ranks = Flavor.BLESSINGS[family]
    self.normalKnown[id] = snapshot.known(ranks.normal_ids)
    self.greaterKnown[id] = snapshot.known(ranks.greater_ids)
  end
  local normalKings, greaterKings = self.normalKnown[familyId.KINGS], self.greaterKnown[familyId.KINGS]
  if normalKings or greaterKings then self.canKings = true
  elseif normalKings == false and greaterKings == false then self.canKings = false end
  self.rfKnown = snapshot.known(Flavor.RF.spell_ids)
  for _, aura in ipairs(Flavor.AURAS) do
    self.auraKnown[aura.id] = snapshot.known(aura.spell_ids or { aura.spell_id })
  end
  return self
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.PaladinCaps = PaladinCaps end
return PaladinCaps
