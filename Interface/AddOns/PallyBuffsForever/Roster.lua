local _, ns = ...
local Flavor = require and require('Flavor') or (ns and ns.Blessings.Flavor)
local SpecDetect = require and require('SpecDetect') or (ns and ns.Blessings.SpecDetect)

local Roster = {}

function Roster.defaultApi(globals)
  local g = globals or _G
  local plain = SpecDetect.plain
  return {
    isInRaid = function() return g.IsInRaid and plain(g, g.IsInRaid()) == true end,
    isInGroup = function() return g.IsInGroup and plain(g, g.IsInGroup()) == true end,
    groupCount = function() return g.GetNumGroupMembers and plain(g, g.GetNumGroupMembers()) or 0 end,
    unitExists = function(unit) return g.UnitExists and plain(g, g.UnitExists(unit)) == true end,
    unitName = function(unit) return SpecDetect.unitName(g, unit) end,
    unitClass = function(unit)
      if not g.UnitClass then return end
      local localized, class = g.UnitClass(unit)
      return plain(g, localized), plain(g, class)
    end,
    unitRole = function(unit) return g.UnitGroupRolesAssigned and plain(g, g.UnitGroupRolesAssigned(unit)) end,
    unitConnected = function(unit) return not g.UnitIsConnected or plain(g, g.UnitIsConnected(unit)) == true end,
    unitDead = function(unit) return g.UnitIsDeadOrGhost and plain(g, g.UnitIsDeadOrGhost(unit)) == true or false end,
    unitVisible = function(unit) return not g.UnitIsVisible or plain(g, g.UnitIsVisible(unit)) == true end,
    unitLevel = function(unit) return g.UnitLevel and plain(g, g.UnitLevel(unit)) end,
    unitGUID = function(unit) return g.UnitGUID and plain(g, g.UnitGUID(unit)) end,
    isPlayer = function(unit) return unit == 'player' or (g.UnitIsUnit and plain(g, g.UnitIsUnit(unit, 'player')) == true) end,
    raidInfo = function(index)
      if not g.GetRaidRosterInfo then return end
      local name, rank, subgroup, level, _, class, _, online, dead, raidRole, _, combatRole = g.GetRaidRosterInfo(index)
      return plain(g, name), plain(g, class), plain(g, subgroup), plain(g, level), plain(g, online), plain(g, dead),
        plain(g, combatRole), plain(g, rank), plain(g, raidRole)
    end,
  }
end

local roles = { TANK = 'Tank', HEALER = 'Healer', DAMAGER = 'DPS' }

local function playerTokens(api)
  local tokens = {}
  if api.isInRaid() then
    for i = 1, api.groupCount() do tokens[#tokens+1] = 'raid' .. i end
  else
    tokens[1] = 'player'
    if api.isInGroup() then
      for i = 1, api.groupCount()-1 do tokens[#tokens+1] = 'party' .. i end
    end
  end
  return tokens
end

function Roster.unitForGUID(globals, guid)
  if type(guid) ~= 'string' or guid == '' then return end
  local api = Roster.defaultApi(globals)
  for _, unit in ipairs(playerTokens(api)) do
    if api.unitGUID(unit) == guid then return unit end
  end
end

local detectionFields = {
  'spec', 'specSource', 'meleeSurvival', 'capsKnown', 'capsSource', 'normalKnown', 'greaterKnown',
  'canKings', 'impWisdom', 'impMight', 'wisdomRank', 'mightRank', 'auraKnown', 'rfKnown',
}

function Roster.rows(api)
  api = api or Roster.defaultApi()
  local rows = {}
  for _, unit in ipairs(playerTokens(api)) do
    local raidIndex = tonumber(unit:match('^raid(%d+)$'))
    local raidName, raidClass, subgroup, raidLevel, raidConnected, raidDead, raidCombatRole, raidRank, raidRole
    if raidIndex and api.raidInfo then
      raidName, raidClass, subgroup, raidLevel, raidConnected, raidDead, raidCombatRole, raidRank, raidRole = api.raidInfo(raidIndex)
    elseif raidIndex and api.raidGroup then subgroup = api.raidGroup(raidIndex) end
    local exists = api.unitExists(unit)
    local name = (exists and api.unitName(unit)) or raidName
    local _, tokenClass = api.unitClass(unit)
    local class = tokenClass or raidClass
    if name and class and Flavor.ClassWire(class) and class ~= 'PET' then
      local guid = exists and api.unitGUID and api.unitGUID(unit)
      local detected = exists and api.capsOf and api.capsOf(unit) or nil
      if detected and ((detected.guid and guid and detected.guid ~= guid) or (detected.class and detected.class ~= class)) then
        detected = nil
      end
      local assigned = raidRole == 'MAINTANK' and 'Tank' or (exists and roles[api.unitRole(unit)]) or roles[raidCombatRole]
      local row = {
        character_name = name,
        class = class,
        unit = unit,
        guid = guid,
        isPlayer = (api.isPlayer and api.isPlayer(unit)) or unit == 'player',
        group_number = subgroup or 1,
        connected = (exists and api.unitConnected(unit) == true) or (not exists and raidConnected == true),
        dead = (exists and api.unitDead(unit) == true) or (not exists and raidDead == true),
        visible = exists and api.unitVisible(unit) == true,
        level = (exists and api.unitLevel(unit)) or raidLevel,
        role = assigned or (detected and detected.role) or 'DPS',
        assignedRole=assigned, detection=detected,
        roleSource = assigned and 'assigned' or (detected and detected.role and detected.specSource) or 'fallback',
        raidRank = raidRank,
        bench = false,
        priority = false,
      }
      if detected then
        for _, field in ipairs(detectionFields) do row[field] = detected[field] end
      end
      if row.spec == nil and exists and api.specOf then row.spec = api.specOf(unit) end
      rows[#rows+1] = row
    end
  end
  table.sort(rows, function(a, b) return a.character_name < b.character_name end)
  return rows
end

-- Check the existing unit tokens without building or sorting another roster.
-- Fall back to rows() for incomplete rosters and every identity transition.
function Roster.unchanged(api, rows, detailed)
  local raid=api.isInRaid()
  if #rows~=math.max(1,api.groupCount()) then return false end
  for _,row in ipairs(rows) do
    local unit=row.unit
    if not unit or raid~=(unit:sub(1,4)=="raid") or not row.guid or row.timersLost
      or api.unitGUID(unit)~=row.guid or api.unitConnected(unit)~=row.connected
      or api.unitDead(unit)~=row.dead or api.unitVisible(unit)~=row.visible then return false end
    if detailed then
      local _,class=api.unitClass(unit)
      if api.unitName(unit)~=row.character_name or class~=row.class or api.unitLevel(unit)~=row.level
        or api.capsOf(unit)~=row.detection then return false end
      local role=roles[api.unitRole(unit)]
      if raid then
        local _,_,subgroup,_,_,_,combatRole,rank,raidRole=api.raidInfo(tonumber(unit:sub(5)))
        if (subgroup or 1)~=row.group_number or rank~=row.raidRank then return false end
        role=raidRole=="MAINTANK" and "Tank" or role or roles[combatRole]
      end
      if role~=row.assignedRole then return false end
    end
  end
  return true
end

-- Forever removed player buffs from hunter and warlock pets (the class-9 slot
-- in PallyPower's Forever integration is Shaman).
function Roster.pets() return {} end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Roster = Roster end
return Roster
