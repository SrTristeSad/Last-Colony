package.path='game/?.lua;'..package.path
local repair=require('scripts.lastcolony.repair')
assert(repair.plan('lc_knife',20)==60)
assert(repair.plan('lc_axe',110)==120)
assert(repair.plan('lc_axe',0)==40)
assert(repair.plan('lc_axe',120)==nil)
assert(repair.plan('lc_scrap',0)==nil)
assert(repair.plan('lc_knife',0/0)==nil)
local handler
local playerType,miscType={},{}
local weapon={recordId='lc_axe',data={condition=70}}
local actor={type=playerType}
function actor:sendEvent(name,data) self.message=data.text end
package.loaded['openmw.types']={
    Player=playerType,Miscellaneous=miscType,
    Actor={EQUIPMENT_SLOT={CarriedRight=1},getEquipment=function(a,s) return a.weapon end},
    Item={itemData=function(w) return w.data end},
}
package.loaded['openmw.interfaces']={ItemUsage={addHandlerForType=function(t,f)
    assert(t==miscType);handler=f
end}}
dofile('game/scripts/lastcolony/repair-global.lua')
local kit={recordId='lc_repair_kit',parentContainer=actor,count=2}
function kit:remove(n) self.count=self.count-n end
assert(handler(kit,actor)==false and kit.count==2)
actor.weapon=weapon
assert(handler(kit,actor)==false and kit.count==1 and weapon.data.condition==110)
assert(handler(kit,actor)==false and kit.count==0 and weapon.data.condition==120)
assert(handler(kit,actor)==false and kit.count==0)
kit.count=1
assert(handler(kit,actor)==false and kit.count==1)
assert(handler({recordId='lc_scrap'},actor)==nil)
print('Repair policy and inventory mock checks passed')
