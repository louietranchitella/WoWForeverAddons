local _, ns = ...
local Flavor = require and require("Flavor") or ns.Blessings.Flavor
local Casting = require and require("Casting") or ns.Blessings.Casting
local Roster = require and require("Roster") or ns.Blessings.Roster
local SecureCast = require and require("SecureCast") or ns.Blessings.SecureCast
local Schedule = require and require("Blessings.Schedule") or ns.Blessings.Schedule
local WidgetVM = require and require("Blessings.WidgetVM") or ns.Blessings.WidgetVM
local setText = WidgetVM.setText
local Flyout = {}

local MIN_NAME_WIDTH, MAX_NAME_WIDTH = 68, 144
local HEIGHT, HEADER, SLOT_WIDTH, SLOT_START = 27, 22, 23, 7
local CLOSE_DELAY = 0.35
local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = "Interface\\AddOns\\Details\\fonts\\Expressway.TTF"
local ACCENT = {0.25,0.60,0.98}
local FAMILIES = {0,1,4}
local MIN_LEVEL = { [25290]=50,[19854]=44,[19853]=34,[19852]=24,[19850]=14,[19742]=4,
  [25291]=50,[19838]=42,[19837]=32,[19836]=22,[19835]=12,[19834]=4,[19740]=0,[20217]=10 }

local ENTER = ([[
  local current = self:GetFrameRef("pbf-flyout")
  local state = self:GetFrameRef("pbf-state")
  local previous = state:GetAttribute("pbf-open")
  if previous and current ~= previous then previous:Hide() end
  local count = current:GetAttribute("pbf-count") or 0
  if count == 0 then
    if previous == current then current:Hide() end
    state:SetAttribute("pbf-open", nil)
    return
  end
  if not current:IsShown() then current:Show() end
  current:RegisterAutoHide(%s)
  current:AddToAutoHide(self)
  for index = 1, count do
    current:AddToAutoHide(current:GetFrameRef("pbf-row-" .. index))
  end
  state:SetAttribute("pbf-open", current)
]]):format(CLOSE_DELAY)

local plain = (require and require("SpecDetect") or ns.Blessings.SpecDetect).plain

local function blessingSpell(g, row, family)
  local blessing=Flavor.Blessing(family)
  if not blessing then return end
  local level=plain(g,row.level)
  local ranks=blessing.normal_ids
  if type(level)=="number" and level>0 and level<(MIN_LEVEL[ranks[1]] or 0) then
    ranks={}
    for _,id in ipairs(blessing.normal_ids) do
      if level>=(MIN_LEVEL[id] or 0) then ranks[#ranks+1]=id end
    end
  end
  return Casting.HighestKnown(g,ranks)
end

local function pickCast(g, row)
  if not row or not row.spell then return end
  -- Party and raid slots can change after this row was painted.
  local unit=row.isPlayer and "player" or Roster.unitForGUID(g,row.guid)
  if not unit or plain(g,g.UnitExists(unit))~=true
    or plain(g,g.UnitIsDeadOrGhost(unit))~=false or plain(g,g.UnitCanAssist("player",unit))~=true then return end
  if row.effective then
    local core=g.PallyBuffsForever
    local swap=row.effective
    if not core or not Casting.Validate(core,{unit=unit,label=row.name,guid=row.guid,spell=row.spell,
        family=row.assigned,temporaryFor=swap.temporaryFor,coverageBy=swap.coverageBy,
        evidence=swap.evidence,anonymous=swap.anonymous,spare=swap.spare,manualRow=true}) then return end
  elseif Casting.CampCovered(g,unit,row.assigned) then
    return
  end
  return {spell=row.spell,unit=unit}
end

local EMPTY = {}

-- Names and group membership are fixed for a verified roster. Keep this
-- cache on the widget, separate from snapshots and their timer evidence.
local function groupRows(rows)
  local groups = {}
  for _, member in ipairs(rows) do
    local list = groups[member.class] or {}
    groups[member.class] = list
    local name = member.character_name
    list[#list+1] = {member=member, name=name, label=name, unit=member.unit, guid=member.guid, isPlayer=member.isPlayer,
      displayName=name:match("^[^-]+") or name}
  end
  for _, list in pairs(groups) do
    local counts = {}
    for _, row in ipairs(list) do counts[row.displayName]=(counts[row.displayName] or 0)+1 end
    for _, row in ipairs(list) do if counts[row.displayName]>1 then row.displayName=row.name end end
  end
  return groups
end

function Flyout.BuildRows(g,snapshot,viewer,cache)
  if not snapshot or not snapshot.castTarget or not viewer then return EMPTY end
  local rows = snapshot.rows or EMPTY
  cache = cache or {}
  if cache.rows ~= rows then cache.rows,cache.groups = rows,groupRows(rows) end
  local display = snapshot.widget and snapshot.widget.display or WidgetVM.displayIndex(snapshot.displayLive or snapshot.live)
  local assignments = snapshot.castTarget.perPlayer or EMPTY
  local changes = snapshot.schedule and snapshot.schedule.effective
  local waiting = snapshot.schedule and snapshot.schedule.waitingFor or EMPTY
  local camps = snapshot.schedule and snapshot.schedule.campBuffs or EMPTY
  for _, list in pairs(cache.groups) do
    for _, row in ipairs(list) do
      local family
      for _, entry in ipairs(assignments[row.name] or EMPTY) do
        if entry.paladin==viewer then family=entry.family; break end
      end
      local swap = changes and changes[row.name]
      if swap and swap.paladin==viewer and (swap.spare or swap.temporaryFor==family) then family=swap.family else swap=nil end
      row.assigned,row.effective = family,swap
      row.buffs = display[row.name] or EMPTY
      row.readable = not snapshot.readable or snapshot.readable[row.name]~=false
      row.bgReads = snapshot.bgReads and (snapshot.bgReads[row.name] or EMPTY)
      row.spell = family and blessingSpell(g,row.member,family) or nil
      -- A temporary swap needs a live check. Ordinary assignments stay
      -- ready even with a full timer, in case of a dispel during the pull.
      local camp=camps[row.name]
      row.combatSpell=nil
      if row.spell and not swap and not waiting[row.name] and not row.bgReads and row.member.connected~=false
          and not (camp and (camp.campSwap or Schedule.campCovered(camp,family))) then
        if not row.isPlayer and row.guid and row.unit and not row.rosterName then
          row.rosterName=Casting.CombatRosterName(g,row)
        end
        if row.isPlayer or row.rosterName then row.combatSpell=row.spell end
      end
    end
  end
  return cache.groups
end

local function skin(frame,alpha)
  frame:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
  frame:SetBackdropColor(0.10,0.10,0.11,alpha)
  frame:SetBackdropBorderColor(0,0,0,1)
end

local function font(owner,size,justify)
  local label=owner:CreateFontString(nil,"OVERLAY","GameFontNormal")
  local ok,loaded=pcall(label.SetFont,label,FONT,size,"OUTLINE")
  if not ok or loaded==false then label:SetFont(_G.STANDARD_TEXT_FONT,size,"OUTLINE") end
  label:SetJustifyH(justify)
  label:SetWordWrap(false)
  return label
end

local function createRow(pane,index)
  local row={slots={}}
  local cast=SecureCast.new({live=true,createFrame=pane.create,parent=pane.frame,backdrop=true,secureHover=true,
    pickAction=function(index) if index==1 then return pickCast(_G,row.data) end end})
  local button=cast.btn
  button:SetHeight(HEIGHT)
  button:SetPoint("TOPLEFT",pane.frame,"TOPLEFT",1,-HEADER-(index-1)*HEIGHT)
  skin(button,0.92)
  button:RegisterForClicks("LeftButtonUp")
  button:SetAttribute("useOnKeyDown",false)
  local name=font(button,10,"LEFT")
  name:SetPoint("LEFT",button,"LEFT",5,0)
  row.button,row.name=button,name
  for i,family in ipairs(FAMILIES) do
    local border=button:CreateTexture(nil,"BACKGROUND")
    border:SetSize(21,21)
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",border,"TOPLEFT",1,-1); icon:SetPoint("BOTTOMRIGHT",border,"BOTTOMRIGHT",-1,1)
    icon:SetTexture(Flavor.Blessing(family).icon); icon:SetTexCoord(0.08,0.92,0.08,0.92)
    local timer=font(button,9,"CENTER"); timer:SetPoint("CENTER",border,"CENTER",0,0)
    row.slots[family]={border=border,icon=icon,timer=timer}
  end
  button:SetScript("OnEnter",function()
    button:SetBackdropBorderColor(unpack(ACCENT))
  end)
  local function clearHover() button:SetBackdropBorderColor(0,0,0,1) end
  button:SetScript("OnLeave",clearHover)
  button:SetScript("OnHide",clearHover)
  _G.SecureHandlerSetFrameRef(pane.frame,"pbf-row-"..index,button)
  return row
end

local paintTimer = WidgetVM.paintTimer

local function prepareCombatRow(pane,row,model)
  if not _G.RegisterStateDriver then return end
  local spell=model and model.combatSpell
  local name=spell and not model.isPlayer and model.rosterName or nil
  if row.preparedSpell==spell and row.preparedName==name then return end
  local button=row.combatButton
  if not button then
    local main=row.button
    button=pane.create("Button",nil,main,"SecureActionButtonTemplate")
    button:SetAllPoints(main)
    button:SetFrameLevel(main:GetFrameLevel()+3)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown",false)
    button:SetScript("OnEnter",main:GetScript("OnEnter"))
    button:SetScript("OnLeave",main:GetScript("OnLeave"))
    button:SetScript("OnHide",main:GetScript("OnHide"))
    button:Hide()
    _G.RegisterStateDriver(button,"visibility","[combat] show; hide")
    row.combatButton=button
  end
  if name and not row.roster then row.roster=SecureCast.CombatRoster(pane.create,button,1) end
  if row.roster and name~=row.preparedName then row.roster:SetAttribute("nameList",name or "") end
  button:SetAttribute("pbf-group-cast-1",name and true or nil)
  button:SetAttribute("unit1",spell and model.isPlayer and "player" or nil)
  button:SetAttribute("spell1",spell)
  button:SetAttribute("type1",spell and "spell" or nil)
  row.preparedSpell,row.preparedName=spell,name
end

local function paintRow(pane,row,model)
  local button=row.button
  prepareCombatRow(pane,row,model)
  if not model then row.data=nil; button:Hide(); return end
  if row.data~=model then
    setText(row.name,model.displayName)
    setText(pane.measure,model.displayName)
    model.labelWidth=math.ceil(pane.measure:GetStringWidth())
  end
  local tone=model.spell and (model.isPlayer or model.guid) and 0.94 or 0.69
  if row.tone~=tone then row.name:SetTextColor(tone,tone,tone); row.tone=tone end
  local updateBorders=not row.data or row.assigned~=model.assigned
  row.data,row.assigned=model,model.assigned
  for _,family in ipairs(FAMILIES) do
    local slot,buff=row.slots[family],model.buffs[family]
    local state=model.bgReads and model.bgReads[family]
    local alive=buff~=nil or state=="present"
    if slot.alive~=alive then
      slot.icon:SetAlpha(alive and 1 or 0.37)
      slot.icon:SetDesaturated(not alive)
      slot.alive=alive
    end
    local assigned=model.assigned==family
    if updateBorders then
      if assigned then slot.border:SetColorTexture(unpack(ACCENT))
      else slot.border:SetColorTexture(0,0,0,1) end
    end
    local left=buff and buff.remaining
    paintTimer(slot.timer,left,left and pane.timerColor(left,buff.isGreater),
      not model.readable and not model.bgReads and "?" or "")
  end
  button:Show()
end

function Flyout.Attach(create,anchor,state,title,timerColor)
  local anchorFrame=anchor.button
  local frame=create("Frame",nil,anchorFrame,"SecureFrameTemplate,BackdropTemplate")
  frame:SetFrameStrata(anchorFrame:GetFrameStrata())
  frame:SetClampedToScreen(true); frame:EnableMouse(true)
  frame:SetSize(MIN_NAME_WIDTH+SLOT_WIDTH*3+SLOT_START,HEADER); skin(frame,0.95)
  local pane={frame=frame,anchor=anchorFrame,create=create,rows={},headings={},title=title,timerColor=timerColor}
  local header=font(frame,10,"LEFT")
  header:SetPoint("TOPLEFT",frame,"TOPLEFT",6,-6); header:SetTextColor(unpack(ACCENT)); setText(header,title)
  pane.header=header
  pane.measure=font(frame,10,"LEFT"); pane.measure:Hide()
  for i,caption in ipairs({"W","M","K"}) do
    local label=font(frame,9,"CENTER")
    label:SetWidth(SLOT_WIDTH)
    label:SetTextColor(0.74,0.76,0.78); label:SetText(caption)
    pane.headings[i]=label
  end
  anchor.flyout=pane
  _G.SecureHandlerSetFrameRef(anchorFrame,"pbf-flyout",frame)
  _G.SecureHandlerSetFrameRef(anchorFrame,"pbf-state",state)
  _G.SecureHandlerWrapScript(anchorFrame,"OnEnter",anchorFrame,ENTER)
  local outsideFor=0
  frame:SetScript("OnHide",function() outsideFor=0 end)
  frame:SetScript("OnUpdate",function(owner,elapsed)
    -- Secure auto-hide can discard its registration if the flyout changes size or position.
    if _G.InCombatLockdown() or plain(_G,anchorFrame:IsMouseOver())~=false or plain(_G,owner:IsMouseOver())~=false then
      outsideFor=0
      return
    end
    outsideFor=outsideFor+elapsed
    if outsideFor>=CLOSE_DELAY then owner:Hide() end
  end)
  frame:Hide()
  return pane
end

function Flyout.Refresh(pane,models)
  local frame,anchor=pane.frame,pane.anchor
  local size=models and #models or 0
  local nameWidth=MIN_NAME_WIDTH
  for i=1,size do
    if not pane.rows[i] then pane.rows[i]=createRow(pane,i) end
    paintRow(pane,pane.rows[i],models[i])
    nameWidth=math.max(nameWidth,models[i].labelWidth)
  end
  nameWidth=math.min(nameWidth,MAX_NAME_WIDTH)
  local width=nameWidth+SLOT_WIDTH*3+SLOT_START
  if pane.width~=width then
    frame:SetWidth(width)
    for i,heading in ipairs(pane.headings) do
      heading:ClearAllPoints()
      heading:SetPoint("TOPLEFT",frame,"TOPLEFT",nameWidth+SLOT_START+(i-1)*SLOT_WIDTH,-6)
    end
    pane.width=width
  end
  for i=1,size do
    local row=pane.rows[i]
    if row.width~=width then
      row.button:SetWidth(width-2)
      row.name:SetWidth(nameWidth)
      for slot,family in ipairs(FAMILIES) do
        row.slots[family].border:ClearAllPoints()
        row.slots[family].border:SetPoint("LEFT",row.button,"LEFT",nameWidth+SLOT_START+(slot-1)*SLOT_WIDTH,0)
      end
      row.width=width
    end
  end
  for i=size+1,#pane.rows do paintRow(pane,pane.rows[i],nil) end
  if pane.size~=size then
    frame:SetAttribute("pbf-count",size)
    frame:SetHeight(HEADER+HEIGHT*size+1)
    pane.size=size
  end
  local right=anchor:GetRight()
  local root=_G.UIParent
  local useLeft=right and root and right+width>root:GetWidth()*root:GetEffectiveScale()/anchor:GetEffectiveScale()
  if useLeft~=pane.useLeft or not pane.positioned then
    frame:ClearAllPoints()
    if useLeft then frame:SetPoint("TOPRIGHT",anchor,"TOPLEFT",-1,0)
    else frame:SetPoint("TOPLEFT",anchor,"TOPRIGHT",1,0) end
    pane.useLeft,pane.positioned=useLeft,true
  end
  if size==0 then frame:Hide() end
end

-- Only paint text and textures. Secure rows, targeting and anchors stay frozen.
function Flyout.Countdown(pane,elapsed)
  for _,row in ipairs(pane.rows) do
    local model=row.data
    if model then
      for family,buff in pairs(model.buffs) do
        local slot=row.slots[family]
        local left=buff.remaining-elapsed
        if model.member.timersLost or left<=0 then
          if slot.alive then
            paintTimer(slot.timer)
            slot.alive=false
            slot.icon:SetAlpha(0.37)
            slot.icon:SetDesaturated(true)
          end
        else
          paintTimer(slot.timer,left,pane.timerColor(left,buff.isGreater))
        end
      end
    end
  end
end

function Flyout.SetCombat(pane,inCombat)
  if pane.inCombat==inCombat then return end
  pane.inCombat=inCombat
  setText(pane.header,inCombat and "Buffs last seen" or pane.title)
  for _,row in ipairs(pane.rows) do
    if row.tone then
      local tone=inCombat and not row.preparedSpell and 0.5 or row.tone
      row.name:SetTextColor(tone,tone,tone)
    end
  end
end

if ns then ns.Blessings.ClassFlyout=Flyout end
return Flyout
