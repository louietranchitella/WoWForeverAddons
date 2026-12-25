local _, ns = ...

local SecureCast = {}
SecureCast.__index = SecureCast

local PROTECTED = { "type", "macrotext", "type1", "macrotext1", "type2", "macrotext2", "unit" }

local function defaultCombat()
  return _G.InCombatLockdown and _G.InCombatLockdown() or false
end

function SecureCast.new(options)
  options = options or {}
  local create = options.createFrame or _G.CreateFrame
  assert(create, "SecureCast requires CreateFrame")
  local self = setmetatable({
    _inCombat=options.inCombat or defaultCombat,
    _pending=nil, _state="unavailable", _armed=false, _live=options.live, _validate=options.validate,
  }, SecureCast)
  local template = self._live and "InsecureActionButtonTemplate" or "SecureActionButtonTemplate"
  if options.backdrop then template=template..",BackdropTemplate" end
  if options.secureHover and self._live then template=template..",SecureFrameTemplate" end
  self.btn = create("Button", options.name, options.parent or _G.UIParent, template)
  self.btn:EnableMouse(true)
  if self._live then
    self.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    self.btn:SetScript("PreClick", function(button, mouse)
      if self._inCombat() then return end
      local index = mouse=="RightButton" and 2 or 1
      local action
      if options.pickAction then action=options.pickAction(index)
      else
        action=self._choices and self._choices[index]
        if action and self._validate and not self._validate(action) then action=nil end
      end
      self._lastCast = action
      button:SetAttribute("useOnKeyDown",false)
      button:SetAttribute("type"..index, action and "spell" or nil)
      button:SetAttribute("spell"..index, action and action.spell or nil)
      button:SetAttribute("unit"..index, action and action.unit or nil)
      if action and options.onAttempt then options.onAttempt(action) end
    end)
    self.btn:SetScript("PostClick", function(button, mouse)
      local action = self._lastCast
      self._lastCast = nil
      if self._inCombat() then return end
      local index = mouse=="RightButton" and 2 or 1
      button:SetAttribute("type"..index,nil)
      button:SetAttribute("spell"..index,nil)
      button:SetAttribute("unit"..index,nil)
      if action and options.onCast then options.onCast(action) end
    end)
    return self
  end
  self.btn:RegisterForClicks("AnyUp", "AnyDown")
  if self.btn.RegisterEvent then self.btn:RegisterEvent("PLAYER_REGEN_ENABLED") end
  if self.btn.SetScript then
    self.btn:SetScript("OnEvent", function(_, event)
      if event == "PLAYER_REGEN_ENABLED" then self:FlushDeferred() end
    end)
  end
  return self
end

local GROUP_CAST_CLICK = [[
  local index = button == "RightButton" and 2 or 1
  if not self:GetAttribute("pbf-group-cast-" .. index) then return end
  local header = self:GetFrameRef("pbf-roster-" .. index)
  local member = header and header:GetFrameRef("child1")
  local other = header and header:GetFrameRef("child2")
  if other and other:GetAttribute("unit") then return false end
  local unit = member and member:GetAttribute("unit")
  if not unit or not UnitExists(unit) or not PlayerCanAssist(unit) or UnitIsDead(unit) or UnitIsGhost(unit) then
    return false
  end
  self:SetAttribute("unit" .. index, unit)
]]

-- Share the same name-bound targeting for Buff All and individual rows.
-- A secure header follows the named member when party or raid slots move.
function SecureCast.CombatRoster(create,button,index)
  if index==1 then _G.SecureHandlerWrapScript(button,"OnClick",button,GROUP_CAST_CLICK) end
  local header=create("Frame",nil,_G.UIParent,"SecureGroupHeaderTemplate")
  header:SetAttribute("template","SecureFrameTemplate")
  header:SetAttribute("templateType","Frame")
  header:SetAttribute("showParty",true)
  header:SetAttribute("showRaid",true)
  header:SetAttribute("nameList","")
  _G.SecureHandlerSetFrameRef(button,"pbf-roster-"..index,header)
  header:Show()
  return header
end

function SecureCast:SetActions(left, right)
  if self._inCombat() then self._choices=nil; self._armed=false; return self:MarkStale() end
  self._choices = { left, right }
  self._armed = left ~= nil or right ~= nil
  self._state = self._armed and "healthy" or "unavailable"
  return self._armed
end

function SecureCast:_clearAttributes()
  for _, key in ipairs(PROTECTED) do self.btn:SetAttribute(key, nil) end
end

function SecureCast:_apply(operation)
  self:_clearAttributes()
  if operation.kind == "macros" then
    self.btn:SetAttribute("type1", "macro")
    self.btn:SetAttribute("macrotext1", operation.left)
    self.btn:SetAttribute("type2", "macro")
    self.btn:SetAttribute("macrotext2", operation.right or operation.left)
    self.btn:SetAttribute("unit", operation.target)
    self._armed, self._state = true, "healthy"
    self._applied={left=operation.left,right=operation.right or operation.left,target=operation.target}
  elseif operation.kind=="macro" then
    self.btn:SetAttribute("type","macro"); self.btn:SetAttribute("macrotext",operation.macro)
    self.btn:SetAttribute("unit",operation.target)
    self._armed,self._state=true,"healthy"
    self._applied={macro=operation.macro,target=operation.target}
  else
    self._armed, self._state, self._reason = false, "unavailable", operation.reason
    self._applied=nil
  end
end

function SecureCast:SetMacro(macro,target)
  local operation={kind="macro",macro=macro,target=target}
  if self._inCombat() then
    local applied=self._applied
    if applied and applied.macro==macro and applied.target==target then
      self._pending=nil; self._state="healthy"; return true
    end
    self._pending=operation; self:MarkStale(); return false
  end
  self._pending=nil; self:_apply(operation); return true
end

function SecureCast:SetMacros(left, right, target)
  local operation = { kind="macros", left=left, right=right, target=target }
  if self._inCombat() then
    local applied=self._applied
    if applied and applied.left==left and applied.right==(right or left) and applied.target==target then
      self._pending=nil; self._state="healthy"; return true
    end
    self._pending = operation
    self:MarkStale()
    return false
  end
  self._pending = nil
  self:_apply(operation)
  return true
end

function SecureCast:Clear(reason)
  local operation = { kind="clear", reason=reason or "unavailable" }
  if self._inCombat() then
    if not self._armed then self._pending=nil; self._state="unavailable"; self._reason=reason; return true end
    self._pending = operation
    self:MarkStale()
    return false
  end
  self._pending = nil
  self:_apply(operation)
  return true
end

function SecureCast:MarkStale()
  self._state = "combat-stale"
  return self._state
end

function SecureCast:FlushDeferred()
  if self._inCombat() or not self._pending then return false end
  local operation = self._pending
  self._pending = nil
  self:_apply(operation)
  return true
end

function SecureCast:State() return self._state end
function SecureCast:Reason() return self._reason end
function SecureCast:IsArmed() return self._armed end
function SecureCast:Button() return self.btn end

function SecureCast.ShouldDebounce(armed, lastAt, now)
  if not armed or not lastAt or not now then return false end
  return now - lastAt < 2
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.SecureCast = SecureCast end
return SecureCast
