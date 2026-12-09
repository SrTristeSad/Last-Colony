-- SPDX-License-Identifier: GPL-3.0-or-later
local M={baseHealth=60,reinforcedHealth=120}
M.doors={lc_shelter_door_a=true,lc_shelter_door_b=true}
M.panels={lc_shelter_panel_a='lc_shelter_door_a',lc_shelter_panel_b='lc_shelter_door_b'}
M.cost={ingredients={{id='lc_scrap',count=2,name='Metal scrap'},{id='lc_cloth',count=1,name='Cloth'}}}
M.damage={lc_infected_a=8,lc_infected_b=6,lc_infected_c=13}
function M.new()
    return {health=M.baseHealth,reinforced=false}
end
function M.restore(data)
    local s=M.new()
    if type(data)~='table' or type(data.health)~='number' or data.health~=data.health then return s end
    s.reinforced=data.reinforced==true
    s.health=math.max(0,math.min(s.reinforced and M.reinforcedHealth or M.baseHealth,data.health))
    if s.health==0 then s.reinforced=false end
    return s
end
function M.reinforce(s)
    if s.health<=0 or s.reinforced then return false end
    s.health=math.min(M.reinforcedHealth,s.health+60)
    s.reinforced=true
    return true
end
function M.release(s)
    if not s.reinforced then return false end
    s.reinforced=false
    s.health=math.min(s.health,M.baseHealth)
    return true
end
function M.hit(s,id)
    local damage=M.damage[id]
    if not damage or s.health<=0 then return false end
    s.health=math.max(0,s.health-damage)
    if s.health==0 then s.reinforced=false end
    return true
end
return M
