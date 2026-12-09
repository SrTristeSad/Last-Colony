-- SPDX-License-Identifier: GPL-3.0-or-later
local I=require('openmw.interfaces')
local types=require('openmw.types')
local world=require('openmw.world')
local core=require('openmw.core')
local shelter=require('scripts.lastcolony.shelter')
local crafting=require('scripts.lastcolony.crafting')
local melee=require('scripts.lastcolony.melee')
local states={}
local lastHit={}
local function state(id)
    if not states[id] then states[id]=shelter.new() end
    return states[id]
end
local function message(actor,text)
    actor:sendEvent('LastColonyCraftMessage',{text=text})
end
local function findDoor(cell,id)
    for _,door in ipairs(cell:getAll(types.Door)) do
        if door:isValid() and door.recordId==id then return door end
    end
end
I.Activation.addHandlerForType(types.Door,function(door,actor)
    if not shelter.doors[door.recordId] then return end
    -- Native Travel may try to open a door; infected must break it instead.
    if actor.type~=types.Player then return false end
    local s=state(door.recordId)
    if s.health<=0 or s.reinforced then
        message(actor,s.health<=0 and 'Door destroyed' or 'Door reinforced from inside')
        return false
    end
    if types.Door.isClosed(door) then types.Door.activateDoor(door,true)
    elseif types.Door.isOpen(door) then types.Door.activateDoor(door,false) end
    return false
end)
I.Activation.addHandlerForType(types.Activator,function(panel,actor)
    local id=shelter.panels[panel.recordId]
    if not id then return end
    if actor.type~=types.Player or types.Actor.isDead(actor) or
        not panel.cell or actor.cell~=panel.cell then return false end
    -- Panel is just inside the front wall; require the actor to be inside.
    if actor.position.y<11.24*melee.units or not melee.validRange(panel.position,actor.position,1.8) then
        return false
    end
    local door=findDoor(panel.cell,id)
    local s=state(id)
    if not door or s.health<=0 then message(actor,'Door destroyed'); return false end
    if not types.Door.isClosed(door) then message(actor,'Close the door first'); return false end
    if s.reinforced then
        shelter.release(s); types.Lockable.unlock(door)
        message(actor,'Reinforcement removed'); return false
    end
    local plan,reason=crafting.plan(types.Actor.inventory(actor),shelter.cost)
    if not plan then message(actor,reason); return false end
    for _,entry in ipairs(plan) do entry.item:remove(entry.count) end
    shelter.reinforce(s); types.Lockable.lock(door,100)
    message(actor,'Door reinforced'); return false
end)
local function attack(data)
    if type(data)~='table' or core.isWorldPaused() then return end
    local door,actor=data.door,data.actor
    if not door or not actor or not door:isValid() or not actor:isValid() or
        not shelter.doors[door.recordId] or not melee.infected(actor.recordId) or
        types.Actor.isDead(actor) or not door.enabled or not door.cell or
        door.cell.name~='LC Donor Geometry' or actor.cell~=door.cell or
        not types.Door.isClosed(door) or not melee.validRange(door.position,actor.position,2.6) then return end
    local now=core.getSimulationTime()
    local key=actor.id
    if lastHit[key] and now-lastHit[key]<1.2 then return end
    local s=state(door.recordId)
    if not shelter.hit(s,actor.recordId) then return end
    lastHit[key]=now
    if s.health<=0 then
        types.Lockable.unlock(door)
        door.enabled=false
        local player=world.players[1]
        if player and player.cell==door.cell then message(player,'Shelter door destroyed!') end
    end
end
return {engineHandlers={
    onNewGame=function() states={}; lastHit={} end,
    onSave=function() return states end,
    onLoad=function(data)
        states={}; lastHit={}
        for id in pairs(shelter.doors) do
            states[id]=shelter.restore(type(data)=='table' and data[id] or nil)
        end
    end,
},eventHandlers={LastColonyDoorHit=attack}}
