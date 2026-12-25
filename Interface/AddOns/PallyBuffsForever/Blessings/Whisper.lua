local _, ns = ...
local Rules = require and require("Blessings.Rules") or ns.Blessings.Rules
local Interop = require and require("Blessings.Interop") or ns.Blessings.Interop
local Roster = require and require("Roster") or ns.Blessings.Roster
local SpecDetect = require and require("SpecDetect") or ns.Blessings.SpecDetect

local Whisper = {}
local B = Rules.BLESSING
local blessingOrder = {B.KINGS, B.MIGHT, B.WISDOM}
local blessingNames = {[B.KINGS]="Kings", [B.MIGHT]="Might", [B.WISDOM]="Wisdom"}
local ranks = {{key="greater",label="Greater"}, {key="regular",label="Single"}}
local brand, ask = "[Pally Buffs Forever] ", "Hey! Can you cover "
local MAX_CHAT_BYTES, MESSAGE_INTERVAL = 255, 0.4

local function add(reports, entries, rank, recipient)
  for _, entry in ipairs(entries or {}) do
    local report = reports[entry.paladin]
    if report and blessingNames[entry.family] then
      local labels = report[rank][entry.family] or {}
      labels[recipient] = true
      report[rank][entry.family] = labels
    end
  end
end

local function sorted(labels)
  local names={}
  for name in pairs(labels) do names[#names+1]=name end
  table.sort(names)
  return names
end

local function list(names,first,last)
  if first==last then return names[first] end
  return table.concat(names,", ",first,last-1).." and "..names[last]
end

local function formatReport(report,classes,count)
  local groups={}
  for _,rank in ipairs(ranks) do
    for _,family in ipairs(blessingOrder) do
      local labels=report[rank.key][family]
      if labels then
        local names=sorted(labels)
        local greater=rank.key=="greater"
        local prefix=rank.label.." "..blessingNames[family].." on "
        if greater and count>1 and #names>=count-1 then
          local missing,matched=nil,0
          for name in pairs(classes) do
            if labels[name] then matched=matched+1 else missing=name end
          end
          if matched==#names and not missing then names={"every class"}
          elseif matched==#names and count>=4 and not next(report.regular) then
            for f,set in pairs(report.greater) do
              if f~=family and set[missing] and #sorted(set)==1 then
                local job=prefix.."every class except "..missing..", and Greater "..blessingNames[f]
                return {brand..ask..job.." on "..(missing=="Paladins" and "us" or missing).."?"}
              end
            end
          end
        end
        groups[#groups+1]={prefix=prefix,names=names,greater=greater}
      end
    end
  end
  if #groups==0 then return end
  -- Keep related jobs together. Split oversized groups only between
  -- names and repeat the blessing on each continuation. Lua counts bytes.
  local parts={}
  for i,g in ipairs(groups) do
    g.join=i==1 and "" or g.greater and ", and " or " "
    g.suffix=g.greater and groups[i+1] and groups[i+1].greater and ""
      or (g.greater or i==1) and "?" or "."
    g.job=g.prefix..list(g.names,1,#g.names)..g.suffix
    parts[i]=g.join..g.job
  end
  local full=brand..ask..table.concat(parts)
  if #full<=MAX_CHAT_BYTES then return {full} end
  local lines,line={},ask
  local limit=MAX_CHAT_BYTES-#brand-#"40/40 "
  local function flush()
    lines[#lines+1],line=line,""
    limit=MAX_CHAT_BYTES-#"[PBF] 40/40 "
  end
  for _,g in ipairs(groups) do
    if #line+#g.join+#g.job>limit and line~=ask then flush() end
    if #line+#g.job<=limit then
      line=line..(line=="" and "" or g.join)..g.job
    else
      local first=1
      for i,name in ipairs(g.names) do
        if #line+#g.prefix+#list(g.names,first,i)+1>limit then
          line=line..g.prefix..list(g.names,first,i-1).."."
          flush()
          first=i
        end
      end
      line=line..g.prefix..list(g.names,first,#g.names)..g.suffix
    end
  end
  flush()
  for i,body in ipairs(lines) do
    lines[i]=(i==1 and brand or "[PBF] ")..i.."/"..#lines.." "..body
  end
  return lines
end

function Whisper.build(target, rows, viewer, partners)
  local classes,count={},0
  local byPaladin = {}
  for _, row in ipairs(rows) do
    local name = Interop.wireSafe(row.character_name)
    if not row.bench and row.class then classes[row.class]=true end
    if name and name~=viewer and not (partners and partners[name]) and not row.isPlayer and row.class=="PALADIN" and row.connected and not row.bench then
      byPaladin[name]={name=name,guid=row.guid,unit=row.unit,greater={},regular={}}
    end
  end
  for _, group in ipairs(Rules.GROUPS) do
    local label=group.label.."s"
    if classes[group.class] then
      classes[group.class],classes[label]=nil,true
      count=count+1
    end
    add(byPaladin,(target.greaters or {})[group.class],"greater",label)
  end
  for member, entries in pairs(target.singles or {}) do
    local name = Interop.wireSafe(member)
    if name then add(byPaladin,entries,"regular",name) end
  end

  local reports = {}
  for _, report in pairs(byPaladin) do
    report.lines=formatReport(report,classes,count)
    if report.lines then
      reports[#reports+1] = report
    end
  end
  table.sort(reports,function(a,b) return a.name<b.name end)
  return reports
end

local function whisperAddress(globals, report)
  local unit = report.unit
  if report.guid then unit=Roster.unitForGUID(globals,report.guid) end
  if not (unit and globals.UnitIsConnected and SpecDetect.plain(globals,globals.UnitIsConnected(unit))==true) then return end

  local display = globals.GetUnitName and Interop.wireSafe(globals.GetUnitName(unit,true))
  if display and display~=globals.UNKNOWNOBJECT then
    if display==report.name then return display end
    return
  end
  if SpecDetect.unitName(globals,unit)~=report.name then return end

  -- Forever's native full-name helper preserves its surname separator.
  local fullName = globals.NameUtil and globals.NameUtil.GetUnmodifiedUnitFullName
  if not fullName then return report.name end
  local ok, name = pcall(fullName,unit)
  if ok then return Interop.wireSafe(name) end
end

function Whisper.send(globals, reports, canContinue, onComplete)
  local chat = globals.C_ChatInfo
  local send = (chat and chat.SendChatMessage) or globals.SendChatMessage
  local after = globals.C_Timer and globals.C_Timer.After
  if not send or not after then
    onComplete(0,"unavailable")
    return false
  end

  local reportIndex, lineIndex, completed = 1, 1, 0
  local function sendNext()
    if not canContinue() then onComplete(completed,"stopped"); return end
    if chat and chat.InChatMessagingLockdown and SpecDetect.plain(globals,chat.InChatMessagingLockdown())~=false then
      onComplete(completed,"blocked")
      return
    end
    local report = reports[reportIndex]
    local address = report and whisperAddress(globals,report)
    while report and not address do
      reportIndex,lineIndex = reportIndex+1,1
      report = reports[reportIndex]
      address = report and whisperAddress(globals,report)
    end
    if not report then onComplete(completed); return end

    local ok, accepted = pcall(send,report.lines[lineIndex],"WHISPER",nil,address)
    if not ok or SpecDetect.plain(globals,accepted)==false then onComplete(completed,"blocked"); return end
    if lineIndex==#report.lines then
      reportIndex,lineIndex,completed = reportIndex+1,1,completed+1
    else
      lineIndex = lineIndex+1
    end
    if reports[reportIndex] then after(MESSAGE_INTERVAL,sendNext)
    else onComplete(completed) end
  end
  sendNext()
  return true
end

if ns then ns.Blessings = ns.Blessings or {}; ns.Blessings.Whisper = Whisper end
return Whisper
