package.path='game/?.lua;'..package.path
local m=require('scripts.lastcolony.melee')
local function p(x) return {x=x*m.units,y=0,z=0} end
assert(m.validRange(p(0),p(1.5),m.bite.range))
assert(not m.validRange(p(0),p(2),m.bite.range))
assert(m.canSwing('lc_knife',1,0,nil))
assert(not m.canSwing('lc_knife',0,0,nil))
assert(not m.canSwing('lc_axe',1,.5,0))
assert(m.canSwing('lc_axe',1,1.2,0))
assert(m.afterHit(5,8)==0)
local b=m.newBite()
assert(not m.stepBite(b,.25,true))
assert(not m.stepBite(b,.25,true))
assert(m.stepBite(b,.25,true))
assert(not m.stepBite(b,.25,true))
assert(not m.stepBite(b,.25,false))
assert(not m.stepBite(b,.5,false))
assert(not m.stepBite(b,.5,false))
assert(not m.stepBite(b,.25,true))
assert(not m.stepBite(b,.25,false))
assert(not m.stepBite(b,.25,true))
assert(not m.stepBite(b,.25,true))
assert(m.stepBite(b,.25,true))
-- Mock global native equipment, range gate, condition and target event.
local now=0
local cell={name='LC Donor Geometry'}
local playerType={}
local actor={type=playerType,position=p(0),cell=cell,weapon={recordId='lc_knife',condition={condition=3}}}
local npc={recordId='lc_infected_a',position=p(1),cell=cell}
function actor:isValid() return true end
function npc:isValid() return true end
function npc:sendEvent(name,data) self.received=data; self.count=(self.count or 0)+1 end
package.loaded['openmw.core']={getSimulationTime=function() return now end,isWorldPaused=function() return false end}
package.loaded['openmw.world']={players={actor}}
package.loaded['openmw.types']={Player=playerType,
    Actor={isDead=function(a) return a.dead or false end,EQUIPMENT_SLOT={CarriedRight=1},getEquipment=function(a) return a.weapon end},
    Item={itemData=function(w) return w.condition end}}
local script=dofile('game/scripts/lastcolony/melee-global.lua')
local swing=script.eventHandlers.LastColonySwing
swing({player=actor,weapon='lc_knife',target=npc,damage=99999})
assert(npc.count==1 and npc.received.weapon=='lc_knife' and npc.received.damage==nil)
assert(actor.weapon.condition.condition==2)
swing({player=actor,weapon='lc_knife',target=npc})
assert(npc.count==1)
now=1; npc.position=p(9)
swing({player=actor,weapon='lc_knife',target=npc})
assert(npc.count==1 and actor.weapon.condition.condition==2)
now=2; npc.position=p(1); npc.dead=true
swing({player=actor,weapon='lc_knife',target=npc})
assert(npc.count==1)
now=3; npc.dead=false; actor.weapon.condition.condition=0
swing({player=actor,weapon='lc_knife',target=npc})
assert(npc.count==1)
print('Melee timing, range, health and native equipment mock checks passed')
