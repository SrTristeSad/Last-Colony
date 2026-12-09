package.path='game/?.lua;'..package.path
local rules=require('scripts.lastcolony.encounters')
local function low(a,b) return a end
local function high(a,b) return b end
for _,rng in ipairs({low,high,math.random}) do
    for i=1,100 do
        local p={x=25,y=30}
        local plan=rules.plan(p,rng)
        assert(#plan.infected>=1 and #plan.infected<=3)
        local seen={}
        for _,npc in ipairs(plan.infected) do
            local key=npc.x..','..npc.y
            assert(not seen[key]); seen[key]=true
            assert((npc.x-p.x)^2+(npc.y-p.y)^2>=144)
            assert(npc.id:match('^lc_infected_[abc]$'))
        end
        for _,id in ipairs(rules.crates) do
            local items=plan.loot[id]
            assert(#items>=1 and #items<=2)
            local ids={}
            for _,item in ipairs(items) do
                assert(not ids[item.id]); ids[item.id]=true
                assert(item.count>=1 and item.count<=6)
            end
        end
    end
end
assert(#rules.plan({x=0,y=0},low).infected==1)
assert(#rules.plan({x=0,y=0},high).infected==3)

-- Fake the narrow native API boundary to test lifecycle and non-refilling.
local created,placed,moved=0,0,0
local paused=false
local cell={name='LC Donor Geometry'}
local function crate(id)
    return {recordId=id,enabled=true,isValid=function() return true end}
end
local a,b=crate(rules.crates[1]),crate(rules.crates[2])
local unrelated=crate('unrelated')
local containerType={}
function cell:getAll(t) assert(t==containerType); return {a,b,unrelated} end
local player={cell=cell,position={x=0,y=0},isValid=function() return true end}
package.loaded['openmw.core']={isWorldPaused=function() return paused end}
package.loaded['openmw.types']={Container=containerType,Actor={isDead=function() return false end}}
package.loaded['openmw.util']={vector3=function(x,y,z) return {x=x,y=y,z=z} end}
package.loaded['openmw.world']={players={player},createObject=function(id,count)
    created=created+1
    assert(count>0)
    return {
        teleport=function(self,dest,p,options)
            assert(dest==cell and options.onGround and id:match('^lc_infected_'))
            placed=placed+1
        end,
        moveInto=function(self,dest)
            assert(dest==a or dest==b)
            moved=moved+1
        end,
    }
end}
local h=require('scripts.lastcolony.encounters-global').engineHandlers
h.onLoad(nil); h.onUpdate(); assert(created==0)
h.onNewGame()
paused=true; h.onUpdate(); assert(created==0 and h.onSave().pending)
paused=false
cell.name='Other'; h.onUpdate(); assert(created==0 and h.onSave().pending)
cell.name='LC Donor Geometry'
h.onLoad(h.onSave()); h.onUpdate()
assert(placed>=1 and placed<=3 and moved>=2 and moved<=4)
assert(created==placed+moved)
local n=created
h.onUpdate(); h.onLoad(h.onSave()); h.onUpdate()
assert(created==n and not h.onSave().pending)
print('Encounter planning and save lifecycle checks passed')
