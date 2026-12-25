local _, ns = ...
local Plan = {}

local function dep(name)
  return require and require("Blessings." .. name) or (ns and ns.Blessings and ns.Blessings[name])
end
local Rules, Solver, Overrides = dep("Rules"), dep("Solver"), dep("Overrides")

local function instanceKind()
  if not _G.IsInInstance then return end
  local _, kind = _G.IsInInstance()
  return kind
end

function Plan.isPvpZone()
  local zone = instanceKind()
  return zone == "arena" or zone == "pvp"
end

function Plan.pvpActive(cfg)
  return (not cfg or cfg.pvp_autoswap ~= false) and Plan.isPvpZone()
end

function Plan.isPartyZone()
  return instanceKind() == "party"
end

function Plan.profile(cfg, opts)
  cfg, opts = cfg or {}, opts or {}
  if Rules.isProfile(opts.profile) then return opts.profile end
  if Rules.isProfile(cfg.profile) then return cfg.profile end
  local zone = instanceKind()
  if opts.pvp == true or (opts.pvp == nil and cfg.pvp_autoswap ~= false and (zone == "arena" or zone == "pvp")) then
    return "PvP"
  end
  if zone == "raid" or (_G.IsInRaid and _G.IsInRaid()) then return "Raid" end
  if zone == "party" then return "Dungeon" end
  return "World"
end

function Plan.resolve(cfg, rows, opts)
  cfg, opts = cfg or {}, opts or {}
  local profile = Plan.profile(cfg, opts)
  local pins = Overrides.toSolverPins(cfg)
  local target
  if cfg.blessingMode == "Manual" then
    target = Solver.computeManual(rows, cfg.blessingManual, pins)
  else
    target = Solver.compute(rows, pins, { profile=profile, priorities=cfg.priorities, viewer=opts.viewer, partners=opts.partners })
  end
  target.profile = profile
  return target
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Plan = Plan end
return Plan
