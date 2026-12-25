local _, ns = ...
local GridEdit = {}

local function indexOf(valid,current)
  for i,value in ipairs(valid) do if value==current then return i end end
  return 1
end

function GridEdit.nextFamily(current,valid,taken,dir)
  taken=taken or {}; dir=dir or 1
  local count=#(valid or {}); if count==0 then return current end
  local index=indexOf(valid,current)
  for _=1,count do
    index=index+dir
    if index>count then index=1 elseif index<1 then index=count end
    local candidate=valid[index]
    if candidate==false or not taken[candidate] then return candidate end
  end
  return current
end

if ns then ns.Blessings=ns.Blessings or {}; ns.Blessings.GridEdit=GridEdit end
return GridEdit
