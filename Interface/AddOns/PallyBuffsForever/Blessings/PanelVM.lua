local _, ns = ...
local Auras  = require and require("Blessings.Auras")  or (ns and ns.Blessings.Auras)
local Rules  = require and require("Blessings.Rules")  or (ns and ns.Blessings.Rules)
local Solver = require and require("Blessings.Solver") or (ns and ns.Blessings and ns.Blessings.Solver)
local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)

local PanelVM = {}
local B = Rules.BLESSING

PanelVM.BLESSING_META = {
  [B.KINGS]     = { label="Kings",     short="Kings", icon=Flavor.BLESSINGS.KINGS.icon, color={0.66,0.45,0.95} },
  [B.WISDOM]    = { label="Wisdom",    short="Wis",   icon=Flavor.BLESSINGS.WISDOM.icon, color={0.30,0.80,0.85} },
  [B.MIGHT]     = { label="Might",     short="Might", icon=Flavor.BLESSINGS.MIGHT.icon, color={0.90,0.35,0.25} },
}
local COVERAGE_ORDER = { B.WISDOM, B.MIGHT, B.KINGS }
PanelVM.COVERAGE_ORDER = COVERAGE_ORDER
PanelVM.CLASS_LABEL = { [0]="Warrior",[1]="Rogue",[2]="Priest",[3]="Druid",[4]="Paladin",
  [5]="Hunter",[6]="Mage",[7]="Warlock",[8]="Shaman" }
function PanelVM.build(rows, buffState)
  local target = buffState and buffState.target or Solver.compute(rows or {}, buffState and buffState.pins)
  return PanelVM.buildResolved(target, rows, buffState)
end

function PanelVM.buildResolved(target, rows, state)
  target, rows, state = target or {}, rows or {}, state or {}
  local manual = (state.mode or state.blessingMode or "Auto") == "Manual"
  local pins = {}
  for _, pin in ipairs(target.autoPins or {}) do
    pins[pin.player] = { family=pin.family, paladin=pin.paladin, source="Auto" }
  end
  for name, entries in pairs(target.perPlayer or {}) do
    for _, entry in ipairs(entries) do
      if entry.pinned or (manual and entry.via=="single") then
        pins[name] = { family=entry.family, paladin=entry.paladin, source="Manual" }
      end
    end
  end

  local memberByClass, playerCount = {}, 0
  for _, row in ipairs(rows) do
    if not row.bench and row.class ~= "PET" then
      playerCount=playerCount+1
      memberByClass[row.class] = memberByClass[row.class] or {}
      memberByClass[row.class][#memberByClass[row.class] + 1] = row
    end
  end
  local columns = {}
  for _, class in ipairs(Flavor.CLASS_ORDER) do
    local column = { class=class, wire=Flavor.ClassWire(class), icon=Flavor.CLASS_ICONS[class], members={} }
    local members = memberByClass[class] or {}
    table.sort(members, function(a, b) return a.character_name < b.character_name end)
    for _, member in ipairs(members) do
      local pin = pins[member.character_name]
      column.members[#column.members + 1] = {
        name=member.character_name, pin=pin, spec=member.spec, specSource=member.specSource,
        archetype=Rules.archetypeOf(member),
        action=not member.pet and { type="editPin", member=member.character_name } or nil,
      }
    end
    columns[#columns + 1] = column
  end

  local grid = PanelVM.grid(target, rows)
  local ghost = not manual and PanelVM.ghostGrid(rows,state) or {}
  local auraAssignments = state.auras or Auras.assign(rows, state.auraLocks or {})
  local paladins = {}
  for _, name in ipairs(grid.paladins) do
    local cells=grid.cells[name] or {}
    for class,family in pairs(ghost[name] or {}) do
      if not cells[class] then cells[class]={greaters={family},singles={},primary=family,ghost=true} end
    end
    paladins[#paladins + 1] = {
      name=name, displayOnly=true, action=nil,
      auraId=auraAssignments[name], cells=cells,
    }
  end

  local deployed, uncovered = {}, {}
  for _, list in pairs(target.greaters or {}) do
    for _, entry in ipairs(list) do deployed[entry.family] = true end
  end
  for _, list in pairs(target.singles or {}) do
    for _, entry in ipairs(list) do deployed[entry.family] = true end
  end
  for _, entry in ipairs(target.uncovered or {}) do
    uncovered[entry.family]=(uncovered[entry.family] or 0)+1
  end
  local coverage = {}
  for _, family in ipairs(COVERAGE_ORDER) do
    local meta = PanelVM.BLESSING_META[family]
    coverage[#coverage + 1] = {
      family=family, short=meta.short,
      state=uncovered[family] and "red" or (deployed[family] and "green" or "off"),
      missing=uncovered[family],
    }
  end

  return {
    mode=manual and "Manual" or "Auto",
    instruction=manual and "Click a class slot to edit the grid, or a player to set a pin." or "Assignments update automatically. Click a player to set a pin.",
    columns=columns, paladins=paladins, coverage=coverage, playerCount=playerCount,
    pallyPowerStatus=not state.ppSync and "Sync off" or (state.pallyPowerDetected and "Connected" or "Not detected"),
  }
end

local CLASS_RANK = Flavor.CLASS_TO_WIRE

function PanelVM.grid(target, rows)
  local paladinSet, presentClass = {}, {}
  -- Build a player->class lookup from non-bench rows.
  local classOfPlayer = {}
  for _, r in ipairs(rows or {}) do
    if not r.bench then
      presentClass[r.class] = true
      classOfPlayer[r.character_name] = r.class
      if r.class == "PALADIN" then paladinSet[r.character_name] = true end
    end
  end

  -- cells[pal][cls] = { greaters={familyId,...}, singles={familyId,...}, primary=<first greater or nil> }
  local cells = {}

  -- Helper: ensure cell exists with proper shape.
  local function ensureCell(pal, cls)
    cells[pal] = cells[pal] or {}
    if not cells[pal][cls] then
      cells[pal][cls] = { greaters = {}, singles = {} }
    end
    return cells[pal][cls]
  end

  -- Populate greaters from target.greaters.
  for cls, list in pairs(target.greaters or {}) do
    for _, g in ipairs(list) do
      paladinSet[g.paladin] = true
      local cell = ensureCell(g.paladin, cls)
      -- De-duplicate by family.
      local seen = false
      for _, f in ipairs(cell.greaters) do if f == g.family then seen = true; break end end
      if not seen then cell.greaters[#cell.greaters + 1] = g.family end
    end
  end

  -- Populate singles by walking target.singles[player], mapping player->class.
  for playerName, singleList in pairs(target.singles or {}) do
    local cls = classOfPlayer[playerName]
    if cls then
      for _, s in ipairs(singleList) do
        local pal = s.paladin
        if pal then
          paladinSet[pal] = true
          local cell = ensureCell(pal, cls)
          -- Only add to singles if NOT already in greaters for this cell.
          local inGreaters = false
          for _, f in ipairs(cell.greaters) do if f == s.family then inGreaters = true; break end end
          if not inGreaters then
            local seenS = false
            for _, f in ipairs(cell.singles) do if f == s.family then seenS = true; break end end
            if not seenS then cell.singles[#cell.singles + 1] = s.family end
          end
        end
      end
    end
  end

  -- Sort family lists for determinism and set `primary` backward-compat field.
  for _, palCells in pairs(cells) do
    for _, cell in pairs(palCells) do
      table.sort(cell.greaters)
      table.sort(cell.singles)
      cell.primary = cell.greaters[1] or nil
    end
  end

  local paladins = {}
  for pn in pairs(paladinSet) do paladins[#paladins+1] = pn end
  table.sort(paladins)
  local classes = {}
  for cls in pairs(presentClass) do classes[#classes+1] = cls end
  table.sort(classes, function(a, b) return (CLASS_RANK[a] or 99) < (CLASS_RANK[b] or 99) end)
  return { paladins = paladins, classes = classes, cells = cells }
end

-- Project absent classes with a representative DPS build.
local ghostSpec = {
  WARRIOR="Fury", ROGUE="Combat", HUNTER="Marksmanship", DRUID="Balance",
  PALADIN="Retribution", PRIEST="Shadow", MAGE="Frost", WARLOCK="Affliction", SHAMAN="Enhancement",
}

function PanelVM.ghostGrid(rows, state)
  rows = rows or {}

  local present = {}
  for _, r in ipairs(rows) do
    if not r.bench then present[r.class] = true end
  end

  -- Real rows + one synthetic member per absent class.
  local synth = {}
  for _, r in ipairs(rows) do synth[#synth + 1] = r end
  local ghostClasses = {}
  for _, cls in ipairs(Flavor.CLASS_ORDER) do
    if not present[cls] then
      synth[#synth + 1] = {
        character_name = "(ghost-" .. cls .. ")",
        class = cls, spec = ghostSpec[cls], role = "DPS",
      }
      ghostClasses[cls] = true
    end
  end
  if not next(ghostClasses) then return {} end

  local ok, target = pcall(Solver.compute, synth, {},state)
  if not ok or type(target) ~= "table" then return {} end

  local ghost = {}
  for cls in pairs(ghostClasses) do
    for _, g in ipairs((target.perPlayer or {})["(ghost-"..cls..")"] or {}) do
      if g.paladin then
        ghost[g.paladin] = ghost[g.paladin] or {}
        if ghost[g.paladin][cls] == nil then ghost[g.paladin][cls] = g.family end
      end
    end
  end
  return ghost
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.PanelVM = PanelVM end
return PanelVM
