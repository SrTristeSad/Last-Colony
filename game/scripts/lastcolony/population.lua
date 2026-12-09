-- SPDX-License-Identifier: GPL-3.0-or-later
-- Bounded exploration encounters for the single authored test neighborhood.
-- Markers in metres; intentionally distinct from initial encounter markers.
local M={maxLiving=8, maxAdditional=6, interval=1}
local sectors={
    {id='west', sites={{9,24,.2},{10,40,.2},{20,41,.2}}},
    {id='central', sites={{29,23,.2},{30,37,.2},{36,34,.2}}},
    {id='east', sites={{50,29,.2},{49,40,.2},{42,51,.2}}},
}
local variants={'lc_infected_a','lc_infected_a','lc_infected_b','lc_infected_c'}
local function distance2(a,b)
    return (a.x-b.x)^2+(a.y-b.y)^2
end
function M.new(enabled)
    return {enabled=enabled==true, used={}, spawned=0}
end
function M.restore(data)
    local s=M.new(type(data)=='table' and data.version==1 and data.enabled==true)
    if not s.enabled then return s end
    for _,sector in ipairs(sectors) do
        if type(data.used)=='table' and data.used[sector.id]==true then
            s.used[sector.id]=true
        end
    end
    -- Reconstruct the maximum committed allowance conservatively if corrupt.
    local n=type(data.spawned)=='number' and data.spawned or M.maxAdditional
    if n~=n then n=M.maxAdditional end
    s.spawned=math.max(0,math.min(M.maxAdditional,math.floor(n)))
    return s
end
function M.save(s)
    local used={}
    for id,v in pairs(s.used) do used[id]=v end
    return {version=1,enabled=s.enabled,used=used,spawned=s.spawned}
end
-- Does not mutate state. Caller commits the sector before native actions.
-- occupied includes living actors and corpses, regardless of record type.
function M.plan(s,player,living,occupied,rng)
    if not s.enabled or living>=M.maxLiving or s.spawned>=M.maxAdditional then return end
    rng=rng or math.random
    for _,sector in ipairs(sectors) do
        if not s.used[sector.id] then
            local candidates={}
            for _,p in ipairs(sector.sites) do
                local site={x=p[1],y=p[2],z=p[3]}
                local d=distance2(site,player)
                local safe=d>=18^2 and d<=28^2
                for _,actor in ipairs(occupied) do
                    if distance2(site,actor)<4^2 then safe=false; break end
                end
                if safe then candidates[#candidates+1]=site end
            end
            if #candidates>0 then
                local count=math.min(rng(1,2),#candidates,M.maxLiving-living,
                    M.maxAdditional-s.spawned)
                local entries={}
                for i=1,count do
                    local p=table.remove(candidates,rng(1,#candidates))
                    p.id=variants[rng(1,#variants)]
                    entries[#entries+1]=p
                end
                return {sector=sector.id,entries=entries}
            end
        end
    end
end
function M.commit(s,batch)
    if not batch or s.used[batch.sector] then return false end
    local count=#batch.entries
    if count<1 or count>2 or s.spawned+count>M.maxAdditional then return false end
    s.used[batch.sector]=true
    s.spawned=s.spawned+count
    return true
end
return M
