package.path='game/?.lua;'..package.path
local a=require('scripts.lastcolony.firearm')
local p,n=a.planReload(3,{{count=2},{count=10}})
assert(n==5 and p[1].count==2 and p[2].count==3)
p,n=a.planReload(8,{{count=20}});assert(n==0 and #p==0)
p,n=a.planReload(0,{{count=1}});assert(n==1)
local remaining,ok=a.spend(1);assert(remaining==0 and ok)
remaining,ok=a.spend(0);assert(remaining==0 and not ok)
assert(a.count(99)==a.capacity and a.count(0/0)==0)
local now=0
local w={recordId='lc_pistol',condition={condition=100}}
local actor={cell={name='LC Donor Geometry'},weapon=w,position={x=0,y=0,z=0}}
function actor:isValid() return true end
function actor:sendEvent(name,data) self.last=data; if name=='LastColonyGunFeedback' then self.feedback=data.name end end
local infected={recordId='lc_infected_a',cell=actor.cell}
function infected:sendEvent(name,data) self.noise=data; self.count=(self.count or 0)+1 end
local stack={count=12}
function stack:remove(n) self.count=self.count-n end
local inventory={findAll=function() return {stack} end}
package.loaded['openmw.core']={getSimulationTime=function() return now end,isWorldPaused=function() return false end}
package.loaded['openmw.world']={players={actor},activeActors={actor,infected}}
package.loaded['openmw.types']={Actor={isDead=function() return false end,
    EQUIPMENT_SLOT={CarriedRight=1},getEquipment=function(p) return p.weapon end,
    inventory=function() return inventory end},Item={itemData=function(w) return w.condition end}}
local script=dofile('game/scripts/lastcolony/firearm-global.lua')
local events=script.eventHandlers;local engine=script.engineHandlers
local req={player=actor,weapon=w}
engine.onUpdate();assert(actor.last.loaded==0)
events.LastColonyFire(req);assert(w.condition.condition==100 and actor.feedback=='empty' and not infected.count)
events.LastColonyReload(req);assert(actor.last.reloading and stack.count==12)
events.LastColonyFire(req);assert(w.condition.condition==100)
now=2;engine.onUpdate();assert(stack.count==4 and actor.last.loaded==8)
events.LastColonyFire(req);assert(actor.last.loaded==7 and w.condition.condition==99)
assert(actor.feedback=='shot' and infected.count==1 and infected.noise.position==actor.position)
events.LastColonyFire(req);assert(actor.last.loaded==7 and infected.count==1)
local saved=engine.onSave();engine.onLoad(saved);engine.onUpdate();assert(actor.last.loaded==7)
events.LastColonyReload(req);actor.weapon=nil;engine.onUpdate()
now=4;actor.weapon=w;engine.onUpdate();assert(stack.count==4 and actor.last.loaded==7)
print('Fictional ammo resource and native inventory mock checks passed')
