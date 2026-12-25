local _, ns = ...
local Overrides = {}

-- Per-character pins in PallyBuffsForeverDB.
-- store[charName] = { family = <blessingId>, paladin = <name or nil> }

function Overrides.get(config)
  config = config or {}
  config.blessingOverrides = config.blessingOverrides or {}
  return config.blessingOverrides
end

-- toSolverPins: a shallow copy of the store in the shape Solver.compute expects.
-- Skips entries that are not valid pin tables (guards against corrupted SavedVariables).
function Overrides.toSolverPins(config)
  local out = {}
  for name, pin in pairs(Overrides.get(config)) do
    if type(pin) == "table" and pin.family ~= nil then
      out[name] = { family = pin.family, paladin = pin.paladin }
    end
  end
  return out
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Overrides = Overrides end
return Overrides
