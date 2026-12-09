-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fictional game-resource state only. No physical firearm simulation.
-- Inspired by the OpenRW separation of equipped weapon, shot and inventory.
local M={capacity=8,reloadSeconds=1.4,ammoId='lc_ammo'}
function M.count(value)
    if type(value)~='number' or value~=value or value==math.huge or value==-math.huge then return 0 end
    return math.floor(math.max(0,math.min(M.capacity,value)))
end
function M.planReload(loaded,items)
    local missing=M.capacity-M.count(loaded)
    local plan,total={},0
    for _,item in ipairs(items) do
        if missing<=0 then break end
        local take=math.min(missing,math.max(0,item.count))
        if take>0 then
            plan[#plan+1]={item=item,count=take}
            missing=missing-take; total=total+take
        end
    end
    return plan,total
end
function M.spend(loaded)
    loaded=M.count(loaded)
    if loaded==0 then return 0,false end
    return loaded-1,true
end
return M
