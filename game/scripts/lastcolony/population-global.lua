-- SPDX-License-Identifier: GPL-3.0-or-later
local world=require('openmw.world')
local core=require('openmw.core')
local types=require('openmw.types')
local util=require('openmw.util')
local melee=require('scripts.lastcolony.melee')
local population=require('scripts.lastcolony.population')
local units=69.99125109
local state=population.new(false)
-- Initial encounter script gets a head start; never plan both batches
-- against the same pre-spawn actor count.
local elapsed=-3
local function metres(p)
    return {x=p.x/units,y=p.y/units,z=p.z/units}
end
local function onUpdate(dt)
    if not state.enabled or core.isWorldPaused() or dt<=0 then return end
    if state.spawned>=population.maxAdditional then return end
    elapsed=elapsed+dt
    if elapsed<population.interval then return end
    elapsed=0
    local player=world.players[1]
    if not player or not player:isValid() or not player.cell or
        player.cell.name~='LC Donor Geometry' or types.Actor.isDead(player) then return end
    local cell=player.cell
    local living,occupied=0,{}
    for _,actor in ipairs(cell:getAll(types.NPC)) do
        if actor:isValid() and actor.enabled then
            occupied[#occupied+1]=metres(actor.position)
            if melee.infected(actor.recordId) and not types.Actor.isDead(actor) then
                living=living+1
            end
        end
    end
    local batch=population.plan(state,metres(player.position),living,occupied)
    if not population.commit(state,batch) then return end
    for _,p in ipairs(batch.entries) do
        local ok,err=pcall(function()
            world.createObject(p.id,1):teleport(cell,
                util.vector3(p.x*units,p.y*units,p.z*units),{onGround=true})
        end)
        if not ok then print('Last Colony regional spawn failed: '..tostring(err)) end
    end
    -- Do not delete, disable or recycle any actor. Native saves own all
    -- generated references, their inventories and corpses.
end
return {engineHandlers={
    onNewGame=function() state=population.new(true); elapsed=-3 end,
    onUpdate=onUpdate,
    onSave=function() return population.save(state) end,
    onLoad=function(data) state=population.restore(data); elapsed=-3 end,
}}
