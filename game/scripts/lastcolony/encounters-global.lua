-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local world=require('openmw.world')
local types=require('openmw.types')
local util=require('openmw.util')
local encounters=require('scripts.lastcolony.encounters')
local units=69.99125109
local fixture='LC Donor Geometry'
local pending=false

local function onUpdate()
    if not pending or core.isWorldPaused() then return end
    local player=world.players[1]
    if not player or not player:isValid() or not player.cell or
        player.cell.name~=fixture or types.Actor.isDead(player) then return end
    local cell=player.cell
    local p=player.position
    local plan=encounters.plan({x=p.x/units,y=p.y/units})
    -- Commit the one-shot state before queuing native world actions. A
    -- reload must not retry a partially applied batch or refill containers.
    pending=false
    for _,entry in ipairs(plan.infected) do
        local ok,err=pcall(function()
            local npc=world.createObject(entry.id,1)
            npc:teleport(cell,util.vector3(entry.x*units,entry.y*units,entry.z*units),{onGround=true})
        end)
        if not ok then print('Last Colony encounter spawn failed: '..tostring(err)) end
    end
    -- These are unique, authored supply crates. Never touch player
    -- inventory, loose pickup references, or infected corpse inventories.
    local filled={}
    for _,crate in ipairs(cell:getAll(types.Container)) do
        local items=plan.loot[crate.recordId]
        if items and crate:isValid() and crate.enabled and not filled[crate.recordId] then
            filled[crate.recordId]=true
            for _,item in ipairs(items) do
                local ok,err=pcall(function()
                    world.createObject(item.id,item.count):moveInto(crate)
                end)
                if not ok then print('Last Colony supply spawn failed: '..tostring(err)) end
            end
        end
    end
end
return {engineHandlers={
    onNewGame=function() pending=true end,
    onUpdate=onUpdate,
    onSave=function() return {version=1,pending=pending} end,
    -- Saves made before this script existed are deliberately not migrated.
    onLoad=function(data)
        pending=type(data)=='table' and data.version==1 and data.pending==true
    end,
}}
