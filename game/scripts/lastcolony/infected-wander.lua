-- SPDX-License-Identifier: GPL-3.0-or-later
-- Idle movement only. All coordinates are metres, times simulation seconds.
local M={}
local profiles={
    lc_infected_a={waitMin=3,waitMax=7,range=7},
    lc_infected_b={waitMin=2,waitMax=5,range=9},
    lc_infected_c={waitMin=6,waitMax=12,range=4},
}
local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function wait(s,profile,rng)
    s.goal=nil
    s.remaining=rng(profile.waitMin,profile.waitMax)
    s.travelTime=0
end
function M.new()
    return {remaining=nil,goal=nil,travelTime=0}
end
-- The supplied validator can return a ground-adjusted goal, or nil.
-- One attempt per rest interval prevents per-frame raycast storms.
function M.step(s,obs,dt,validate,rng)
    local profile=profiles[obs.id]
    if not profile then return end
    rng=rng or math.random
    dt=math.max(0,math.min(dt,.5))
    if not obs.alive or obs.mode~='idle' or obs.attacking then
        local wasMoving=s.goal~=nil
        wait(s,profile,rng)
        if wasMoving then return {kind='stop'} end
        return
    end
    if s.goal then
        s.travelTime=s.travelTime+dt
        if not obs.travelling or distance(obs.position,s.goal)<=1.5 or s.travelTime>=10 then
            wait(s,profile,rng)
            return {kind='stop'}
        end
        return
    end
    if s.remaining==nil then wait(s,profile,rng) end
    s.remaining=s.remaining-dt
    if s.remaining>0 then return end
    local radius=rng(2,profile.range)
    local angle=rng(0,359)*math.pi/180
    local candidate={x=obs.position.x+radius*math.cos(angle),
        y=obs.position.y+radius*math.sin(angle),z=obs.position.z}
    -- Limit the authored demo to the interior block, outside traffic lanes.
    if candidate.x>=7 and candidate.x<=53 and candidate.y>=7 and candidate.y<=53 then
        s.goal=validate(obs.position,candidate)
    end
    if s.goal then
        s.travelTime=0
        return {kind='travel',goal=s.goal}
    end
    wait(s,profile,rng)
end
return M
