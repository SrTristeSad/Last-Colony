-- SPDX-License-Identifier: GPL-3.0-or-later
local self = require('openmw.self')
local types = require('openmw.types')
local nearby = require('openmw.nearby')
local util = require('openmw.util')
local I = require('openmw.interfaces')
local brain = require('scripts.lastcolony.infected-brain')

local units=69.99125109
local interval=.25
local elapsed=0
local state=brain.new()

local function metres(p)
    return {x=p.x/units,y=p.y/units,z=p.z/units}
end

local function onUpdate(dt)
    local obj=self.object
    if obj.recordId~='lc_infected_a' and obj.recordId~='lc_infected_b' then return end
    if dt<=0 then return end
    elapsed=elapsed+dt
    if elapsed<interval then return end
    local step=elapsed
    elapsed=0
    local active=I.AI.getActivePackage()
    local obs={
        position=metres(obj.position),
        alive=not types.Actor.isDead(obj),
        travelling=active~=nil and active.type=='Travel',
        visible=false,
    }
    local player=nearby.players[1]
    if obs.alive and player and player:isValid() and not types.Actor.isDead(player)
        and player.cell==obj.cell then
        local p=player.position
        local delta=p-obj.position
        if delta:length()<=brain.retainRadius*units then
            obs.target=metres(p)
            local eye=util.vector3(0,0,1.6*units)
            local hit=nearby.castRay(obj.position+eye,p+eye,{
                ignore=obj,
                collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
                    nearby.COLLISION_TYPE.HeightMap,
            })
            obs.visible=not hit.hit
        end
    end
    local action=brain.step(state,obs,step)
    if action and action.kind=='stop' then
        I.AI.removePackages('Travel')
    elseif action and action.kind=='travel' then
        local p=action.goal
        I.AI.startPackage({
            type='Travel',
            destPosition=util.vector3(p.x*units,p.y*units,p.z*units),
            cancelOther=true,
        })
    end
end

-- Forget stale observations when a saved game is loaded, even if native
-- AI packages are restored. The next update removes or retargets Travel.
return {engineHandlers={
    onUpdate=onUpdate,
    onLoad=function() state=brain.new(); elapsed=0 end,
}}
