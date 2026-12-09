-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure encounter planning, independent of the engine. Positions are metres
-- on the authored fixture's unobstructed northern lawn, not traffic lanes.
local M={}
local sites={{12,31,.2},{25,30,.2},{33,45,.2},{13,48,.2},{48,48,.2},{28,52,.2}}
local variants={'lc_infected_a','lc_infected_a','lc_infected_b','lc_infected_c'}
local supplies={
    lc_supply_crate_a={{'lc_canned_food',1,2},{'lc_water_bottle',1,2},{'lc_bandage',1,2},{'lc_cloth',1,3}},
    lc_supply_crate_b={{'lc_scrap',1,3},{'lc_components',1,2},{'lc_ammo',2,6},{'lc_repair_kit',1,1}},
}
M.crates={'lc_supply_crate_a','lc_supply_crate_b'}
function M.plan(player,rng)
    rng=rng or math.random
    local result={infected={},loot={}}
    local available={}
    for _,p in ipairs(sites) do
        local dx,dy=p[1]-player.x,p[2]-player.y
        if dx*dx+dy*dy>=12*12 then available[#available+1]=p end
    end
    local count=math.min(#available,rng(1,3))
    for i=1,count do
        local p=table.remove(available,rng(1,#available))
        result.infected[i]={id=variants[rng(1,#variants)],x=p[1],y=p[2],z=p[3]}
    end
    for _,id in ipairs(M.crates) do
        local pool={}
        for i,item in ipairs(supplies[id]) do pool[i]=item end
        local items={}
        for i=1,rng(1,2) do
            local item=table.remove(pool,rng(1,#pool))
            items[i]={id=item[1],count=rng(item[2],item[3])}
        end
        result.loot[id]=items
    end
    return result
end
return M
