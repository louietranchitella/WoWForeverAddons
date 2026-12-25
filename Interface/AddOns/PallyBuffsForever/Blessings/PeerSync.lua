local _,ns=...
local Sync=require and require("Blessings.PallyPowerSync") or ns.Blessings.PallyPowerSync
local Rules=require and require("Blessings.Rules") or ns.Blessings.Rules
local Solver=require and require("Blessings.Solver") or ns.Blessings.Solver
local LiveAuras=require and require("Blessings.LiveAuras") or ns.Blessings.LiveAuras
local Peer={}
local families=Rules.ACTIVE_FAMILIES
local alphabet="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local numbers={}
for i=1,#alphabet do numbers[alphabet:sub(i,i)]=i-1 end
local function digit(n) return alphabet:sub(n+1,n+1) end
local function bit(n,i) return math.floor(n/2^i)%2==1 end
local specs={Holy="H",Protection="P",Retribution="R"}
local builds={H="Holy",P="Protection",R="Retribution"}

-- C1 reports identify only the sender's blessing equivalents and remaining
-- seconds. No target field, assignment authority, whispers or saved state.
function Peer.receiveCamp(rows,msg,sender,channel,now)
  local mask,seconds=msg:match("^C1([0-7]):(%d%d?%d?%d?%d?)$")
  if not mask then return false end
  mask,seconds=tonumber(mask),tonumber(seconds)
  if (mask==0)~=(seconds==0) or seconds>86400 then return false end
  local guid,ch=Sync.campSender(rows,sender,channel)
  return LiveAuras.reportCamp(guid,ch,mask,seconds,now)
end

function Peer.shareCamp(core,rows,live,now,channel)
  local state=core.campShare
  local mask,seconds=LiveAuras.ownCamp(live,core.viewer)
  if not state and mask==0 then return end
  local recipient
  if channel then
    for _,row in ipairs(rows) do
      if not row.isPlayer and row.class=="PALADIN" and row.connected~=false then recipient=true; break end
    end
  end
  if not recipient then core.campShare=nil; return end
  if not state or state.channel~=channel then
    if mask==0 then core.campShare=nil; return end
    state={channel=channel}
    core.campShare=state
  end
  local expires=now+seconds
  local changed=mask~=state.mask or math.abs(expires-(state.expires or 0))>2
  -- Refresh while a camp is active so late joins and lost messages recover.
  if state.retry then
    if now<state.retry then return end
  elseif not changed and now-state.sentAt<30 then return end
  local sent=Sync.sendPeer("C1"..mask..":"..seconds)
  if sent and mask==0 then core.campShare=nil; return end
  if sent then
    state.mask,state.expires,state.sentAt,state.retry=mask,expires,now,nil
  else state.retry=now+5 end
  local timer=core.globals.C_Timer
  local due=state.retry or now+30
  if timer and timer.After and (not state.pending or due<state.pending) then
    state.pending=due
    local function tick()
      if core.campShare~=state or state.pending~=due then return end
      due=state.retry or state.sentAt+30
      local delay=due-core.globals.GetTime()
      if delay>0 then state.pending=due; timer.After(delay,tick); return end
      state.pending=nil
      core:Refresh("camp-sync")
    end
    timer.After(due-now,tick)
  end
end

-- Advertise only our own spellbook and talents. Manual clients announce
-- presence but do not participate in automatic assignment exchange.
local function hello(row,auto)
  if not auto then return "M1" end
  local mask,auras=0,0
  for i,f in ipairs(families) do
    if row.normalKnown and row.normalKnown[f] then mask=mask+2^(i-1) end
    if row.greaterKnown and row.greaterKnown[f] then mask=mask+2^(i+2) end
  end
  for i=1,6 do if row.auraKnown and row.auraKnown[i] then auras=auras+2^(i-1) end end
  return "A1"..digit(mask)..digit(auras)..math.min(2,row.wisdomRank or 0)
    ..math.min(5,row.mightRank or 0)..(specs[row.spec] or "?")
end

local function capabilities(msg)
  local mask,auras=numbers[msg:sub(3,3)],numbers[msg:sub(4,4)]
  local c={normalKnown={},greaterKnown={},auraKnown={},spec=builds[msg:sub(7)],
    wisdomRank=tonumber(msg:sub(5,5)),mightRank=tonumber(msg:sub(6,6)),capsKnown=true,capsSource="PBF"}
  for i,f in ipairs(families) do
    c.normalKnown[f],c.greaterKnown[f]=bit(mask,i-1),bit(mask,i+2)
  end
  c.canKings=c.normalKnown[4] or c.greaterKnown[4]
  c.impWisdom,c.impMight=c.wisdomRank>0,c.mightRank>0
  for i=1,6 do c.auraKnown[i]=bit(auras,i-1) end
  return c
end

-- A capability announcement alone cannot tell us who actually got this
-- plan. Acknowledge the decoded packet so Whisper can skip those peers.
local function trackPlan(state,packet)
  if state.tracked==packet then return end
  local stamp=0
  for i=1,#packet do stamp=(stamp*131+packet:byte(i))%2147483647 end
  state.tracked,state.receipt,state.confirmed=packet,("R1%08x"):format(stamp),{}
  state.ackAt=nil
end

function Peer.receive(state,msg,sender,channel,viewer,now)
  if not state or type(msg)~="string" or #msg>255 then return false end
  local member=Sync.peerSender(sender,channel,viewer)
  if not member then return false end
  if msg==state.receipt and member.caps and state.partners[member.name] then
    state.confirmed[member.name]=true
    return true,false
  end
  local request=msg:sub(1,2)=="Q1"
  if request then msg="A1"..msg:sub(3) end
  if msg=="M1" or msg:match("^A1[%w_%-][%w_%-][0-2][0-5][HPR?]$") then
    local changed=member.hello~=msg or not member.nativeAt or now-member.nativeAt>90
    member.nativeAt,member.seenAt=now,now
    if (changed or request) and state.confirmed then state.confirmed[member.name]=nil end
    if changed then
      member.hello=msg
      member.caps=msg~="M1" and capabilities(msg) or nil
    end
    -- A reloaded client may have exactly the same spellbook as before.
    -- Only queries request replies, so replies cannot echo.
    if request and (not member.requested or now-member.requested>=2) then
      state.reply,member.requested=true,now
      if state.driver==viewer then state.sentAt=nil end
      return true,true
    end
    return true,changed
  end
  if member.name~=state.driver or not member.caps or not state.header
      or msg:sub(1,#state.header)~=state.header or #msg~=#state.header+6*#state.rows
      or msg:find("[^%w_%-]") then return false end
  local changed=msg~=state.received
  if changed then
    local target,auras=Peer.decode(state,msg)
    if not target then return false end
    state.received,state.target,state.auras=msg,target,auras
    trackPlan(state,msg)
  end
  state.confirmed[member.name]=true
  state.receivedAt,state.retryAt=now,nil
  if not state.ackAt or now-state.ackAt>=2 then
    state.ackAt=now
    Sync.sendPeer(state.receipt)
  end
  return true,changed
end

-- Six printable characters per recipient. Three caster indices (0 absent,
-- 63 uncovered), Greater and pin flags, priority order, and subgroup aura.
-- A 40-player plan fits in one message, so partial plans never apply.
local function priority(order)
  local n=0
  for _,family in ipairs(order) do
    for i,f in ipairs(families) do if family==f then n=n*4+i end end
  end
  return digit(n)
end

local function encode(state,target,auras,opts)
  local parts={state.header}
  local gaps={}
  for _,gap in ipairs(target.uncovered) do
    gaps[gap.player]=gaps[gap.player] or {}
    gaps[gap.player][gap.family]=true
  end
  for _,row in ipairs(state.rows) do
    local name,flags=row.character_name,0
    for i,f in ipairs(families) do
      local owner=gaps[name] and gaps[name][f] and 63 or 0
      for _,entry in ipairs(target.perPlayer[name] or {}) do
        if entry.family==f then
          owner=state.index[entry.paladin]
          if entry.via=="greater" then flags=flags+2^(i-1) end
          if entry.pinned then flags=flags+2^(i+2) end
        end
      end
      parts[#parts+1]=digit(owner)
    end
    parts[#parts+1]=digit(flags)..priority(Rules.wishlist(row,opts))..digit(auras[name] or 0)
  end
  return table.concat(parts)
end

function Peer.decode(state,msg)
  local target={perPlayer={},greaters={},singles={},uncovered={},rejectedPins={},autoPins={},
    managedTargets={},managedClasses={},orders={},profile=state.profile}
  local auras,lanes,counts={},{},{}
  local casterCount=0
  for _ in pairs(state.casters) do casterCount=casterCount+1 end
  local pos=#state.header
  for _,row in ipairs(state.rows) do
    local name,class=row.character_name,row.class
    local totals=counts[class] or {size=0}
    totals.size=totals.size+1
    counts[class]=totals
    local flags,code,aura=numbers[msg:sub(pos+4,pos+4)],numbers[msg:sub(pos+5,pos+5)],numbers[msg:sub(pos+6,pos+6)]
    if aura>6 or (aura>0 and not state.casters[name]) then return end
    if aura>0 then auras[name]=aura end
    local order,wanted,used={}, {}, {}
    while code>0 do
      local family=families[code%4]
      if not family or wanted[family] then return end
      wanted[family]=true
      table.insert(order,1,family)
      code=math.floor(code/4)
    end
    target.orders[name]=order
    target.managedTargets[name],target.managedClasses[class]=true,true
    local pin=state.pins[name]
    local entries={}
    local pinned
    for i,f in ipairs(families) do
      local owner=numbers[msg:sub(pos+i,pos+i)]
      local greater,locked=bit(flags,i-1),bit(flags,i+2)
      local pal=state.rows[owner]
      local caster=pal and pal.character_name
      local caps=state.casters[caster]
      if owner~=0 and wanted[f] then wanted[f]="reported" end
      if owner==0 or owner==63 then
        if greater or locked then return end
        if owner==63 then
          if not wanted[f] then return end
          target.uncovered[#target.uncovered+1]={player=name,family=f,reason="No available caster for this priority."}
        end
      else
        local extra=not wanted[f] and not locked
        if extra and (not greater or casterCount<3 or #order<2 or state.profile~="Raid") then return end
        if not caps or used[caster] or (locked and (greater or pinned)) then return end
        if (caster==state.viewer or state.partners[caster]) and not caps[greater and "greater" or "normal"][f] then return end
        if pin and pin.family==f then
          if greater or (pin.paladin and pin.paladin~=caster) then return end
          locked=true
        end
        if locked then pinned=f end
        used[caster]=true
        local entry={family=f,paladin=caster,via=greater and "greater" or "single",
          improved=caps.improved[f]>0,pinned=locked or nil,extra=extra or nil}
        entries[#entries+1]=entry
        if not greater then
          totals[f]=totals[f] or {}
          totals[f][caster]=(totals[f][caster] or 0)+1
          target.singles[name]=target.singles[name] or {}
          table.insert(target.singles[name],entry)
        elseif not lanes[class] then
          target.greaters[class]=target.greaters[class] or {}
          table.insert(target.greaters[class],entry)
        end
      end
      -- A Greater must agree across every recipient of that class.
      local lane=greater and caster or false
      if lanes[class] and lanes[class][f]~=lane then return end
    end
    if pin and pinned~=pin.family then return end
    -- Missing priorities must be explicitly marked uncovered. A partial
    -- plan must never make the follower show Fully Buffed.
    local slots=casterCount-(pinned and 1 or 0)
    for _,f in ipairs(order) do
      if f~=pinned and slots>0 then
        if wanted[f]~="reported" then return end
        slots=slots-1
      end
    end
    if not lanes[class] then
      lanes[class]={[0]=false,[1]=false,[4]=false}
      for _,e in ipairs(target.greaters[class] or {}) do lanes[class][e.family]=e.paladin end
    end
    if #entries>0 then target.perPlayer[name]=entries end
    pos=pos+6
  end
  if not next(target.perPlayer) and #target.uncovered==0 then return end
  for name,entries in pairs(target.singles) do
    local totals=counts[state.rows[state.index[name]].class]
    for _,entry in ipairs(entries) do
      if not entry.pinned and totals[entry.family][entry.paladin]<totals.size then
        table.insert(target.autoPins,{player=name,family=entry.family,paladin=entry.paladin,reason="Individual class assignment"})
      end
    end
  end
  for name,id in pairs(state.locks) do if state.casters[name] then auras[name]=id end end
  return target,auras
end

-- Index by GUID, independent of party slots and realm display names.
local function roster(state,rows)
  local sorted,index,casters={},{},{}
  if #rows>40 then return end
  for i,row in ipairs(rows) do
    if not row.guid and not row.character_name then return end
    sorted[i]=row
  end
  table.sort(sorted,function(a,b) return (a.guid or a.character_name)<(b.guid or b.character_name) end)
  local stamp=0
  for i,row in ipairs(sorted) do
    local name=row.character_name
    if index[name] then return end
    index[name]=i
    if row.class=="PALADIN" and row.connected~=false and not row.bench then casters[name]=Solver.paladinCaps(row) end
    local id=(row.guid or name).."|"..row.class.."|"..(row.group_number or 1)..(row.connected==false and "-" or "+")
    for j=1,#id do stamp=(stamp*131+id:byte(j))%2147483647 end
  end
  state.rows,state.index,state.casters=sorted,index,casters
  return ("P1%08x"):format(stamp)
end

local function forget(state)
  state.tracked,state.receipt,state.confirmed=nil,nil,nil
  state.received,state.receivedAt,state.target,state.auras=nil,nil,nil,nil
  state.packet,state.sentAt,state.retryAt=nil,nil,nil
end

-- Full roster scans only. Keep peer information on the existing presence
-- records so a departure, GUID replacement or channel change evicts it.
function Peer.prepare(state,members,rows,viewer,db,now,advertise)
  if not members or not next(members) then return end
  state=state or {}
  state.nextCheck=nil
  local me,byName=nil,{}
  for _,row in ipairs(rows) do
    byName[row.character_name]=row
    if row.character_name==viewer then me=row end
  end
  if not me then return end
  local auto=db.blessingMode=="Auto"
  local msg=hello(me,auto)
  local retry=state.retryAt and now>=state.retryAt
  if advertise and (msg~=state.hello or state.reply or retry or now-(state.helloAt or 0)>=30) then
    if state.helloAttempt and now-state.helloAttempt<1 and state.hello==msg then
      state.nextCheck=state.helloAttempt+1
    else
      state.helloAttempt=now
      local query=auto and (retry or not state.hello or state.hello=="M1")
      if Sync.sendPeer(query and "Q1"..msg:sub(3) or msg) then
        state.hello,state.helloAt,state.reply=msg,now,nil
        if retry then state.retryAt=now+15 end
      else
        state.nextCheck=now+3
        if retry then state.retryAt=state.nextCheck end
      end
    end
  end
  local known,partners,legacy={},{},{}
  for key,member in pairs(members) do
    if auto and member.caps and member.nativeAt and now-member.nativeAt<=90 then
      local row=byName[member.name]
      for field,value in pairs(member.caps) do row[field]=value end
      known[key],partners[member.name]=member.nativeAt,member.caps.normalKnown
      if member.activeSince and now-member.activeSince>=3 then legacy[member.name]=true end
    elseif auto and member.seenAt and now-member.seenAt<=90 then
      -- Presence alone does not mean another client received a plan.
      -- Allow a short handshake window, then trust named live casts.
      local ready=(member.activeSince or member.nativeAt or now)+3
      if now>=ready then legacy[member.name]=true
      else state.nextCheck=math.min(state.nextCheck or ready,ready) end
    end
  end
  local driver=next(known) and Sync.driverName(rows,viewer,now,known)
  if driver~=state.driver or (state.receivedAt and now-state.receivedAt>90) then forget(state) end
  if state.confirmed then
    for name in pairs(state.confirmed) do if not partners[name] then state.confirmed[name]=nil end end
  end
  state.viewer,state.driver,state.partners,state.legacy=viewer,driver,partners,legacy
  return state
end

function Peer.resolve(state,rows,db,profile,target,auras,now,advertise)
  if not state or not state.driver then return target,auras end
  if state.source~=target then
    local header=roster(state,rows)
    if not header then return target,auras end
    if header~=state.header then forget(state) end
    state.header,state.source,state.packet=header,target,nil
    state.profile,state.pins,state.locks=profile,db.blessingOverrides or {},db.auraLocks or {}
    if state.received then
      state.target,state.auras=Peer.decode(state,state.received)
      if not state.target then forget(state) end
    end
  end
  if state.driver~=state.viewer then
    if state.target then return state.target,state.auras,"PBF · Following "..state.driver end
    state.retryAt=state.retryAt or now+3
    state.nextCheck=math.min(state.nextCheck or state.retryAt,state.retryAt)
    return target,auras,nil
  end
  if advertise then
    state.packet=state.packet or encode(state,target,auras,{profile=profile,priorities=db.priorities})
    if state.packet~=state.sent or not state.sentAt or now-state.sentAt>=30 then
      if state.attempt and now-state.attempt<1 then state.nextCheck=state.attempt+1
      else
        state.attempt=now
        if Sync.sendPeer(state.packet) then
          trackPlan(state,state.packet)
          state.sent,state.sentAt=state.packet,now
        else state.nextCheck=now+3 end
      end
    end
  end
  if state.sent==state.packet and state.sentAt and now-state.sentAt<=90 then
    return target,auras,"PBF · Sharing plan"
  end
  return target,auras
end

if ns then ns.Blessings.PeerSync=Peer end
return Peer
