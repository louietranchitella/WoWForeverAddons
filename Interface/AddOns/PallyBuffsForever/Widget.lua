local addon, ns = ...
local SecureCast = require and require("SecureCast") or (ns and ns.Blessings.SecureCast)
local WidgetVM = require and require("Blessings.WidgetVM") or (ns and ns.Blessings.WidgetVM)
local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)
local ClassFlyout = require and require("ClassFlyout") or (ns and ns.Blessings.ClassFlyout)
local Casting = require and require("Casting") or (ns and ns.Blessings.Casting)
local LiveAuras = require and require("Blessings.LiveAuras") or (ns and ns.Blessings.LiveAuras)

local setText = WidgetVM.setText
local Widget = {}
Widget.__index = Widget

Widget.CELL_SIZE = 26
Widget.GAP = -1
Widget.PADDING = 0
Widget.SCALES = { 0.75, 0.85, 1.0, 1.15, 1.25 }
Widget.BASE_SCALE = 1.15
Widget.MENU = { "Settings", "Lock widget", "Orientation", "Scale" }

local MEDIA = "Interface\\AddOns\\" .. (ns and addon or "PallyBuffsForever") .. "\\Media\\"
local FONT = "Interface\\AddOns\\Details\\fonts\\Expressway.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local CLASS_ATLAS = "Interface\\TargetingFrame\\UI-Classes-Circles"
local ACCENT = {0.25,0.60,0.98}
local classCue = { [0]=19742,[1]=19740,[4]=20217 }
-- Forever uses the Classic reference spell for its shared cooldown.
local FOREVER_GCD_SPELL = 29515

local function readable(value)
  if not _G.issecretvalue or not _G.issecretvalue(value) then return value end
end

-- The sweep follows the player's shared timer. It never confirms a queued cast.
local function applyBuffAllGCD(tile)
  local cooldown=tile.cooldown
  local api=_G.C_Spell
  local info=api and api.GetSpellCooldown and readable(api.GetSpellCooldown(FOREVER_GCD_SPELL))
  if info and readable(info.isActive)~=false then
    local start,duration,rate=readable(info.startTime),readable(info.duration),readable(info.modRate) or 1
    if type(start)=="number" and type(duration)=="number" and type(rate)=="number" and start>0 and duration>0 and rate>0
        and start+duration/rate>_G.GetTime() then
      if tile.gcdStart~=start or tile.gcdDuration~=duration or tile.gcdRate~=rate then
        cooldown:SetCooldown(start,duration,rate)
        tile.gcdStart,tile.gcdDuration,tile.gcdRate=start,duration,rate
      end
      tile.gcdPending=nil
      return true
    end
    if readable(info.isActive)==true and api.GetSpellCooldownDuration and cooldown.SetCooldownFromDurationObject then
      local durationObject=readable(api.GetSpellCooldownDuration(FOREVER_GCD_SPELL))
      if durationObject and pcall(cooldown.SetCooldownFromDurationObject,cooldown,durationObject) then
        tile.gcdStart,tile.gcdPending=nil,nil
        return true
      end
    end
  end
  return false
end

-- Cast success can precede the cooldown update. Coalesce same-frame spells.
function Widget:_queueGCDRefresh()
  local tile,timer=self.buffAll,self.options.timer
  if not self.shown or tile.gcdPending or not (timer and timer.After) then return end
  tile.gcdPending=true
  timer.After(0,function()
    if not tile.gcdPending then return end
    tile.gcdPending=nil
    if self.shown then applyBuffAllGCD(tile) end
  end)
end

local function spellTexture(id, fallback)
  local api=_G.C_Spell
  return (id and api and api.GetSpellTexture and api.GetSpellTexture(id)) or fallback
end

function Widget.TimerState(remaining, isGreater, refreshAt)
  remaining=tonumber(remaining) or 0
  if remaining<=240 then return "c0392b" end
  refreshAt=refreshAt or (isGreater and Flavor.GREATER_REFRESH or Flavor.NORMAL_REFRESH)
  if remaining<=refreshAt then return "ffc000" end
  if not isGreater then return "40ff40" end
  if remaining<900 then return "40ff40" end
  return "a335ee"
end

local function updateTimer(font,remaining,isGreater,refreshAt,flashing)
  local visible=remaining and remaining>0 and remaining<math.huge
  local color=visible and Widget.TimerState(remaining,isGreater,refreshAt) or nil
  if WidgetVM.paintTimer(font,remaining,color) then
    if visible then font:Show() else font:Hide() end
  end
  if flashing and visible and remaining<=120 then
    flashing[#flashing+1]=font
    font.pbfFlashing=true
  elseif font.pbfFlashing then
    font:SetAlpha(1)
    font.pbfFlashing=nil
  end
end

function Widget.Layout(vm, orientation, previous)
  vm = vm or {}
  local roster=vm.cells or {}
  local vertical=orientation=="Vertical"
  -- Positions depend on orientation and count. Class order and timer
  -- data can change independently, so rebind every slot on reuse.
  if previous and previous.vertical==vertical and #previous.cells==#roster then
    for i,cell in ipairs(roster) do
      local slot=previous.cells[i]
      slot.class,slot.source=cell.class,cell
    end
    return previous
  end
  local controls = {
    {kind="buffAll",x=0,y=0,width=51,height=51},
    {kind="aura",x=50,y=0,width=26,height=26},
    {kind="rf",x=50,y=-25,width=26,height=26},
    {kind="whisper",x=0,y=14,width=51,height=14},
  }
  if vertical then
    controls[2].x,controls[2].y=0,-50
    controls[3].x,controls[3].y=25,-50
  end
  local cells = {}
  for index,cell in ipairs(roster) do
    local major=75+math.floor((index-1)/2)*25
    local minor=((index-1)%2)*25
    cells[index]={class=cell.class,x=vertical and minor or major,y=vertical and -major or -minor,source=cell}
  end
  local longSide=76+math.ceil(#roster/2)*25
  return {cellSize=26,gap=-1,padding=0,controls=controls,cells=cells,vertical=vertical,
    width=vertical and 51 or longSide,height=vertical and longSide or 51,
    dotX=vertical and 0 or 50.5,dotY=vertical and -50.5 or 0}
end

function Widget.new(options, settings)
  options, settings = options or {}, settings or {}
  local self = setmetatable({
    options=options, shown=false, locked=settings.locked or false,
    orientation=settings.orientation or "Horizontal", scale=settings.scale or 1,
    visibleElapsed=0, hiddenElapsed=0, cellFrames={}, recent={}, flyoutCache={}, flashing={},
  }, Widget)
  if not options.virtual then
    self:_build()
    self:SetWhisperOnHover(settings.whisperOnHover~=false)
  end
  if not options.virtual or options.timer then self:_startHiddenHeartbeat(options.timer or _G.C_Timer) end
  self:Refresh()
  return self
end

function Widget:_startHiddenHeartbeat(timer)
  if not timer or not timer.NewTicker then return false end
  self.heartbeatTicker=timer.NewTicker(5,function()
    if not self.shown and self.options.onHeartbeat then self.options.onHeartbeat() end
  end)
  return true
end

function Widget:_inCombat()
  return self.options.inCombat and self.options.inCombat() or false
end

local function thinBorder(frame,r,g,b,a,fill)
  frame:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
  frame:SetBackdropColor(0,0,0,fill or 0)
  frame:SetBackdropBorderColor(r,g,b,a)
end

local function text(frame,size,justify)
  local label=frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
  local ok,loaded=pcall(label.SetFont,label,FONT,size,"OUTLINE")
  if not ok or loaded==false then label:SetFont(_G.STANDARD_TEXT_FONT,size,"OUTLINE") end
  label:SetJustifyH(justify)
  return label
end

local function cropped(texture,icon)
  texture:SetTexture(icon)
  texture:SetTexCoord(0.08,0.92,0.08,0.92)
end

local function setRangeTint(tile,outOfRange)
  local shade=outOfRange and 0.3 or 1
  tile.icon:SetVertexColor(1,shade,shade)
end

local function setClassIcon(texture,class)
  local atlas="classicon-"..class:lower()
  if _G.C_Texture and _G.C_Texture.GetAtlasInfo and _G.C_Texture.GetAtlasInfo(atlas) then
    texture:SetTexCoord(0,1,0,1)
    texture:SetAtlas(atlas,false)
    return
  end
  local coord=_G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[class]
  if coord then
    local x,y=(coord[2]-coord[1])*0.14,(coord[4]-coord[3])*0.14
    texture:SetTexture(CLASS_ATLAS)
    texture:SetTexCoord(coord[1]+x,coord[2]-x,coord[3]+y,coord[4]-y)
  else cropped(texture,Flavor.CLASS_ICONS[class]) end
end

local function castKey(action) return tostring(action.spell)..":"..tostring(action.label) end

function Widget:_secure(name, width, height, secureHover, onAttempt, pickAction)
  local sc = SecureCast.new({ name=name, parent=self.frame, createFrame=self.options.createFrame, inCombat=self.options.inCombat,
    live=self.options.live, backdrop=true, secureHover=secureHover, onAttempt=onAttempt, pickAction=pickAction, validate=function(action)
      local now=_G.GetTime and _G.GetTime() or 0
      local prior=self.recent[castKey(action)]
      return not (prior and prior>now) and (not self.options.validateCast or self.options.validateCast(action))
    end,
    onCast=not pickAction and function(action)
      local now=_G.GetTime and _G.GetTime() or 0
      self.recent[castKey(action)]=now+1.5
      self.visibleElapsed=0.48
    end })
  local button=sc:Button(); button:SetSize(width,height)
  thinBorder(button,0,0,0,1)
  local icon=button:CreateTexture(nil,"ARTWORK")
  icon:SetPoint("TOPLEFT",button,"TOPLEFT",1,-1)
  icon:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",-1,1)
  icon:SetTexCoord(0,1,0,1)
  local tile={secure=sc,button=button,icon=icon}
  button:SetScript("OnEnter",function()
    if tile.flyout and (tile.flyout.frame:GetAttribute("pbf-count") or 0)>0 then return end
    if self.options.tooltipsEnabled and not self.options.tooltipsEnabled() then return end
    local tooltip = _G.GameTooltip
    if not tooltip then return end
    tooltip:SetOwner(button,"ANCHOR_RIGHT")
    tooltip:SetText(tile.title or tile.statusText or "Pally Buffs Forever")
    if tile.statusText and tile.title then tooltip:AddLine(tile.statusText,0.85,0.87,0.89,true) end
    if tile.rangeText then tooltip:AddLine(tile.rangeText,0.85,0.87,0.89,true) end
    if not self:_inCombat() then
      for i=1,2 do
        local choice = tile.choices and tile.choices[i]
        if type(choice)=="table" and _G.C_Spell then
          local spell = _G.C_Spell.GetSpellName(choice.spell) or "Blessing"
          tooltip:AddLine((i==1 and "Left-click  " or "Right-click  ")..spell..(choice.label and ("  ·  "..choice.label) or ""),1,1,1,true)
        end
      end
    end
    tooltip:Show()
  end)
  button:SetScript("OnLeave",function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  return tile
end

local function setHoverHighlight(button, area)
  local highlight=button:CreateTexture(nil,"HIGHLIGHT")
  highlight:SetAllPoints(area)
  highlight:SetColorTexture(1,1,1,0.3)
  button:SetHighlightTexture(highlight)
  highlight:SetBlendMode("ADD")
end

local function setBuffAllHover(button, icon)
  button:SetScript("OnEnter",nil)
  button:SetScript("OnLeave",nil)
  setHoverHighlight(button,icon)
end

local function dimmer(tile)
  local shade=tile.button:CreateTexture(nil,"OVERLAY")
  shade:SetAllPoints(tile.button)
  shade:SetColorTexture(0,0,0,0.55)
  shade:Hide()
  tile.dimmer=shade
end

local function actionButton(create,parent,labelText,tooltipText,onClick,tooltipsEnabled)
  local button=create("Button",nil,parent,"BackdropTemplate")
  button:SetFrameLevel(parent:GetFrameLevel()+3)
  button:EnableMouse(true)
  button:RegisterForClicks("LeftButtonUp")
  thinBorder(button,0.28,0.58,1,1,0.55)
  setHoverHighlight(button,button)
  local label=text(button,8,"CENTER")
  button.caption=label
  label:SetTextColor(unpack(ACCENT)); label:SetText(labelText); label:SetWordWrap(false)
  label:SetPoint("CENTER",button,"CENTER",0,0)
  local hovered=false
  local function paint(pressed)
    if hovered then
      button:SetBackdropColor(0.08,0.25,0.49,pressed and 0.61 or 0.93)
      button:SetBackdropBorderColor(0.56,0.83,1,1)
      label:SetTextColor(0.92,0.97,1)
    else
      button:SetBackdropColor(0,0,0,0.55)
      button:SetBackdropBorderColor(0.28,0.58,1,1)
      label:SetTextColor(unpack(ACCENT))
    end
  end
  button:SetScript("OnClick",onClick)
  button:SetScript("OnMouseDown",function(_,mouse) if mouse=="LeftButton" then paint(true) end end)
  button:SetScript("OnMouseUp",function() paint(false) end)
  button:SetScript("OnEnter",function(owner)
    hovered=true; paint(false)
    if _G.GameTooltip and (not tooltipsEnabled or tooltipsEnabled()) then
      _G.GameTooltip:SetOwner(owner,"ANCHOR_TOP"); _G.GameTooltip:SetText(tooltipText); _G.GameTooltip:Show()
    end
  end)
  button:SetScript("OnLeave",function(owner)
    hovered=false; paint(false)
    if _G.GameTooltip and _G.GameTooltip:IsOwned(owner) then _G.GameTooltip:Hide() end
  end)
  return button
end

function Widget:_build()
  local create = self.options.createFrame or _G.CreateFrame
  local parent=self.options.parent or _G.UIParent
  self.frame = create("Frame", "PallyBuffsForeverWidget", parent, "BackdropTemplate")
  if self.frame.SetClampedToScreen then self.frame:SetClampedToScreen(true) end
  if self.frame.SetClampRectInsets then self.frame:SetClampRectInsets(0,0,14,0) end
  local position=self.options.position
  if type(position)=="table" and position.point then self.frame:SetPoint(position.point,parent,position.relativePoint or position.point,position.x or 0,position.y or 0)
  else self.frame:SetPoint("CENTER",parent,"CENTER",300,0) end
  -- Native panels such as the map are MEDIUM. Keep the widget in the HUD layer and
  -- avoid raising it when clicked, including when its secure class buttons are active.
  self.frame:SetFrameStrata("LOW")
  thinBorder(self.frame,0,0,0,0.9)
  self.frame:SetBackdropColor(0.10,0.10,0.11,0.25)
  if self.frame.SetMovable then self.frame:SetMovable(true); self.frame:EnableMouse(true); self.frame:RegisterForDrag("LeftButton") end
  if self.frame.SetScript then
    self.frame:SetScript("OnDragStart", function(frame) if not self.locked and not self:_inCombat() then frame:StartMoving() end end)
    self.frame:SetScript("OnDragStop", function(frame)
      frame:StopMovingOrSizing()
      if self.options.onConfigChange and frame.GetPoint then
        local point,_,relativePoint,x,y=frame:GetPoint(1); self.options.onConfigChange("position",{point=point,relativePoint=relativePoint,x=x,y=y})
      end
    end)
    self.frame:SetScript("OnUpdate", function(_, elapsed) self:Tick(elapsed) end)
  end
  -- Keep the reveal area measurable while the button itself is hidden.
  -- This frame never intercepts a click meant for another part of the UI.
  self.whisperZone=create("Frame",nil,self.frame)
  self.whisperZone:EnableMouse(false)
  self.whisper=actionButton(create,self.frame,"Whisper","Whisper assignments to Paladins outside the shared PBF plan",function()
    if self.options.onWhisper then self.options.onWhisper() end
  end,self.options.tooltipsEnabled)
  local buffAll=self:_secure("PallyBuffsForeverBuffAll",51,51,false,
    function(action) self:_trackBuffAllCast(action,false) end,
    function(index) return self:_pickBuffAllClick(index==2) end)
  self.buffAll=buffAll
  buffAll.recent={}
  local main=buffAll.button
  setBuffAllHover(main,buffAll.icon)
  local textLayer=main
  dimmer(buffAll)
  if self.options.live then
    local cooldown=create("Cooldown",nil,main,"CooldownFrameTemplate")
    cooldown:SetAllPoints(buffAll.icon)
    cooldown:SetFrameLevel(main:GetFrameLevel()+1)
    cooldown:EnableMouse(false)
    cooldown:SetDrawSwipe(true)
    cooldown:SetDrawEdge(true)
    cooldown:SetDrawBling(false)
    cooldown:SetHideCountdownNumbers(true)
    buffAll.cooldown=cooldown
    textLayer=create("Frame",nil,main)
    textLayer:SetAllPoints(main)
    textLayer:SetFrameLevel(cooldown:GetFrameLevel()+1)
    textLayer:EnableMouse(false)
    main:RegisterUnitEvent("UNIT_SPELLCAST_SENT","player")
    main:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
    main:RegisterUnitEvent("UNIT_SPELLCAST_FAILED","player")
    main:RegisterUnitEvent("UNIT_SPELLCAST_FAILED_QUIET","player")
    main:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED","player")
    main:RegisterUnitEvent("UNIT_AURA","player")
    main:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    main:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
    main:RegisterEvent("PLAYER_DEAD")
    main:SetScript("OnEvent",function(_,event,unit,...)
      if event=="SPELL_UPDATE_COOLDOWN" or event=="ACTIONBAR_UPDATE_COOLDOWN" then
        if self.shown then applyBuffAllGCD(buffAll) end
      elseif event=="UNIT_AURA" then
        if unit=="player" then self:_refreshCombatFury(false) end
      elseif event=="PLAYER_DEAD" then
        buffAll.castAttempt,buffAll.sentCast=nil,nil
        if self:_inCombat() and self.rf.combatState then
          self.rf.combatState={expires=0}
          self:_paintCombatFury(_G.GetTime())
        end
      else self:_buffAllCastEvent(event,unit,...) end
    end)
  end
  buffAll.label=text(textLayer,9,"CENTER")
  buffAll.label:SetPoint("CENTER",main,"CENTER",0,0); setText(buffAll.label,"Buff All")
  buffAll.label:SetTextColor(unpack(ACCENT))
  buffAll.timer=text(textLayer,13,"CENTER")
  buffAll.timer:SetPoint("TOP",main,"TOP",0,-2); buffAll.timer:Hide()
  buffAll.stale=textLayer:CreateTexture(nil,"OVERLAY")
  buffAll.stale:SetPoint("TOPLEFT",main,"TOPLEFT",4,-4); buffAll.stale:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",-4,4)
  buffAll.stale:SetTexture(MEDIA.."RedX.tga"); buffAll.stale:Hide()
  if not self.options.live and self.buffAll.button.SetScript then self.buffAll.button:SetScript("PostClick",function()
    if self.currentBuffKey and self.buffAll.secure:IsArmed() then
      local now=_G.GetTime and _G.GetTime() or 0; self.recent[self.currentBuffKey]=now+2
    end
  end) end
  self.aura = self:_secure("PallyBuffsForeverAura", 26, 26)
  self.rf = self:_secure("PallyBuffsForeverRF", 26, 26)
  setHoverHighlight(self.aura.button,self.aura.icon)
  setHoverHighlight(self.rf.button,self.rf.icon)
  dimmer(self.aura); dimmer(self.rf)
  self.rf.title = "Righteous Fury"
  if self.options.live and _G.SecureHandlerSetFrameRef and _G.SecureHandlerWrapScript then
    self.flyoutState=create("Frame",nil,self.frame,"SecureFrameTemplate")
  end
  for _, class in ipairs(Flavor.CLASS_ORDER) do self:_ensureCell(class) end
  self.dot=create("Button",nil,self.frame)
  self.dot:SetSize(13,13); self.dot:SetFrameLevel(self.frame:GetFrameLevel()+10)
  self.dot.texture=self.dot:CreateTexture(nil,"ARTWORK"); self.dot.texture:SetAllPoints()
  self.dot.texture:SetTexture(MEDIA.."DotCircle.tga")
  if self.dot.RegisterForClicks then self.dot:RegisterForClicks("RightButtonUp") end
  if self.dot.RegisterForDrag then self.dot:RegisterForDrag("LeftButton") end
  self.dot:SetScript("OnDragStart",function() if not self.locked and not self:_inCombat() then self.frame:StartMoving() end end)
  self.dot:SetScript("OnDragStop",function()
    self.frame:StopMovingOrSizing()
    if self.options.onConfigChange and self.frame.GetPoint then
      local point,_,relativePoint,x,y=self.frame:GetPoint(1); self.options.onConfigChange("position",{point=point,relativePoint=relativePoint,x=x,y=y})
    end
  end)
  self.dot:SetScript("OnClick",function(_,button) if button=="RightButton" and self.options.onMenu then self.options.onMenu(self.dot) end end)
  self.frame:Hide()
end

function Widget:_position(layout)
  if self:_inCombat() then self.structurePending=true; return false end
  if not self.structurePending and self.width==layout.width and self.height==layout.height
      and self.dotX==layout.dotX and self.appliedScale==self.scale then return true end
  self.width,self.height,self.dotX,self.appliedScale=layout.width,layout.height,layout.dotX,self.scale
  self.frame:SetSize(layout.width, layout.height); self.frame:SetScale(self.scale*Widget.BASE_SCALE)
  local controls={whisper=self.whisper,buffAll=self.buffAll.button,aura=self.aura.button,rf=self.rf.button}
  for _,geometry in ipairs(layout.controls) do
    local control=controls[geometry.kind]
    control:ClearAllPoints()
    control:SetPoint("TOPLEFT",self.frame,"TOPLEFT",geometry.x,geometry.y)
    control:SetSize(geometry.width,geometry.height)
    if geometry.kind=="whisper" then
      self.whisperZone:ClearAllPoints()
      self.whisperZone:SetPoint("TOPLEFT",self.frame,"TOPLEFT",geometry.x,geometry.y)
      self.whisperZone:SetSize(geometry.width,geometry.y+1)
    end
  end
  self.dot:ClearAllPoints(); self.dot:SetPoint("CENTER",self.frame,"TOPLEFT",layout.dotX,layout.dotY)
  self.structurePending=false
  return true
end

function Widget:_ensureCell(class)
  if self.cellFrames[class] then return self.cellFrames[class] end
  if self:_inCombat() then self.structurePending=true; return nil end
  local tile = self:_secure("PallyBuffsForever" .. class, 26, 26,self.flyoutState~=nil,function(action)
    if action.bgClass then self:_trackBuffAllCast(action,false) end
  end)
  tile.title = (_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[class]) or class
  local shade=tile.button:CreateTexture(nil,"ARTWORK",nil,2)
  shade:SetPoint("TOPLEFT",tile.button,"TOPLEFT",1,-1); shade:SetPoint("BOTTOMRIGHT",tile.button,"BOTTOMRIGHT",-1,1)
  shade:SetColorTexture(0,0,0,0.3)
  tile.greater=text(tile.button,9,"LEFT")
  tile.greater:SetPoint("BOTTOMLEFT",tile.button,"BOTTOMLEFT",1,1)
  tile.single=text(tile.button,9,"RIGHT")
  tile.single:SetPoint("TOPRIGHT",tile.button,"TOPRIGHT",-1,-1)
  tile.badge=text(tile.button,9,"RIGHT")
  tile.badge:SetPoint("TOPRIGHT",tile.button,"TOPRIGHT",-1,-1)
  tile.badge:SetTextColor(unpack(ACCENT))
  if self.flyoutState then
    ClassFlyout.Attach(self.options.createFrame or _G.CreateFrame,tile,self.flyoutState,tile.title,Widget.TimerState)
  end
  self.cellFrames[class] = tile
  return tile
end

function Widget:_arm(tile, left, right, target, visualState)
  tile.choices=tile.choices or {}
  tile.choices[1],tile.choices[2]=left,right
  if self.options.live then tile.secure:SetActions(left,right)
  elseif left and (not right or right==left) then tile.secure:SetMacro(left,target)
  elseif left then tile.secure:SetMacros(left,right,target)
  else tile.secure:Clear("unreachable") end
  local state=tile.secure:State()
  if state=="combat-stale" then tile.statusText="Timers use the last confirmed buffs. Casting updates after combat."
  elseif visualState=="healthy" then tile.statusText="Fully buffed."
  elseif visualState=="unknown" then tile.statusText="Some buff data is unavailable."
  elseif visualState=="unavailable" then tile.statusText="No eligible target in casting range."
  else tile.statusText=nil end
end

local function headKey(entry,target)
  return WidgetVM.castKey(entry,target) or (tostring(entry and entry.kind)..":"..tostring(entry and entry.auraId or ""))
end

function Widget:_trackBuffAllCast(action,inCombat)
  if action then self.buffAll.castAttempt={action=action,at=_G.GetTime(),combat=inCombat} end
end

function Widget:_paintCombatFury(now)
  local rf, buffAll=self.rf,self.buffAll
  local state=rf.combatState
  if not state then return end
  local remaining=state.expires and state.expires-now
  local refreshed=remaining==nil or remaining>Flavor.RF_REFRESH
  rf.dimmer:SetShown(refreshed)
  if remaining==nil then rf.statusText="Righteous Fury cast."
  elseif refreshed then rf.statusText="Righteous Fury is active."
  else rf.statusText="Righteous Fury needs a refresh." end
  local prepared=buffAll.combatChoices and buffAll.combatChoices[1]
  if prepared and prepared.selfKind=="rf" then
    setText(buffAll.label,refreshed and "RF\nCast" or "Buff All")
    buffAll.stale:SetShown(refreshed)
    buffAll.statusText=refreshed and "Righteous Fury refreshed. Buff All updates after combat."
      or "Click to cast Righteous Fury."
    updateTimer(buffAll.timer)
  end
end

function Widget:_refreshCombatFury(cast)
  if not self:_inCombat() or not (self.viewModel and self.viewModel.showRF) then return end
  local rf,now=self.rf,_G.GetTime()
  local expires=LiveAuras.combatFuryExpiration(_G)
  if cast and (not expires or expires<=now+Flavor.RF_REFRESH) then
    -- The client can send cast success before publishing the new aura instance.
    local state={castAt=now}
    rf.combatState=state
    local timer=self.options.timer
    if timer and timer.After then
      timer.After(0.25,function()
        if rf.combatState==state then self:_refreshCombatFury(false) end
      end)
    end
  elseif expires~=nil then
    local prior=rf.combatState
    if prior and prior.castAt and now-prior.castAt<0.25 and expires<=now+Flavor.RF_REFRESH then return end
    rf.combatState={expires=expires}
  end
  self:_paintCombatFury(now)
end

local function confirmedCastTarget(action,target)
  if action.selfKind then return true end
  target=readable(target)
  if type(target)~="string" or target=="" then return end
  local name=action.label:lower()
  target=target:lower()
  if name:gsub("%s+","-")==target:gsub("%s+","-") then return true end
  return (action.unit=="player" and target=="player") or name:match("^[^-]+")==target
end

function Widget:_buffAllCastEvent(event,unit,...)
  if unit~="player" then return end
  local tile=self.buffAll
  local now=_G.GetTime()
  if event=="UNIT_SPELLCAST_SENT" then
    local target,castGUID,spellID=...
    local attempt=tile.castAttempt
    local guid,spell=readable(castGUID),readable(spellID)
    if attempt and guid and spell==attempt.action.spell and now-attempt.at<=5 then
      attempt.targetConfirmed=confirmedCastTarget(attempt.action,target)
      if attempt.targetConfirmed~=false then
        attempt.guid,attempt.at=guid,now
        tile.sentCast=attempt
      end
      tile.castAttempt=nil
    end
    return
  end
  local cast=tile.sentCast
  local castGUID,spellID=...
  local matched=cast and readable(castGUID)==cast.guid and now-cast.at<=5
  if event~="UNIT_SPELLCAST_SUCCEEDED" then
    if matched then tile.sentCast=nil end
    return
  end
  if readable(spellID)==Flavor.RF.spell_ids[1] or (matched and cast.action.spell==Flavor.RF.spell_ids[1]) then
    self:_refreshCombatFury(true)
  end
  if not matched then
    self:_queueGCDRefresh()
    return
  end
  tile.sentCast=nil
  -- When the BG hides the target, only advance the local click pass. The
  -- sent spell and matching success GUID still have to identify this cast.
  if not cast.combat and (cast.targetConfirmed or (cast.action.bgClass and cast.targetConfirmed==nil)) then
    local action=cast.action
    if action.bgClass and self.options.onBattlegroundCast then self.options.onBattlegroundCast(action) end
    tile.recent[castKey(action)]=now+1.5
    if action.queueKey then tile.recent[action.queueKey]=now+1.5 end
    self.visibleElapsed=0.48
  end
  if not applyBuffAllGCD(tile) then
    -- Keep the short confirmation exclusive to a matched widget cast.
    tile.gcdStart=nil
    tile.cooldown:SetCooldown(_G.GetTime(),0.45)
    self:_queueGCDRefresh()
  end
  if cast.combat and self:_inCombat() then
    updateTimer(tile.timer)
    tile.stale:Show()
    if cast.action.spell~=Flavor.RF.spell_ids[1] then tile.statusText="Buff All will update after combat." end
  end
end

function Widget:_prepareCombatBuffAll()
  if not _G.RegisterStateDriver then return end
  local tile=self.buffAll
  local button=tile.combatButton
  if not button then
    -- A secure overlay keeps the combat cast independent of the main button's
    -- click-time validation and temporary spell attributes.
    local main=tile.button
    local create=self.options.createFrame or _G.CreateFrame
    button=create("Button",nil,main,"SecureActionButtonTemplate")
    button:SetAllPoints(main)
    button:SetFrameLevel(main:GetFrameLevel()+3)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:SetAttribute("useOnKeyDown",false)
    setBuffAllHover(button,tile.icon)
    button:SetScript("PreClick",function(_,mouse)
      local choice=tile.combatChoices[mouse=="RightButton" and 2 or 1]
      self:_trackBuffAllCast(choice,true)
    end)
    if _G.SecureHandlerWrapScript and _G.SecureHandlerSetFrameRef then
      tile.combatRoster={SecureCast.CombatRoster(create,button,1),SecureCast.CombatRoster(create,button,2)}
    end
    button:Hide()
    _G.RegisterStateDriver(button,"visibility","[combat] show; hide")
    tile.combatButton=button
  end
  local choices=tile.choices
  if not choices[1] or choices[1].coverageBy or choices[1].campSwap or choices[1].split then
    -- Range may change after the pull, when the protected button can no longer be armed.
    local entry,left=self:_pickBuffAll(self.viewModel,false,false,true)
    local right=left and self.options.resolveBuffAllMacro(entry,true,nil,true)
    choices={left,right}
  end
  tile.combatChoices={}
  for index=1,2 do
    local choice=choices[index]
    -- Both mouse buttons must avoid actions that require a live check.
    if choice and (choice.bgClass or choice.campSwap or choice.split) then choice=nil end
    local roster=tile.combatRoster and tile.combatRoster[index]
    local name=roster and Casting.CombatRosterName(_G,choice)
    local macro=choice and (choice.unit=="player" or not roster) and Casting.CombatMacro(_G,choice) or nil
    if roster and roster:GetAttribute("nameList")~=(name or "") then roster:SetAttribute("nameList",name or "") end
    button:SetAttribute("pbf-group-cast-"..index,name and true or nil)
    button:SetAttribute("type"..index,name and "spell" or (macro and "macro" or nil))
    button:SetAttribute("spell"..index,name and choice.spell or nil)
    button:SetAttribute("macrotext"..index,macro)
    button:SetAttribute("unit"..index,nil)
    if name or macro then tile.combatChoices[index]=choice end
  end
end

function Widget:_paintCombatRange()
  local tile=self.buffAll
  local prepared=tile.combatChoices and tile.combatChoices[1]
  if not prepared then return end
  local inRange=Casting.PreparedRange(_G,prepared)
  if inRange==true or inRange==false then setRangeTint(tile,not inRange) end
  if inRange==false then tile.rangeText="Target out of range."
  elseif inRange==nil then tile.rangeText="Target range is unavailable."
  else tile.rangeText=nil end
end

function Widget:UpdateCombatAura()
  if not (self.frame and self.options.live and self.viewModel) then return end
  local active,id=LiveAuras.playerAuraForm(_G)
  if active==nil then return end
  local recommended=self.viewModel.recommendedAura
  self.aura.dimmer:SetShown(not recommended or (active and id==recommended.id))
  local tile=self.buffAll
  local prepared=tile.combatChoices and tile.combatChoices[1]
  if not (prepared and prepared.selfKind=="aura") then return end
  local alreadyOn=active and id==prepared.auraId
  tile.stale:SetShown(alreadyOn)
  tile.statusText=alreadyOn and "This aura is already active. Buff All updates after combat."
    or "Click to cast the prepared aura."
end

local function markQueueKey(action,entry,key)
  if type(action)=="table" and (entry.kind~="greater" or action.greater) then action.queueKey=key end
end

function Widget:_pickBuffAll(vm,normalOnly,forClick,prepare)
  local now=_G.GetTime and _G.GetTime() or 0
  local recent=self.options.live and self.buffAll.recent or self.recent
  local function canSelect(action)
    local previous=recent[castKey(action)]
    return not (previous and previous>now)
      and (not forClick or not self.options.validateCast or self.options.validateCast(action))
  end
  for _,entry in ipairs(vm.buffAll or {}) do
    local action,target
    if self.options.resolveBuffAllMacro then
      action,target=self.options.resolveBuffAllMacro(entry,normalOnly,self.options.live and canSelect or nil,prepare)
    end
    local key=headKey(entry,target)
    if action and not (recent[key] and recent[key]>now) then
      markQueueKey(action,entry,key)
      return entry,action,target,key,true
    end
  end
  if forClick then return end
  local entry=(vm.buffAll or {})[1]
  if entry then return entry,nil,nil,headKey(entry),false end
end

function Widget:_pickBuffAllClick(normalOnly)
  local pending=self.buffAll.sentCast
  if pending and not pending.combat and _G.GetTime()-pending.at<=5 then return end
  if self.viewModel then
    local _,action=self:_pickBuffAll(self.viewModel,normalOnly,true)
    return action
  end
end

-- No aura reads, targeting changes or re-arming while locked down. Always
-- subtract from the original scan, even if frames or combat events are delayed.
function Widget:PaintCountdown(now,live)
  local vm=self.viewModel
  if not vm or not vm.scannedAt then return end
  for i=#self.flashing,1,-1 do self.flashing[i]=nil end
  local elapsed=math.max(0,now-vm.scannedAt)
  local main=self.buffAll
  local prepared=main.combatChoices and main.combatChoices[1]
  if live then prepared=main.choices[1] end
  local left=prepared and prepared.family and prepared.remaining
  for _,cell in ipairs(vm.cells) do
    local tile=self.cellFrames[cell.class]
    if tile then
      local greater,single=WidgetVM.classTimers(cell)
      updateTimer(tile.greater,greater and greater-elapsed,true,nil,self.flashing)
      updateTimer(tile.single,single and single-elapsed,false,nil,self.flashing)
      if tile.flyout then ClassFlyout.Countdown(tile.flyout,elapsed) end
    end
  end
  if live and main.timerRemaining then
    updateTimer(main.timer,main.timerRemaining-elapsed,main.timerGreater,main.timerRefresh)
  elseif prepared and prepared.family then
    local member=vm.byName[prepared.label]
    if main.stale:IsShown() or not member or member.timersLost then left=nil end
    updateTimer(main.timer,left and left-elapsed,prepared.greater)
  end
end

local function missingText(gap)
  local blessing=Flavor.Blessing(gap.family)
  local spell=blessing and blessing.name:gsub("^Blessing of ","") or "blessing"
  return gap.name.." needs "..spell..(gap.owner and " ("..gap.owner..")." or " (unassigned).")
end

function Widget:_render(vm, layout)
  local inCombat = self:_inCombat()
  if inCombat then
    self.structurePending=true
    if self.options.live then
      for _, tile in pairs(self.cellFrames) do
        setText(tile.badge,"")
        self:_arm(tile)
        if tile.flyout then ClassFlyout.SetCombat(tile.flyout,true) end
      end
      updateTimer(self.buffAll.timer)
      local buffAll=self.buffAll
      if buffAll.idleVerified then
        setText(buffAll.label,"Last\nSeen")
      elseif vm.unknown and not vm.waiting and not vm.missing and (not vm.buffAll[1] or vm.buffAll[1].optional) then
        setText(buffAll.label,"In\nCombat")
      end
      self:PaintCountdown(_G.GetTime())
      if buffAll.stale:IsShown() then buffAll.statusText="Buff All will update after combat."
      elseif buffAll.combatChoices and next(buffAll.combatChoices) then
        buffAll.statusText="Click to cast the prepared buff. Buff All updates after combat."
      else buffAll.statusText="Buff All updates after combat." end
      for _,tile in ipairs({self.aura,self.rf}) do self:_arm(tile) end
      self:_refreshCombatFury(false)
      self:_paintCombatRange()
      self:UpdateCombatAura()
      return
    end
  else
    self:_position(layout)
  end
  for i=#self.flashing,1,-1 do self.flashing[i]=nil end
  local active = {}
  local memberRows=not inCombat and self.options.memberRows and self.options.memberRows(self.flyoutCache) or {}
  for _, cell in ipairs(layout.cells) do
    local tile = self:_ensureCell(cell.class)
    active[cell.class]=true
    if tile and not inCombat then
      tile.button:Show()
      if tile.x~=cell.x or tile.y~=cell.y then
        tile.button:ClearAllPoints()
        tile.button:SetPoint("TOPLEFT",self.frame,"TOPLEFT",cell.x,cell.y)
        tile.x,tile.y=cell.x,cell.y
      end
    end
    if tile then
      if tile.flyout then
        ClassFlyout.SetCombat(tile.flyout,false)
        ClassFlyout.Refresh(tile.flyout,memberRows[cell.class])
      end
      setClassIcon(tile.icon,cell.class)
      local greater,single=cell.source.greaterRemaining,cell.source.singleRemaining
      updateTimer(tile.greater,greater,true,nil,self.flashing)
      updateTimer(tile.single,single,false,nil,self.flashing)
      local corner=greater and greater>0 and "TOPRIGHT" or "BOTTOMLEFT"
      if tile.corner~=corner then
        tile.single:ClearAllPoints()
        local offset=corner=="TOPRIGHT" and -1 or 1
        tile.single:SetPoint(corner,tile.button,corner,offset,offset)
        tile.corner=corner
      end
      setText(tile.badge,not vm.bgRestricted and cell.source.unknown and not (single and single>0) and "?" or "")
      local left,right,target,visualState
      if self.options.resolveCellMacros then left,right,target,visualState=self.options.resolveCellMacros(cell.source) end
      self:_arm(tile,left,right,target,visualState)
      local good=(cell.source.count or 0)==0
      if good and cell.source.missing then tile.statusText=missingText(cell.source.missing) end
      tile.icon:SetAlpha(good and 0.4 or 1)
      tile.icon:SetDesaturated(good)
    end
  end
  if inCombat then
    for class,tile in pairs(self.cellFrames) do
      if not active[class] then self:_arm(tile,nil,nil,nil,"unavailable") end
    end
  else
    for class,tile in pairs(self.cellFrames) do
      if not active[class] then
        tile.button:Hide(); self:_arm(tile)
        if tile.flyout then ClassFlyout.Refresh(tile.flyout) end
      end
    end
  end
  local head,macro,target,key,reachable=self:_pickBuffAll(vm)
  local active=head and not head.optional
  local rfRemaining=vm.rf and vm.rf.remaining
  self.buffAll.timerRemaining,self.buffAll.timerRefresh=nil,nil
  if active and head.kind=="rf" then
    self.buffAll.timerRemaining,self.buffAll.timerGreater,self.buffAll.timerRefresh=rfRemaining,true,Flavor.RF_REFRESH
    updateTimer(self.buffAll.timer,rfRemaining,true,Flavor.RF_REFRESH)
  elseif active and head.family~=nil then
    local remaining,isGreater=head.remaining,head.kind=="greater"
    if type(macro)=="table" then remaining,isGreater=macro.remaining,macro.greater end
    self.buffAll.timerRemaining,self.buffAll.timerGreater=remaining,isGreater
    updateTimer(self.buffAll.timer,remaining,isGreater)
  else
    updateTimer(self.buffAll.timer)
  end
  local icon
  if active then
    if head.kind=="aura" then
      local aura=Flavor.AURAS[head.auraId]
      if aura then icon=spellTexture(aura.spell_id,aura.icon) end
    elseif head.kind=="rf" then icon=spellTexture(25780,Flavor.RF.icon)
    else
      local blessing=Flavor.Blessing(head.family)
      if blessing then icon=spellTexture(classCue[head.family],blessing.icon) end
    end
  end
  if icon then cropped(self.buffAll.icon,icon)
  else self.buffAll.icon:SetTexture(MEDIA.."HomieRaidsLogo.tga"); self.buffAll.icon:SetTexCoord(0,1,0,1) end
  setRangeTint(self.buffAll,active and not reachable)
  self.buffAll.rangeText=nil
  self.buffAll.idleVerified=not active and not vm.bgHidden and not vm.unknown and not vm.missing
  setText(self.buffAll.label,active and "Buff All" or vm.bgHidden and "" or vm.missing and "Missing\nBuffs"
    or vm.unknown and "Unknown" or "Fully\nBuffed")
  self.buffAll.dimmer:SetShown(not active)
  self.buffAll.stale:Hide()
  self.currentBuffKey=key
  local right=macro
  if self.options.live and head and reachable then
    right=self.options.resolveBuffAllMacro(head,true)
    markQueueKey(right,head,key)
  end
  self:_arm(self.buffAll, reachable and macro or nil, reachable and right or nil, target,head and not reachable and "unavailable" or (not head and "healthy" or nil))
  if vm.missing and not active then
    local lines={}
    for i=1,math.min(#vm.missing,4) do lines[i]=missingText(vm.missing[i]) end
    if #vm.missing>4 then lines[#lines+1]=(#vm.missing-4).." more missing." end
    if vm.unknown then lines[#lines+1]="Some players could not be checked." end
    self.buffAll.statusText=table.concat(lines,"\n")
  elseif vm.unknown and not active then
    self.buffAll.statusText="Some blessings cannot be checked. Timers show the last confirmed expirations."
  elseif vm.bgHidden and (reachable or not head) then
    self.buffAll.statusText="WoW hides some buff details. Use the class flyout to rebuff a player."
  end
  if self.options.live then self:_prepareCombatBuffAll() end
  local aura=Flavor.AURAS[vm.manualAuraId or (vm.recommendedAura and vm.recommendedAura.id)]
  local auraIcon=aura or (vm.aura and Flavor.AURAS[vm.aura.id]) or Flavor.AURAS[1]
  cropped(self.aura.icon,spellTexture(auraIcon.spell_id,auraIcon.icon))
  cropped(self.rf.icon,spellTexture(25780,Flavor.RF.icon))
  self.aura.dimmer:SetShown(not aura or (vm.aura~=nil and vm.aura.id==aura.id))
  self.rf.dimmer:SetShown(not vm.showRF or rfRemaining==nil or rfRemaining>Flavor.RF_REFRESH)
  self.rf.combatState=nil
  local auraMacro = aura and "/cast " .. aura.name or nil
  local rfMacro = "/cast " .. Flavor.RF.name
  if self.options.live then
    auraMacro=self.options.resolveSelf("aura",aura and aura.id)
    rfMacro=self.options.resolveSelf("rf")
    self.aura.title=aura and aura.name or "Paladin aura"
  end
  self:_arm(self.aura, auraMacro, auraMacro, "player")
  if vm.manualAuraId then self.aura.statusText="Aura status hidden. Click to toggle this aura." end
  self:_arm(self.rf, rfMacro, rfMacro, "player")
  if self.dot.texture.SetVertexColor then
    if self.locked then self.dot.texture:SetVertexColor(1,0.22,0.22,1)
    else self.dot.texture:SetVertexColor(0.20,1,0.35,1) end
  end
end

function Widget:Refresh()
  if self.buffAll and self.buffAll.recent then
    local now=_G.GetTime()
    for key,expires in pairs(self.buffAll.recent) do if expires<=now then self.buffAll.recent[key]=nil end end
    for key,expires in pairs(self.recent) do if expires<=now then self.recent[key]=nil end end
  end
  local vm = self.options.viewModel and self.options.viewModel() or {cells={},buffAll={}}
  self.viewModel = vm; self.layout = Widget.Layout(vm, self.orientation, self.layout)
  if self.frame then
    if self.visibilityPending and not self:_inCombat() then
      if self.shown then self.frame:Show() else self.frame:Hide() end
      self.visibilityPending=false
    end
    if self.positionResetPending and not self:_inCombat() then
      self.frame:ClearAllPoints()
      self.frame:SetPoint("CENTER",self.options.parent or _G.UIParent,"CENTER",300,0)
      self.positionResetPending=false
    end
    self:_render(vm, self.layout)
  end
  return self.layout
end

function Widget:SetWhisperOnHover(enabled)
  self.whisperOnHover=enabled
  self.hoverElapsed,self.whisperGrace=0,0
  if self.whisper then self.whisper:SetShown(not enabled) end
end

-- The frame covers the secure tiles. Check its bounds without replacing
-- their mouse handlers. The reveal area overlaps the top edge by one pixel.
function Widget:_updateWhisper(elapsed)
  self.hoverElapsed=self.hoverElapsed+elapsed
  if self.hoverElapsed<0.05 then return end
  local button=self.whisper
  local shown=button:IsShown()
  if readable(self.frame:IsMouseOver()) or readable(self.whisperZone:IsMouseOver()) then
    self.whisperGrace=0.15
    if not shown then button:Show() end
  elseif shown then
    self.whisperGrace=self.whisperGrace-self.hoverElapsed
    if self.whisperGrace<=0 then button:Hide() end
  end
  self.hoverElapsed=0
end

function Widget:Tick(elapsed)
  elapsed = tonumber(elapsed) or 0
  if self.shown then
    if self.whisperOnHover and self.whisper then self:_updateWhisper(elapsed) end
    -- Only class timers in their final two minutes animate between paints.
    local flashing=self.flashing
    if #flashing>0 then
      local pulse=0.775+0.225*math.sin((_G.GetTime and _G.GetTime() or 0)*4)
      for i=1,#flashing do flashing[i]:SetAlpha(pulse) end
    end
    self.visibleElapsed = self.visibleElapsed + elapsed
    if self.visibleElapsed >= 0.5 then
      self.visibleElapsed = self.visibleElapsed % 0.5
      if self.options.live and self:_inCombat() then
        local now=_G.GetTime and _G.GetTime() or 0
        self:PaintCountdown(now)
        self:_paintCombatFury(now)
        self:_paintCombatRange()
      end
      if self.options.onHeartbeat then self.options.onHeartbeat("visible") else self:Refresh() end
    end
  else
    self.hiddenElapsed = self.hiddenElapsed + elapsed
    if self.hiddenElapsed >= 5 then self.hiddenElapsed = self.hiddenElapsed % 5; if self.options.onHeartbeat then self.options.onHeartbeat() end end
  end
end

function Widget:Show()
  self.shown=true
  if self.frame and not self:_inCombat() then self.frame:Show() else self.visibilityPending=true end
  if self.buffAll and self.buffAll.cooldown then applyBuffAllGCD(self.buffAll) end
  self:Refresh()
  return true
end
function Widget:Hide()
  self.shown=false
  if self.frame and not self:_inCombat() then self.frame:Hide() else self.visibilityPending=true end
  return false
end
function Widget:Toggle() if self.shown then return self:Hide() end return self:Show() end
function Widget:IsShown() return self.shown end
function Widget:SetLocked(value) self.locked=value and true or false; if self.options.onConfigChange then self.options.onConfigChange("locked",self.locked) end; self:Refresh(); return self.locked end
function Widget:SetOrientation(value) self.orientation=value == "Vertical" and "Vertical" or "Horizontal"; if self.options.onConfigChange then self.options.onConfigChange("orientation",self.orientation) end; self:Refresh(); return self.orientation end
function Widget.NearestScale(value)
  value=tonumber(value) or 1; local chosen=Widget.SCALES[1]
  for _, candidate in ipairs(Widget.SCALES) do if math.abs(candidate-value) < math.abs(chosen-value) then chosen=candidate end end
  return chosen
end

function Widget:SetScale(value)
  local chosen=Widget.NearestScale(value)
  self.scale=chosen; if self.options.onConfigChange then self.options.onConfigChange("scale",chosen) end
  if self.frame and not self:_inCombat() then self.frame:SetScale(chosen*Widget.BASE_SCALE) else self.structurePending=true end
  return chosen
end
function Widget:ResetPosition()
  if self.frame and not self:_inCombat() then self.frame:ClearAllPoints(); self.frame:SetPoint("CENTER",self.options.parent or _G.UIParent,"CENTER",300,0)
  else self.positionResetPending=true; self.structurePending=true end
  if self.options.onConfigChange then self.options.onConfigChange("position",nil) end
  return true
end
function Widget:Shutdown()
  if self.heartbeatTicker and self.heartbeatTicker.Cancel then self.heartbeatTicker:Cancel() end
  self.heartbeatTicker=nil
  return self:Hide()
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Widget = Widget end
return Widget
