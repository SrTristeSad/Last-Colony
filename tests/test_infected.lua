package.path='game/?.lua;'..package.path
local brain=require('scripts.lastcolony.infected-brain')
local function pos(x,y,z) return {x=x,y=y or 0,z=z or 0} end
local s=brain.new()
local o={position=pos(0),target=pos(15),alive=true,visible=false,travelling=false}
assert(brain.step(s,o,.25)==nil and s.mode=='idle','cannot see through wall')
o.visible=true
local a=brain.step(s,o,.25)
assert(a.kind=='travel' and a.goal.x==15 and s.mode=='pursue','acquisition')
o.travelling=true
o.target=pos(15.5)
assert(brain.step(s,o,.25)==nil,'minor movement must not reset path')
o.target=pos(18)
a=brain.step(s,o,.25)
assert(a.kind=='travel' and a.goal.x==18,'retarget within retain radius')
o.visible=false
o.target=pos(20)
assert(brain.step(s,o,.25)==nil and s.mode=='search' and s.lastSeen.x==18,'last seen not omniscient')
for i=1,22 do assert(brain.step(s,o,.25)==nil) end
a=brain.step(s,o,.25)
assert(a.kind=='stop' and s.mode=='idle','memory expires')
o.travelling=false
o.visible=true
assert(brain.step(s,o,.25)==nil,'outside acquisition radius')
o.target=pos(10)
assert(brain.step(s,o,.25).kind=='travel')
o.position=pos(9)
o.travelling=true
assert(brain.step(s,o,.25).kind=='stop','stop short of target')
o.position=pos(0)
o.travelling=false
assert(brain.step(s,o,.25).kind=='travel')
o.alive=false
o.travelling=true
assert(brain.step(s,o,.25).kind=='stop','dead actors do not pursue')
-- Check a saved native travel package is cancelled without any observation.
assert(brain.step(brain.new(),{position=pos(0),alive=true,travelling=true},.25).kind=='stop')
assert(brain.canHear(pos(0),pos(24),false))
assert(not brain.canHear(pos(0),pos(24),true))
assert(not brain.canHear(pos(0),pos(27),false))
local hearing=brain.new()
local sound={position=pos(0),alive=true,travelling=false,visible=false,heard=pos(20)}
local response=brain.step(hearing,sound,.25)
assert(response.kind=='travel' and response.goal.x==20 and hearing.mode=='investigate')
sound.heard=nil; sound.travelling=true; sound.target=pos(23)
assert(brain.step(hearing,sound,.25)==nil and hearing.lastSeen.x==20)
for i=1,23 do response=brain.step(hearing,sound,.25) end
assert(response.kind=='stop' and hearing.mode=='idle')
local melee=require('scripts.lastcolony.melee')
assert(melee.infected('lc_infected_c') and not melee.infected('player'))
assert(melee.infectedProfiles.lc_infected_c.damage>melee.infectedProfiles.lc_infected_a.damage)
assert(melee.infectedProfiles.lc_infected_b.interval<melee.infectedProfiles.lc_infected_a.interval)
assert(brain.canHear(pos(0),pos(29),false,1.2))
assert(not brain.canHear(pos(0),pos(25),false,.8))
local alert=brain.new()
assert(brain.step(alert,{position=pos(0),target=pos(18),alive=true,visible=true,vision=1.25},.25).kind=='travel')
print('Infected perception, hearing and variant tests passed')
