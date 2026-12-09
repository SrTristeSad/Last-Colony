package.path='game/?.lua;'..package.path
local W=require('scripts.lastcolony.infected-wander')
local B=require('scripts.lastcolony.infected-brain')
local function low(a,b) return a end
local function accept(from,p) return p end
local function reject() return nil end
local function obs(id)
    return {id=id,position={x=25,y=30,z=0},alive=true,mode='idle',travelling=false}
end
local function tick(s,o,n,validator)
    local action
    for i=1,n do
        action=W.step(s,o,.5,validator or accept,low)
        if action then return action,i end
    end
end
for _,v in ipairs({{'lc_infected_a',6},{'lc_infected_b',4},{'lc_infected_c',12}}) do
    local s,o=W.new(),obs(v[1])
    local a,n=tick(s,o,30)
    assert(a.kind=='travel' and n==v[2])
    assert(a.goal.x==27 and a.goal.y==30)
    o.travelling=true
    assert(not W.step(s,o,.5,accept,low))
    o.mode='pursue'
    assert(W.step(s,o,.5,accept,low).kind=='stop')
    assert(not s.goal)
end
local s,o=W.new(),obs('lc_infected_a')
assert(not tick(s,o,20,reject))
assert(not s.goal)
s=W.new()
o.position.x=52
assert(not tick(s,o,10))
o.position.x=25
s=W.new(); assert(tick(s,o,6).kind=='travel')
o.travelling=true
assert(not tick(s,o,19))
assert(W.step(s,o,.5,accept,low).kind=='stop','stuck travel times out')
s=W.new(); assert(tick(s,o,6).kind=='travel')
o.alive=false
assert(W.step(s,o,.5,accept,low).kind=='stop')
o.alive=true; o.attacking=true
assert(not tick(s,o,50))
-- Check takeover with the perception brain: wander travel is not pursuit.
local b=B.new()
local observation={position={x=25,y=30,z=0},target={x=34,y=30,z=0},
    alive=true,visible=true,travelling=false}
assert(B.step(b,observation,.25).kind=='travel')
print('Idle wander timing, bounds, cancellation and stuck recovery checks passed')
