package.path='game/?.lua;'..package.path
local s=require('scripts.lastcolony.survival')
local w=require('scripts.lastcolony.warmth')
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a)..' != '..tostring(b)) end
local function env(t,e) return {temperature=t,wind=0,equipment=e or {},sheltered=false} end
near(w.level(22,0,0,0),0)
near(w.level(0,100,0,0),-32)
assert(w.level(4,0,4,24)>w.level(4,0,4,0))
local a=s.new()
near(s.advance(a,3600,env(22)),0)
near(a.hunger,32);near(a.thirst,62)
s.advance(a,3600,env(22));assert(a.hunger>32 and a.thirst>62)
assert(s.consume(a,'lc_canned_food'));near(a.hunger,0)
assert(s.consume(a,'lc_water_bottle'));near(a.thirst,0)
assert(not s.consume(a,'unknown'))
local bare,clothed=s.new(),s.new()
s.advance(bare,7200,env(2))
s.advance(clothed,7200,env(2,{'lc_warm_jacket','lc_warm_pants','lc_warm_boots'}))
assert(bare.cold>clothed.cold)
local wet=s.new()
s.advance(wet,1800,{temperature=10,wind=4,swimming=true,equipment={}})
assert(wet.wetness>0)
local covered=s.new()
s.advance(covered,1800,{temperature=10,wind=4,swimming=true,equipment={'lc_warm_jacket'}})
assert(covered.wetness<wet.wetness)
local hot=s.new()
s.advance(hot,3600,env(40));assert(hot.heat>0 and hot.thirst>62)
local critical=s.new({hunger=950,thirst=950})
assert(s.advance(critical,3600,env(22))>0)
local saved=s.new(critical)
near(saved.hunger,critical.hunger);near(saved.thirst,critical.thirst)
near(s.advance(saved,-1,env(22)),0)
assert(s.new({hunger=0/0,thirst=1e9}).hunger==0)
assert(s.new({thirst=1e9}).thirst==1000)
assert(s.environment(12*3600,17,13).sheltered)
assert(not s.environment(12*3600,18,-6).sheltered)
assert(s.status(0)==1 and s.status(1000)==6)
-- Mock only the exact native ItemUsage adapter; never pretend engine ran.
local handler
local playerType,miscType={},{}
package.loaded['openmw.types']={Player=playerType,Miscellaneous=miscType,Actor={isDead=function(a) return a.dead or false end}}
package.loaded['openmw.interfaces']={ItemUsage={addHandlerForType=function(t,f)
    assert(t==miscType);handler=f
end}}
dofile('game/scripts/lastcolony/survival-global.lua')
local actor={type=playerType}
function actor:sendEvent(name,data) self.event={name,data} end
local item={recordId='lc_water_bottle',parentContainer=actor,count=2}
function item:remove(n) self.count=self.count-n end
assert(handler(item,actor)==false and item.count==1)
assert(actor.event[1]=='LastColonyConsume' and actor.event[2].id=='lc_water_bottle')
item.parentContainer={}
assert(handler(item,actor)==false and item.count==1)
assert(handler({recordId='lc_scrap'},actor)==nil)
local bandage={recordId='lc_bandage',parentContainer=actor,count=1,remove=item.remove}
assert(handler(bandage,actor)==false and bandage.count==0)
assert(actor.event[2].id=='lc_bandage')
local medkit={recordId='lc_medkit',parentContainer=actor,count=1,remove=item.remove}
actor.dead=true
assert(handler(medkit,actor)==false and medkit.count==1)
print('Survival module and native inventory adapter tests passed')
