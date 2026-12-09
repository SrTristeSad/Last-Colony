-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fictional test-game balance. These are not real weapon properties.
local M={}
M.units=69.99125109
M.weapons={
    lc_pistol={damage=28,range=12,interval=.55,wear=1,windup=0,ranged=true},
    lc_knife={damage=14,range=1.8,interval=.65,wear=1,windup=.18,gesture='knife'},
    lc_axe={damage=24,range=2.1,interval=1.1,wear=2,windup=.32,gesture='axe'},
}
M.bite={damage=8,range=1.8,windup=.45,interval=1.5}
M.infectedProfiles={
    lc_infected_a={damage=8,range=1.8,windup=.45,interval=1.5,vision=1,hearing=1},
    lc_infected_b={damage=6,range=1.8,windup=.30,interval=1.1,vision=1.25,hearing=1.2},
    lc_infected_c={damage=13,range=1.8,windup=.65,interval=2.1,vision=.8,hearing=.8},
}
function M.infected(id)
    return M.infectedProfiles[id]~=nil
end
function M.distance(a,b)
    local x,y,z=a.x-b.x,a.y-b.y,a.z-b.z
    return math.sqrt(x*x+y*y+z*z)/M.units
end
function M.validRange(a,b,range)
    return M.distance(a,b)<=range
end
function M.canSwing(id,condition,now,previous)
    local w=M.weapons[id]
    if not w or type(condition)~='number' or condition~=condition or condition<=0 then return false end
    return previous==nil or now<previous or now-previous>=w.interval
end
function M.newBite()
    return {windup=nil,cooldown=0}
end
function M.stepBite(state,dt,eligible,profile)
    profile=profile or M.bite
    dt=math.max(0,math.min(dt,.5))
    state.cooldown=math.max(0,state.cooldown-dt)
    if not eligible then state.windup=nil; return false end
    if state.cooldown>0 then return false end
    if state.windup==nil then state.windup=profile.windup; return false end
    state.windup=state.windup-dt
    if state.windup>0 then return false end
    state.windup=nil
    state.cooldown=profile.interval
    return true
end
function M.afterHit(health,damage)
    return math.max(0,health-damage)
end
return M
