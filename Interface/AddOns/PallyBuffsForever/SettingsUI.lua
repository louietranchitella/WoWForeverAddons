local _, ns = ...
local Rules = require and require("Blessings.Rules") or ns.Blessings.Rules
local Flavor = require and require("Flavor") or ns.Blessings.Flavor
local PanelVM = require and require("Blessings.PanelVM") or ns.Blessings.PanelVM
local UI = {}

UI.COLORS = {
  background={0.078,0.094,0.114,0.99}, surface={0.102,0.125,0.149,1},
  raised={0.133,0.165,0.192,1}, selected={0.188,0.161,0.122,1},
  border={0.20,0.235,0.271,1}, subtle={0.157,0.188,0.216,1}, goldEdge={0.50,0.40,0.27,1},
  text={0.941,0.933,0.91,1}, muted={0.71,0.725,0.73,1}, accent={0.949,0.80,0.54,1},
  success={0.62,0.85,0.68,1}, warning={0.956,0.667,0.60,1}, darkText={0.145,0.11,0.07,1},
}
UI.WIDTH = 1080
UI.PRIORITIES_HEIGHT = 566
UI.TABS = { {"Priorities","Priorities"}, {"Assignments","Group Plan"}, {"PallyPower","PallyPower"}, {"Widget","Widget"} }
local PROFILES = { "Dungeon", "Raid", "World", "PvP" }
local PROFILE_LABEL = { Dungeon="Dungeons", Raid="Raids", World="World", PvP="PvP" }
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ATLAS = "Interface\\AddOns\\PallyBuffsForever\\Media\\SettingsIcons"
local CLASS_COLOR = {
  WARRIOR={0.85,0.68,0.53}, ROGUE={1,0.94,0.60}, PRIEST={0.91,0.93,0.95},
  DRUID={0.98,0.68,0.45}, PALADIN={0.96,0.67,0.78}, HUNTER={0.74,0.85,0.56},
  MAGE={0.57,0.85,0.96}, WARLOCK={0.75,0.68,0.94}, SHAMAN={0.53,0.72,0.99},
}
-- Cell order in Media/SettingsIcons.tga, starting at the top left.
local ATLAS_KEYS = {
  "WARRIOR_ARMS","WARRIOR_FURY","WARRIOR_PROT_TANK","ROGUE_ASSASSINATION","ROGUE_COMBAT","ROGUE_SUBTLETY","PRIEST_DISCIPLINE","PRIEST_HOLY",
  "PRIEST_SHADOW","DRUID_BALANCE","DRUID_FERAL_DPS","DRUID_FERAL_TANK","DRUID_RESTORATION","PALADIN_HOLY","PALADIN_PROT_TANK","PALADIN_RET_DPS",
  "HUNTER_BM","HUNTER_MM","HUNTER_SURV","MAGE_ARCANE","MAGE_FIRE","MAGE_FROST","WARLOCK_AFFLICTION","WARLOCK_DEMONOLOGY",
  "WARLOCK_DESTRUCTION","SHAMAN_ELEMENTAL","SHAMAN_ENH_DPS","SHAMAN_RESTORATION","pin","Priorities","Assignments","PallyPower",
  "Widget",
}
local ART = {}
for i,key in ipairs(ATLAS_KEYS) do ART[key]=i-1 end
ART.HUNTER_SURV_RANGED=ART.HUNTER_SURV

function UI.PaintIcon(texture, path, cell)
  texture:SetTexture(path)
  if cell then
    local x,y=(cell%8)/8,math.floor(cell/8)/8
    local inset=0.5/256
    local top,bottom=y+inset,y+0.125-inset
    -- The spec artwork is upside down within each cell. The pin and tabs are upright.
    if cell<ART.pin then top,bottom=bottom,top end
    texture:SetTexCoord(x+inset,x+0.125-inset,top,bottom)
  else
    texture:SetTexCoord(0.075,0.925,0.075,0.925)
  end
end

function UI.SpecArt(key,class)
  if ART[key] then return ATLAS,ART[key] end
  return Flavor.CLASS_ICONS[class]
end

function UI.Symbol(key) return ATLAS,ART[key] end
function UI.ClassColor(class) return CLASS_COLOR[class] or UI.COLORS.text end

function UI.Font(label, size, title)
  local font=title and "Fonts\\FRIZQT__.TTF" or "Fonts\\ARIALN.TTF"
  local ok,loaded=pcall(label.SetFont,label,font,size)
  if not ok or loaded==false then label:SetFont(_G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size) end
end

function UI.Surface(frame, fill, border)
  local colors=UI.COLORS
  frame:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
  frame:SetBackdropColor(unpack(colors[fill or "background"]))
  frame:SetBackdropBorderColor(unpack(colors[border or "border"]))
end

function UI.Button(create,parent)
  local button=create("Button",nil,parent,"BackdropTemplate")
  local label=button:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  label:SetPoint("LEFT",8,0); label:SetPoint("RIGHT",-8,0)
  label:SetWordWrap(false)
  UI.Font(label,13)
  button.label=label; button.labelColor=false; button.underline=false
  function button:ApplyState(hover)
    local mode=self.mode
    local selected=mode=="selected" or mode=="tabSelected"
    local fill=mode=="primary" and "accent" or ((hover or mode=="selected") and "selected" or "raised")
    if (mode=="tab" or mode=="tabSelected") and not hover then
      self:SetBackdropColor(0,0,0,0); self:SetBackdropBorderColor(0,0,0,0)
    else
      UI.Surface(self,fill,(hover or selected) and "goldEdge" or "border")
    end
    if self.underline then self.underline:SetShown(mode=="tabSelected") end
    label:SetTextColor(unpack(self.labelColor or UI.COLORS[mode=="primary" and "darkText" or (selected and "accent" or "text")]))
  end
  UI.Surface(button,"raised")
  button:SetScript("OnEnter",function(self) self:ApplyState(true) end)
  button:SetScript("OnLeave",function(self)
    self:ApplyState()
    if _G.GameTooltip and _G.GameTooltip:IsOwned(self) then _G.GameTooltip:Hide() end
  end)
  return button
end

function UI.Hint(button,title,body)
  button:SetScript("OnEnter",function(control)
    control:ApplyState(true)
    if not _G.GameTooltip then return end
    _G.GameTooltip:SetOwner(control,"ANCHOR_TOP")
    _G.GameTooltip:SetText(title)
    if body then _G.GameTooltip:AddLine(body,0.85,0.89,0.87,true) end
    _G.GameTooltip:Show()
  end)
end

local function take(panel, kind, factory)
  panel.settingsPool=panel.settingsPool or {}
  panel.settingsUsed=panel.settingsUsed or {}
  local pool=panel.settingsPool[kind] or {}; panel.settingsPool[kind]=pool
  local index=(panel.settingsUsed[kind] or 0)+1; panel.settingsUsed[kind]=index
  if not pool[index] then pool[index]=factory() end
  local item=pool[index]; item:Show()
  return panel:_track(item)
end

local function label(panel,text,x,y,width,style)
  local item=take(panel,"label",function() return panel.content:CreateFontString(nil,"OVERLAY","GameFontHighlight") end)
  item:ClearAllPoints(); item:SetPoint("TOPLEFT",x,y); item:SetWidth(width or 530)
  item:SetJustifyH("LEFT"); item:SetText(text)
  local heading=style=="heading"
  item:SetTextColor(unpack(UI.COLORS[heading and "text" or style or "text"]))
  UI.Font(item,heading and 23 or 13,heading)
  return item
end

local function button(panel,text,x,y,w,h,style,click,icon,cell,iconSize,iconOnly)
  local item=take(panel,"button",function()
    local control=UI.Button(panel.options.createFrame or _G.CreateFrame,panel.content)
    control.icon=control:CreateTexture(nil,"ARTWORK")
    return control
  end)
  item:ClearAllPoints(); item:SetPoint("TOPLEFT",x,y); item:SetSize(w,h)
  item.mode=style; item.labelColor=false
  UI.Font(item.label,13)
  item.label:SetText(text); item.label:SetJustifyH(icon and not iconOnly and "LEFT" or "CENTER")
  local size=iconSize or 20
  item.label:ClearAllPoints(); item.label:SetPoint("LEFT",icon and not iconOnly and size+18 or 7,0); item.label:SetPoint("RIGHT",-7,0)
  item.icon:ClearAllPoints(); item.icon:SetSize(size,size); item.icon:SetAlpha(1)
  if iconOnly then item.icon:SetPoint("CENTER") else item.icon:SetPoint("LEFT",8,0) end
  UI.PaintIcon(item.icon,icon,cell); item.icon:SetShown(icon~=nil)
  item:SetScript("OnEnter",function(control) control:ApplyState(true) end)
  item:SetScript("OnClick",click)
  item:ApplyState()
  return item
end

local function surface(panel,x,y,w,h)
  local edge=take(panel,"surfaceEdge",function() return panel.content:CreateTexture(nil,"BACKGROUND",nil,-2) end)
  local fill=take(panel,"surfaceFill",function() return panel.content:CreateTexture(nil,"BACKGROUND",nil,-1) end)
  UI.Rect(edge,x,y,w,h,"subtle")
  UI.Rect(fill,x+1,y-1,w-2,h-2,"surface")
end

function UI.Rect(texture,x,y,w,h,color)
  texture:ClearAllPoints(); texture:SetPoint("TOPLEFT",x,y); texture:SetSize(w,h)
  texture:SetColorTexture(unpack(UI.COLORS[color]))
end

local function divider(panel,x,y,w,color)
  local item=take(panel,"line",function() return panel.content:CreateTexture(nil,"BACKGROUND") end)
  item:ClearAllPoints(); item:SetPoint("TOPLEFT",x,y); item:SetSize(w,1)
  item:SetColorTexture(unpack(UI.COLORS[color or "border"]))
end

local function action(panel, data, anchor)
  if panel.options.onAction then panel.options.onAction(data,anchor) end
end

local function selectMenu(owner, options, pick)
  if not (_G.MenuUtil and _G.MenuUtil.CreateContextMenu) then return end
  _G.MenuUtil.CreateContextMenu(owner,function(_,root)
    for _,option in ipairs(options) do
      root:CreateButton(option.label,function() pick(option.value) end)
    end
  end)
end

local function editPriority(panel, anchor, profile, key, order, slot)
  local choices={}
  for _, family in ipairs(Rules.ACTIVE_FAMILIES) do choices[#choices+1]={label=PanelVM.BLESSING_META[family].label,value=family} end
  if order[slot]~=nil then choices[#choices+1]={label="Remove from this priority",value="remove"} end
  selectMenu(anchor, choices, function(selected)
    local list={unpack(order)}
    if selected=="remove" then table.remove(list,slot)
    else
      local other
      for index,family in ipairs(list) do if family==selected then other=index; break end end
      if other and slot<=#list then list[slot],list[other]=list[other],list[slot]
      elseif not other then list[math.min(slot,#list+1)]=selected end
    end
    action(panel,{type="setPriority",profile=profile,key=key,order=list},anchor)
  end)
end

function UI.Priorities(panel, vm)
  local profile=panel.editProfile or vm.profile or "Dungeon"
  local currentGroup=Rules.GROUPS[1]
  for _,group in ipairs(Rules.GROUPS) do
    if group.class==(panel.editClass or "PALADIN") then currentGroup=group; break end
  end
  label(panel,"Blessing priorities",0,-1,340,"heading")
  label(panel,"Choose the blessing order for each specialization.",0,-37,445,"muted")
  for index,name in ipairs(PROFILES) do
    button(panel,PROFILE_LABEL[name],520+(index-1)*73,-4,68,32,name==profile and "selected" or nil,function()
      panel.editProfile=name; panel:Refresh()
    end)
  end
  local auto=(vm.settings or {}).profileOverride==nil
  local active=PROFILE_LABEL[vm.profile] or "World"
  button(panel,(auto and "Automatic · " or "Active · ")..active,878,-4,202,32,nil,function(owner)
    local options={{label="Automatically match the instance",value=false}}
    for _,name in ipairs(PROFILES) do options[#options+1]={label=PROFILE_LABEL[name],value=name} end
    selectMenu(owner,options,function(pick) action(panel,{type="setSetting",key="profileOverride",value=pick},owner) end)
  end)
  surface(panel,0,-71,194,427)
  label(panel,"Classes",13,-85,168)
  divider(panel,12,-110,169,"subtle")
  for index,group in ipairs(Rules.GROUPS) do
    local entry=button(panel,group.label,8,-120-(index-1)*40,178,33,group==currentGroup and "selected" or "tab",function()
      panel.editClass=group.class; panel:Refresh()
    end,Flavor.CLASS_ICONS[group.class])
    entry.labelColor=UI.ClassColor(group.class); entry:ApplyState()
  end
  surface(panel,211,-71,869,427)
  local classHeader=label(panel,currentGroup.label,267,-88,270)
  classHeader:SetTextColor(unpack(UI.ClassColor(currentGroup.class))); UI.Font(classHeader,18)
  local classIcon=take(panel,"selectedClass",function() return panel.content:CreateTexture(nil,"ARTWORK") end)
  classIcon:ClearAllPoints(); classIcon:SetPoint("TOPLEFT",230,-82); classIcon:SetSize(27,27)
  UI.PaintIcon(classIcon,Flavor.CLASS_ICONS[currentGroup.class])
  local profileLabel=label(panel,PROFILE_LABEL[profile].." priority order",880,-91,180,"accent")
  profileLabel:SetJustifyH("RIGHT")
  divider(panel,230,-122,831,"subtle")
  label(panel,"Specialization",235,-134,300,"muted")
  for index,rank in ipairs({"1st","2nd","3rd"}) do
    label(panel,rank,537+(index-1)*72,-134,46,"muted"):SetJustifyH("CENTER")
  end
  local rows={{key=currentGroup.key,label="Class fallback"}}
  for _,entry in ipairs(currentGroup.specs) do rows[#rows+1]=entry end
  for index,entry in ipairs(rows) do
    local y=-157-(index-1)*59
    local order,source=Rules.priorityForKey(entry.key,profile,vm.priorities)
    local icon,cell=UI.SpecArt(entry.key,currentGroup.class)
    local art=take(panel,"specArt",function() return panel.content:CreateTexture(nil,"ARTWORK") end)
    art:ClearAllPoints(); art:SetPoint("TOPLEFT",235,y-10); art:SetSize(29,29)
    UI.PaintIcon(art,icon,cell)
    label(panel,entry.label,277,y-(index==1 and 9 or 19),249)
    if index==1 then label(panel,"When no spec or role rule applies",277,y-28,249,"muted") end
    for slot=1,math.min(#order+1,3) do
      local idx=slot
      local meta=PanelVM.BLESSING_META[order[slot]]
      local control=button(panel,meta and "" or "+",537+(slot-1)*72,y-3,46,44,nil,function(owner)
        editPriority(panel,owner,profile,entry.key,order,idx)
      end,meta and meta.icon,nil,34,true)
      if not meta then UI.Font(control.label,18) end
      UI.Hint(control,meta and meta.label or "Add a blessing",
        meta and "Click to swap, replace, or remove this blessing." or "Choose a blessing for this slot.")
      if slot<#order then label(panel,"›",591+(slot-1)*72,y-18,16,"muted") end
    end
    local sourceLabel=label(panel,source=="default" and "Default" or "Custom",838,y-19,104,"muted")
    sourceLabel:SetJustifyH("RIGHT")
    if vm.priorities and vm.priorities[profile] and vm.priorities[profile][entry.key] then
      button(panel,"Reset",973,y-9,78,31,nil,function(owner)
        action(panel,{type="setPriority",profile=profile,key=entry.key},owner)
      end)
    end
    divider(panel,230,y-52,831,"subtle")
  end
  label(panel,"Click a blessing icon to edit its position or remove it.",211,-522,590,"muted")
  button(panel,panel.resetProfile==profile and "Confirm reset" or "Reset profile defaults",888,-513,192,32,nil,function(owner)
    if panel.resetProfile~=profile then panel.resetProfile=profile; panel:Refresh(); return end
    panel.resetProfile=nil; action(panel,{type="resetProfile",profile=profile},owner)
  end)
end

local function toggle(panel, title, key, value, y)
  label(panel,title,0,y-7,490)
  local control=button(panel,value and "On" or "Off",887,y,193,31,value and "selected" or nil,function(owner)
    action(panel,{type="setSetting",key=key,value=not value},owner)
  end)
  divider(panel,0,y-43,UI.WIDTH,"subtle")
  return control
end

local STATUS = {
  blocked="Group sync paused by the client", disabled="Automatic push is off", electing="Choosing an assigner",
  following="Following the group assigner", sent="Assignments sent to the group", ["local"]="Applied to your PallyPower",
  retry="Waiting to retry group sync", ready="Ready to push", empty="No assignments to push",
  ["queued-combat"]="Push queued until combat ends",
  ["no-pallypower"]="PallyPower is unavailable",
}

function UI.PallyPower(panel, vm)
  local settings=vm.settings or {}
  local status=vm.syncStatus or {}
  label(panel,"PallyPower",0,-1,266,"heading")
  label(panel,vm.pallyPowerStatus or "Not detected",0,-37,430,"muted")
  label(panel,STATUS[status.state] or "",494,-9,586,"muted"):SetJustifyH("RIGHT")
  if status.total and status.total>0 then
    label(panel,("%d of %d messages accepted by the client"):format(status.accepted or 0,status.total),494,-30,586,"muted"):SetJustifyH("RIGHT")
  end
  divider(panel,0,-64,UI.WIDTH,"subtle")
  toggle(panel,"Sync managed blessings and auras","ppSync",settings.ppSync,-74)
  toggle(panel,"Automatically push and reassert the plan","ppAutoPush",settings.ppAutoPush,-125)
  label(panel,"One Paladin publishes the plan. Only managed assignments are overwritten.",0,-188,700,"muted")
  button(panel,"Push now",892,-212,188,32,"primary",function(owner) action(panel,{type="push"},owner) end)
  button(panel,"Rescan talents",690,-212,188,32,nil,function(owner) action(panel,{type="rescan"},owner) end)
end

function UI.Widget(panel, vm)
  local settings=vm.settings or {}
  label(panel,"Widget",0,-1,210,"heading")
  toggle(panel,"Enable casting widget","widgetEnabled",settings.widgetEnabled,-48)
  toggle(panel,"Show when solo","widgetShowSolo",settings.widgetShowSolo,-98)
  toggle(panel,"Lock position","widgetLocked",settings.widgetLocked,-148)
  toggle(panel,"Show tooltips","tooltips",settings.tooltips,-198)
  toggle(panel,"Automatically use PvP priorities","pvpAutoswap",settings.pvpAutoswap,-248)
  local preferSingle=toggle(panel,"Prefer single blessings when enough","preferSingleBlessings",settings.preferSingleBlessings~=false,-298)
  UI.Hint(preferSingle,"Prefer single blessings when enough",
    "On saves Symbols when only one player needs a blessing. Off prefers a safe Greater for the longer duration with Permanence. Right-click still uses a regular blessing.")
  label(panel,"Whisper button",0,-355,388)
  button(panel,settings.whisperOnHover==false and "Always visible" or "Show on hover",887,-348,193,31,nil,function(owner)
    selectMenu(owner,{{label="Show on hover",value=true},{label="Always visible",value=false}},function(pick)
      action(panel,{type="setSetting",key="whisperOnHover",value=pick},owner)
    end)
  end)
  divider(panel,0,-391,UI.WIDTH,"subtle")
  label(panel,"Righteous Fury",0,-406,388)
  button(panel,settings.righteousFury or "Auto",887,-398,193,31,nil,function(owner)
    selectMenu(owner,{{label="Auto from role",value="Auto"},{label="Force Tank",value="Tank"},{label="Off",value="Off"}},function(pick)
      action(panel,{type="setSetting",key="righteousFury",value=pick},owner)
    end)
  end)
  divider(panel,0,-444,UI.WIDTH,"subtle")
  button(panel,settings.widgetOrientation or "Horizontal",0,-462,176,31,nil,function(owner) action(panel,{type="cycleOrientation"},owner) end)
  button(panel,"−",188,-462,37,31,nil,function(owner) action(panel,{type="cycleScale",delta=-1},owner) end)
  label(panel,("Scale %.0f%%"):format((settings.widgetScale or 1)*100),238,-471,96)
  button(panel,"+",341,-462,37,31,nil,function(owner) action(panel,{type="cycleScale",delta=1},owner) end)
  button(panel,panel.resetPending=="positions" and "Confirm reset positions" or "Reset positions",860,-462,220,31,nil,function() panel:RequestReset("positions") end)
end

if ns then ns.Blessings.SettingsUI=UI end
return UI
