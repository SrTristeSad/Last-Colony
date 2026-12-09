package.path='game/?.lua;'..package.path
local M=require('scripts.lastcolony.population')
local function high(a,b) return b end
local function low(a,b) return a end
local p={x=10,y=10,z=0}
local s=M.new(true)
assert(not M.plan(M.new(false),p,0,{},high))
assert(not M.plan(s,p,8,{},high))
assert(not M.plan(s,{x=-100,y=-100},0,{},high))
local batch=M.plan(s,p,7,{},high)
assert(batch and #batch.entries==1)
assert(M.commit(s,batch))
assert(not M.commit(s,batch))
assert(s.spawned==1)
local saved=M.save(s)
local copy=M.restore(saved)
assert(copy.used[batch.sector] and copy.spawned==1)
assert(not M.restore(nil).enabled)
saved.used[batch.sector]=false
assert(s.used[batch.sector])
local crowded={}
for x=0,60,2 do for y=0,60,2 do crowded[#crowded+1]={x=x,y=y} end end
assert(not M.plan(M.new(true),p,0,crowded,low))
for i=1,100 do
    local fresh=M.new(true)
    local seen={}
    for x=0,60,5 do for y=0,60,5 do
        local player={x=x,y=y}
        local nextBatch=M.plan(fresh,player,0,{},math.random)
        if nextBatch then
            assert(not seen[nextBatch.sector])
            seen[nextBatch.sector]=true
            assert(#nextBatch.entries<=2)
            for _,entry in ipairs(nextBatch.entries) do
                local d=(entry.x-x)^2+(entry.y-y)^2
                assert(d>=18^2 and d<=28^2)
                assert(entry.id:match('^lc_infected_[abc]$'))
            end
            assert(M.commit(fresh,nextBatch))
            assert(fresh.spawned<=6)
        end
    end end
end
-- Mock the runtime lifecycle, including the initial delay, cap and reload.
local units=69.99125109
local created=0
local paused=false
local actors={}
local npcType={}
local cell={name='LC Donor Geometry'}
function cell:getAll(t) assert(t==npcType); return actors end
local player={cell=cell,position={x=10*units,y=10*units,z=0},isValid=function() return true end}
package.loaded['openmw.core']={isWorldPaused=function() return paused end}
package.loaded['openmw.types']={NPC=npcType,Actor={isDead=function(a) return a.dead==true end}}
package.loaded['openmw.util']={vector3=function(x,y,z) return {x=x,y=y,z=z} end}
package.loaded['openmw.world']={players={player},createObject=function(id,count)
    assert(count==1)
    return {teleport=function(self,dest,pos,options)
        assert(dest==cell and options.onGround)
        created=created+1
        actors[#actors+1]={recordId=id,position=pos,enabled=true,isValid=function() return true end}
    end}
end}
local h=require('scripts.lastcolony.population-global').engineHandlers
h.onLoad(nil); h.onUpdate(10); assert(created==0)
h.onNewGame(); h.onUpdate(1); assert(created==0)
paused=true; h.onUpdate(10); assert(created==0); paused=false
for i=1,8 do
    actors[i]={recordId='lc_infected_a',enabled=true,position={x=0,y=0,z=0},isValid=function() return true end}
end
h.onUpdate(4); assert(created==0)
actors[1].dead=true
h.onUpdate(1); assert(created==1)
local snapshot=h.onSave()
h.onLoad(snapshot); h.onUpdate(5); assert(created==1)
assert(#actors==9 and actors[1].dead)
print('Regional population, actor budget and save lifecycle checks passed')
