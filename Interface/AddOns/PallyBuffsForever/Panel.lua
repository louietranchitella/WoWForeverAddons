local _, ns = ...
local Theme = require and require("UITheme") or (ns and ns.Blessings.UITheme)
local PanelVM = require and require("Blessings.PanelVM") or (ns and ns.Blessings.PanelVM)
local SettingsUI = require and require("SettingsUI") or (ns and ns.Blessings.SettingsUI)
local Flavor = require and require("Flavor") or (ns and ns.Blessings.Flavor)

local Panel = {}
Panel.__index = Panel
local WINDOW_WIDTH, WINDOW_HEIGHT = 1128, 688
local GRID_TOP, ROSTER_HEADER, MEMBER_HEIGHT, PALADIN_HEADER, PALADIN_HEIGHT = 140, 71, 26, 29, 47
local PALADIN_WIDTH = 170
Panel.RESET_ACTIONS = {
  { kind="manual", label="Reset Manual Grid" },
  { kind="pins", label="Clear Explicit Pins" },
}

function Panel.Layout(vm)
  vm = vm or {}
  local maxMembers = 0
  for _, column in ipairs(vm.columns or {}) do maxMembers = math.max(maxMembers, #(column.members or {})) end
  return {
    tabs={"Priorities","Assignments","PallyPower","Widget"}, coverage=vm.coverage or {},
    columns=vm.columns or {}, paladins=vm.paladins or {},
    maxMembers=math.max(maxMembers,1),
    height=math.max(SettingsUI.PRIORITIES_HEIGHT,GRID_TOP+ROSTER_HEADER+math.max(maxMembers,1)*MEMBER_HEIGHT+
      PALADIN_HEADER+math.max(#(vm.paladins or {}),1)*PALADIN_HEIGHT+69),
    instruction=vm.instruction, mode=vm.mode,
  }
end

function Panel.new(options)
  options = options or {}
  local self = setmetatable({
    options=options, tab="Priorities", shown=false, renderFrames={}, resetPending=false,
  }, Panel)
  if not options.virtual then self:_build() end
  self:UpdateModel()
  return self
end

function Panel:_build()
  local create = self.options.createFrame or _G.CreateFrame
  local parent = self.options.parent or _G.UIParent
  self.frame = create("Frame", "PallyBuffsForeverPanel", parent, "BackdropTemplate")
  self.frame:SetSize(WINDOW_WIDTH,WINDOW_HEIGHT)
  local position=self.options.position
  if type(position)=="table" and position.point then self.frame:SetPoint(position.point,nil,position.relativePoint or position.point,position.x or 0,position.y or 0)
  else self.frame:SetPoint("CENTER") end
  if self.frame.SetFrameStrata then self.frame:SetFrameStrata("FULLSCREEN_DIALOG") end
  if self.frame.SetFrameLevel then self.frame:SetFrameLevel(500) end
  if self.frame.SetClampedToScreen then self.frame:SetClampedToScreen(true) end
  if self.frame.SetMovable then self.frame:SetMovable(true); self.frame:EnableMouse(true); self.frame:RegisterForDrag("LeftButton") end
  SettingsUI.Surface(self.frame)
  local topRule=self.frame:CreateTexture(nil,"BORDER")
  SettingsUI.Rect(topRule,0,0,WINDOW_WIDTH,1,"goldEdge")
  if self.frame.SetScript then
    self.frame:SetScript("OnDragStart", function(frame) frame:StartMoving() end)
    self.frame:SetScript("OnDragStop", function(frame)
      frame:StopMovingOrSizing()
      if self.options.onPosition and frame.GetPoint then
        local point,_,relativePoint,x,y=frame:GetPoint(1); self.options.onPosition({point=point,relativePoint=relativePoint,x=x,y=y})
      end
    end)
    self.frame:SetScript("OnHide",function() self.shown=false end)
    self.frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    self.frame:RegisterEvent("UI_SCALE_CHANGED")
    self.frame:SetScript("OnEvent",function() self:_fit() end)
  end

  local mark=self.frame:CreateTexture(nil,"ARTWORK")
  SettingsUI.PaintIcon(mark,Flavor.CLASS_ICONS.PALADIN)
  mark:SetPoint("TOPLEFT",22,-18); mark:SetSize(31,31)
  local title = self.frame:CreateFontString(nil, "OVERLAY", Theme.FONTS.title)
  SettingsUI.Font(title,22,true)
  title:SetPoint("TOPLEFT",65,-23); title:SetText("Pally Buffs Forever"); title:SetTextColor(unpack(SettingsUI.COLORS.text))
  local close=SettingsUI.Button(create,self.frame)
  close:SetSize(30,28); close.label:SetText("X"); close:ApplyState(); close:SetScript("OnClick",function() self:Close() end)
  close:SetPoint("TOPRIGHT",-24,-18)

  local tabRule=self.frame:CreateTexture(nil,"BORDER")
  SettingsUI.Rect(tabRule,22,-98,SettingsUI.WIDTH,1,"subtle")
  self.tabButtons = {}
  for i, tab in ipairs(SettingsUI.TABS) do
    local name,text=tab[1],tab[2]
    local button=SettingsUI.Button(create,self.frame)
    button:SetSize(126,36); button.label:SetText(text); button.label:SetJustifyH("LEFT")
    button.label:ClearAllPoints(); button.label:SetPoint("LEFT",30,0); button.label:SetPoint("RIGHT",-4,0)
    local icon=button:CreateTexture(nil,"ARTWORK")
    SettingsUI.PaintIcon(icon,SettingsUI.Symbol(name)); icon:SetSize(16,16); icon:SetPoint("LEFT",7,0)
    button.tabIcon=icon
    button.underline=button:CreateTexture(nil,"OVERLAY")
    button.underline:SetColorTexture(unpack(SettingsUI.COLORS.accent)); button.underline:SetHeight(2)
    button.underline:SetPoint("BOTTOMLEFT",4,0); button.underline:SetPoint("BOTTOMRIGHT",-4,0)
    button:SetScript("OnClick",function() self:SetTab(name) end)
    button:SetPoint("TOPLEFT",22+(i-1)*132,-64)
    self.tabButtons[name]=button
  end
  self.scroll=create("ScrollFrame",nil,self.frame,"UIPanelScrollFrameTemplate")
  self.scroll:SetPoint("TOPLEFT",22,-112); self.scroll:SetPoint("BOTTOMRIGHT",-26,15)
  self.content=create("Frame",nil,self.scroll); self.content:SetSize(SettingsUI.WIDTH,SettingsUI.PRIORITIES_HEIGHT)
  self.scroll:SetScrollChild(self.content)
  if _G.UISpecialFrames then
    local found=false; for _,name in ipairs(_G.UISpecialFrames) do if name=="PallyBuffsForeverPanel" then found=true end end
    if not found then _G.UISpecialFrames[#_G.UISpecialFrames+1]="PallyBuffsForeverPanel" end
  end
  self.frame:Hide()
end

function Panel:_fit()
  local parent=self.options.parent or _G.UIParent
  local width,height=parent:GetWidth(),parent:GetHeight()
  if width>0 and height>0 then
    local scale=math.min(1,(width-24)/WINDOW_WIDTH,(height-20)/WINDOW_HEIGHT)
    if scale>0 then self.frame:SetScale(scale) end
  end
end

function Panel:_clearRender()
  local tooltip=_G.GameTooltip
  local owner=tooltip and tooltip:GetOwner()
  for _,frame in ipairs(self.renderFrames) do
    if frame==owner then tooltip:Hide() end
    frame:Hide()
  end
  self.renderFrames = {}
  self.settingsUsed = {}
  self.assignmentUsed = {}
end

function Panel:_track(frame) self.renderFrames[#self.renderFrames + 1] = frame; return frame end

function Panel:_takeAssignment(kind,factory)
  self.assignmentPool=self.assignmentPool or {}
  local pool=self.assignmentPool[kind] or {}; self.assignmentPool[kind]=pool
  local index=(self.assignmentUsed[kind] or 0)+1; self.assignmentUsed[kind]=index
  if not pool[index] then pool[index]=factory() end
  local element=pool[index]
  element:ClearAllPoints(); element:Show()
  return self:_track(element)
end

function Panel:_font(text,x,y,size,color,width,justify,title)
  local fs = self:_takeAssignment("font",function()
    return self.content:CreateFontString(nil,"OVERLAY",Theme.FONTS.small)
  end)
  SettingsUI.Font(fs,size,title)
  fs:SetPoint("TOPLEFT",x,y); fs:SetText(text or ""); fs:SetTextColor(unpack(color or SettingsUI.COLORS.text))
  fs:SetWidth(width); fs:SetJustifyH(justify or "LEFT"); fs:SetWordWrap(false)
  return fs
end

function Panel:_rect(x,y,width,height,color,sublevel)
  local texture=self:_takeAssignment("rect"..sublevel,function()
    return self.content:CreateTexture(nil,"BACKGROUND",nil,sublevel)
  end)
  SettingsUI.Rect(texture,x,y,width,height,color)
end

function Panel:_icon(x,y,size,path,cell,alpha)
  local icon=self:_takeAssignment("icon",function() return self.content:CreateTexture(nil,"ARTWORK") end)
  icon:SetPoint("TOPLEFT",x,y); icon:SetSize(size,size); icon:SetAlpha(alpha or 1)
  SettingsUI.PaintIcon(icon,path,cell)
  return icon
end

function Panel:_assignmentButton(text,x,y,w,h,click,mode)
  local create=self.options.createFrame or _G.CreateFrame
  local button=self:_takeAssignment('assignmentButton',function()
    local control=SettingsUI.Button(create,self.content)
    control.icons={}
    return control
  end)
  button:SetPoint('TOPLEFT',x,y); button:SetSize(w,h); button.label:SetText(text)
  button.label:ClearAllPoints(); button.label:SetPoint("LEFT",6,0); button.label:SetPoint("RIGHT",-6,0)
  button.label:SetJustifyH("CENTER"); SettingsUI.Font(button.label,13)
  button.mode=mode; button.labelColor=false; button:ApplyState()
  for _,texture in ipairs(button.icons) do texture:Hide() end
  button:RegisterForClicks('LeftButtonUp','RightButtonUp')
  button:EnableMouse(click~=nil)
  if button.EnableMouseWheel then button:EnableMouseWheel(false) end
  button:SetScript('OnClick',click); button:SetScript('OnMouseWheel',nil)
  button:SetScript('OnEnter',function(control) control:ApplyState(true) end)
  return button
end

local function buttonIcon(button,index,x,size,path,cell,alpha)
  local icon=button.icons[index]
  if not icon then icon=button:CreateTexture(nil,"ARTWORK"); button.icons[index]=icon end
  icon:ClearAllPoints(); icon:SetPoint("LEFT",x,0); icon:SetSize(size,size); icon:SetAlpha(alpha or 1)
  SettingsUI.PaintIcon(icon,path,cell); icon:Show()
end

function Panel:_renderAssignments(vm)
  local onAction=self.options.onAction
  local function dispatch(data,anchor) if onAction then onAction(data,anchor) end end
  local manual=vm.mode=="Manual"
  local colors=SettingsUI.COLORS
  local width=SettingsUI.WIDTH
  self:_font("Group Plan",0,-1,23,nil,340,nil,true)
  local summary=("%s · %d players · %d paladins"):format(vm.authority or "Local plan",vm.playerCount or 0,#(vm.paladins or {}))
  self:_font(summary,0,-37,13,colors.muted,715)
  self:_assignmentButton(manual and "Mode: Manual" or "Mode: Auto",768,-4,108,32,function(owner)
    dispatch({type="setMode",mode=manual and "Auto" or "Manual"},owner)
  end,"selected")
  self:_assignmentButton("Scan",888,-4,78,32,function(owner) dispatch({type="rescan"},owner) end)
  self:_assignmentButton("Push now",976,-4,104,32,function(owner) dispatch({type="push"},owner) end,"primary")
  self:_font(vm.instruction,569,-91,13,colors.muted,511,"RIGHT")
  for index,chip in ipairs(vm.coverage or {}) do
    local meta=PanelVM.BLESSING_META[chip.family]
    local state=chip.state=="green" and "Covered" or (chip.state=="red" and (chip.missing and
      ("%d missing"):format(chip.missing) or "Missing") or "Unassigned")
    local x=(index-1)*183
    self:_rect(x,-70,174,47,"subtle",-4)
    self:_rect(x+1,-71,172,45,"surface",-3)
    self:_icon(x+10,-79,29,meta.icon)
    self:_font(meta.label,x+51,-76,14,nil,114)
    self:_font(state,x+51,-95,12,chip.state=="green" and colors.success or (chip.state=="red" and colors.warning or colors.muted),114)
  end

  local membersTop=GRID_TOP+ROSTER_HEADER
  local rosterBottom=membersTop+self.layout.maxMembers*MEMBER_HEIGHT
  local paladinsTop=rosterBottom+PALADIN_HEADER
  local gridBottom=paladinsTop+math.max(#(vm.paladins or {}),1)*PALADIN_HEIGHT
  local columnWidth=(width-PALADIN_WIDTH)/math.max(1,#(vm.columns or {}))
  self:_rect(0,-GRID_TOP,width,gridBottom-GRID_TOP,"subtle",-4)
  self:_rect(1,-GRID_TOP-1,width-2,gridBottom-GRID_TOP-2,"surface",-3)
  self:_rect(1,-rosterBottom,width-2,PALADIN_HEADER,"background",-2)
  self:_rect(0,-rosterBottom,width,1,"border",0)
  self:_rect(0,-paladinsTop,width,1,"border",0)
  self:_font("Raid roster",13,-GRID_TOP-27,16,nil,147)
  self:_font("Click a name to set a pin.",13,-GRID_TOP-49,12,colors.muted,149)
  self:_font("Paladin / aura",13,-rosterBottom-7,13,colors.muted,149)
  local pinArt,pinCell=SettingsUI.Symbol("pin")
  for index,column in ipairs(vm.columns or {}) do
    local x=PALADIN_WIDTH+(index-1)*columnWidth
    local className=(_G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[column.class]) or PanelVM.CLASS_LABEL[index-1] or column.class
    self:_rect(x,-GRID_TOP,1,gridBottom-GRID_TOP,"subtle",0)
    local present=#column.members>0
    self:_icon(x+(columnWidth-30)/2,-GRID_TOP-11,30,column.icon,nil,present and 1 or 0.48)
    self:_font(className,x+3,-GRID_TOP-48,13,SettingsUI.ClassColor(column.class),columnWidth-6,"CENTER")
    for memberIndex,member in ipairs(column.members) do
      local y=-membersTop-(memberIndex-1)*MEMBER_HEIGHT
      local button=self:_assignmentButton(member.name,x+4,y,columnWidth-8,22,function(owner)
        if member.action then dispatch(member.action,owner) end
      end,member.pin and "selected" or nil)
      button.label:ClearAllPoints()
      button.label:SetPoint("LEFT",23,0); button.label:SetPoint("RIGHT",member.pin and -17 or -4,0)
      button.label:SetJustifyH("LEFT"); SettingsUI.Font(button.label,12)
      local specIcon,specCell=SettingsUI.SpecArt(member.archetype,column.class)
      buttonIcon(button,1,4,15,specIcon,specCell)
      if member.pin then buttonIcon(button,2,columnWidth-25,15,pinArt,pinCell) end
      local detail=className.." · "..(member.spec or "Class fallback")
      if member.specSource=="inspected" or member.specSource=="talents" then detail=detail.." · Talents read" end
      if member.pin then
        local meta=PanelVM.BLESSING_META[member.pin.family]
        if meta then detail=detail.."\n"..meta.label.." · "..member.pin.source.." pin" end
      end
      SettingsUI.Hint(button,member.name,detail.."\nClick to set a player override.")
    end
  end

  if #(vm.paladins or {})==0 then
    self:_font("No paladins in the current group",13,-paladinsTop-14,14,colors.muted,width-26,"CENTER")
  end
  for row,paladin in ipairs(vm.paladins or {}) do
    local y=-paladinsTop-(row-1)*PALADIN_HEIGHT
    self:_rect(1,y-1,PALADIN_WIDTH-1,PALADIN_HEIGHT-1,"raised",-2)
    self:_rect(0,y-PALADIN_HEIGHT,width,1,"subtle",0)
    local aura=Flavor.AURAS[paladin.auraId]
    local auraButton=self:_assignmentButton(aura and "" or "+",11,y-8,32,31,function(owner)
      if _G.MenuUtil and _G.MenuUtil.CreateContextMenu then
        _G.MenuUtil.CreateContextMenu(owner,function(_,root)
          root:CreateButton("Automatic aura",function() dispatch({type="setAura",paladin=paladin.name},owner) end)
          for _,choice in ipairs(Flavor.AURAS) do
            root:CreateButton(choice.name,function() dispatch({type="setAura",paladin=paladin.name,aura=choice.id},owner) end)
          end
        end)
      else dispatch({type="selectAura",paladin=paladin.name},owner) end
    end)
    if aura then buttonIcon(auraButton,1,3,26,aura.icon) end
    SettingsUI.Hint(auraButton,aura and aura.name or "No aura assigned",paladin.name.."\nClick to change this aura.")
    self:_font(paladin.name,51,y-8,14,nil,113)
    self:_font(aura and aura.name or "Choose an aura",51,y-25,11,colors.muted,113)
    for index,column in ipairs(vm.columns or {}) do
      local cell=paladin.cells and paladin.cells[column.class]
      local x=PALADIN_WIDTH+(index-1)*columnWidth
      self:_renderCell(paladin.name,column.class,cell,x,y,columnWidth,manual,dispatch)
    end
  end

  local footer=-gridBottom-23
  self:_icon(5,footer,17,pinArt,pinCell)
  self:_font("Player pin",27,footer-2,12,colors.muted,102)
  self:_rect(127,footer-3,14,14,"muted",0)
  self:_rect(128,footer-4,12,12,"background",1)
  self:_font("Greater blessing",150,footer-2,12,colors.muted,111)
  self:_rect(265,footer-5,10,10,"muted",0)
  self:_rect(266,footer-6,8,8,"background",1)
  self:_font("Individual blessing",284,footer-2,12,colors.muted,134)
  self:_assignmentButton(self.resetPending=="manual" and "Confirm clear grid" or "Clear manual grid",788,footer+6,141,30,
    function() self:RequestReset("manual") end)
  self:_assignmentButton(self.resetPending=="pins" and "Confirm clear pins" or "Clear player pins",939,footer+6,141,30,
    function() self:RequestReset("pins") end)
end

function Panel:_renderCell(paladin,class,cell,x,y,width,manual,dispatch)
  local arts, total = {}, 0
  if cell then
    for _,family in ipairs(cell.greaters or {}) do
      local meta=PanelVM.BLESSING_META[family]
      if meta then arts[#arts+1]={meta=meta,size=30,kind="Greater"}; total=total+30 end
    end
    for _,family in ipairs(cell.singles or {}) do
      local meta=PanelVM.BLESSING_META[family]
      if meta then arts[#arts+1]={meta=meta,size=21,kind="Individual"}; total=total+21 end
    end
  end
  if #arts==0 and not manual then
    self:_font("—",x,y-15,13,SettingsUI.COLORS.muted,width,"CENTER")
    return
  end
  local function edit(owner,delta)
    dispatch({type="cycleAssignment",paladin=paladin,class=class,delta=delta},owner)
  end
  local button=self:_assignmentButton(#arts==0 and "—" or "",x+3,y-4,width-6,PALADIN_HEIGHT-8,
    manual and function(owner,mouse) edit(owner,mouse=="RightButton" and -1 or 1) end or function() end,
    not manual and "tab" or nil)
  local gap=4
  local left=((width-6)-total-gap*math.max(#arts-1,0))/2
  local details={}
  for index,art in ipairs(arts) do
    buttonIcon(button,index,left,art.size,art.meta.icon,nil,cell.ghost and 0.44 or 1)
    left=left+art.size+gap
    details[index]=art.kind.." · "..art.meta.label
  end
  if cell and cell.ghost then details[#details+1]="Projected assignment for an absent class." end
  if manual then
    details[#details+1]="Left-click, right-click, or scroll to cycle."
    if button.EnableMouseWheel then button:EnableMouseWheel(true) end
    button:SetScript("OnMouseWheel",function(owner,delta) edit(owner,delta) end)
  end
  SettingsUI.Hint(button,#arts>0 and paladin or "Unassigned",table.concat(details,"\n"))
end

function Panel:UpdateModel()
  local vm = self.options.viewModel and self.options.viewModel() or {}
  self.viewModel, self.layout = vm, Panel.Layout(vm)
  return vm,self.layout
end

function Panel:Refresh()
  local vm=self:UpdateModel()
  if not self.frame then return self.layout end
  self:_clearRender()
  for name,button in pairs(self.tabButtons) do
    local active=name==self.tab
    button.mode=active and "tabSelected" or "tab"; button:ApplyState()
    local tint=SettingsUI.COLORS[active and "accent" or "muted"]
    button.tabIcon:SetVertexColor(tint[1],tint[2],tint[3])
  end
  self.content:SetHeight(self.tab=="Assignments" and self.layout.height or SettingsUI.PRIORITIES_HEIGHT)
  local scrollRange=self.scroll:GetVerticalScrollRange()
  if self.scroll:GetVerticalScroll()>scrollRange then self.scroll:SetVerticalScroll(scrollRange) end
  if self.tab=="Assignments" then self:_renderAssignments(vm) else SettingsUI[self.tab](self,vm) end
  return self.layout
end

function Panel:Open() self.shown=true; if self.frame then self:_fit(); self.frame:Show() end; self:Refresh(); return true end
function Panel:Close() self.shown=false; if self.frame then self.frame:Hide() end; return false end
function Panel:Toggle() if self.shown then return self:Close() end return self:Open() end
function Panel:IsShown() return self.shown end
function Panel:SetTab(tab)
  if tab~="Assignments" and not SettingsUI[tab] then tab="Priorities" end
  if self.tab~=tab and self.scroll then self.scroll:SetVerticalScroll(0) end
  self.tab=tab; self:Refresh(); return tab
end
function Panel:RequestReset(kind)
  kind=kind or "assignments"
  if self.resetPending~=kind then self.resetPending=kind; self:Refresh(); return "confirm" end
  self.resetPending=false; if self.options.onReset then self.options.onReset(kind) end; self:Refresh(); return "reset"
end
function Panel:ResetPosition()
  if self.frame then self.frame:ClearAllPoints(); self.frame:SetPoint("CENTER") end
  if self.options.onPosition then self.options.onPosition(nil) end
  return true
end
function Panel:Shutdown() self:_clearRender(); return self:Close() end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Panel = Panel end
return Panel
