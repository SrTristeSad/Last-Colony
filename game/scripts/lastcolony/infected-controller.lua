-- SPDX-License-Identifier: GPL-3.0-or-later
local self = require('openmw.self')
local types = require('openmw.types')
local nearby = require('openmw.nearby')
local util = require('openmw.util')
local I = require('openmw.interfaces')
local brain = require('scripts.lastcolony.infected-brain')
local melee = require('scripts.lastcolony.melee')
local animation = require('openmw.animation')
local wander = require('scripts.lastcolony.infected-wander')
local shelter = require('scripts.lastcolony.shelter')
local core = require('openmw.core')

local units=69.99125109
local interval=.25
local elapsed=0
local state=brain.new()
local patrol=wander.new()
local bite=melee.newBite()
local heard
local doorCooldown=0

local function metres(p)
    return {x=p.x/units,y=p.y/units,z=p.z/units}
end

local function walkable(obj,from,to)
    local collision=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
        nearby.COLLISION_TYPE.HeightMap
    local dest=util.vector3(to.x*units,to.y*units,to.z*units)
    local ground=nearby.castRay(dest+util.vector3(0,0,.8*units),
        dest-util.vector3(0,0,1.2*units),{collisionType=collision,ignore=obj})
    if not ground.hit or not ground.hitPos then return end
    local z=ground.hitPos.z/units
    if math.abs(z-from.z)>.65 then return end
    local eye=util.vector3(0,0,.8*units)
    -- Sphere casts cannot use ignore; actors are excluded by collision mask.
    local hit=nearby.castRay(obj.position+eye,ground.hitPos+eye,
        {collisionType=collision,radius=.3*units})
    if hit.hit then return end
    return {x=to.x,y=to.y,z=z+.05}
end

local function onUpdate(dt)
    local obj=self.object
    local profile=melee.infectedProfiles[obj.recordId]
    if not profile then return end
    if dt<=0 then return end
    elapsed=elapsed+dt
    if elapsed<interval then return end
    local step=elapsed
    doorCooldown=math.max(0,doorCooldown-step)
    elapsed=0
    local active=I.AI.getActivePackage()
    local isTravel=active~=nil and active.type=='Travel'
    local patrolActive=patrol.goal~=nil
    local obs={
        position=metres(obj.position),
        alive=not types.Actor.isDead(obj),
        travelling=isTravel and not patrolActive,
        visible=false,
        heard=heard,
        vision=profile.vision,
    }
    heard=nil
    local player=nearby.players[1]
    if obs.alive and player and player:isValid() and not types.Actor.isDead(player)
        and player.cell==obj.cell then
        local p=player.position
        local delta=p-obj.position
        if delta:length()<=brain.retainRadius*units*profile.vision then
            obs.target=metres(p)
            local eye=util.vector3(0,0,1.6*units)
            local hit=nearby.castRay(obj.position+eye,p+eye,{
                ignore=obj,
                collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
                    nearby.COLLISION_TYPE.HeightMap,
            })
            obs.visible=not hit.hit
            local door=hit.hitObject
            if hit.hit and door and door:isValid() and shelter.doors[door.recordId]
                and types.Door.isClosed(door) and melee.validRange(obj.position,door.position,2.6)
                and doorCooldown<=0 then
                doorCooldown=1.3
                animation.playLastColonyGesture(self,'bite')
                core.sendGlobalEvent('LastColonyDoorHit',{door=door,actor=obj})
            end
        end
    end
    local canBite=obs.alive and obs.visible and player~=nil
        and melee.validRange(obj.position,player.position,profile.range)
    local preparing=bite.windup~=nil
    if melee.stepBite(bite,step,canBite,profile) then
        player:sendEvent('LastColonyBite',{attacker=obj})
    elseif not preparing and bite.windup~=nil then
        animation.playLastColonyGesture(self,'bite')
    end
    local action=brain.step(state,obs,step)
    local idleAction=wander.step(patrol,{
        id=obj.recordId,position=obs.position,alive=obs.alive,
        mode=state.mode,attacking=canBite,travelling=isTravel and patrolActive,
    },step,function(from,to) return walkable(obj,from,to) end)
    -- A newly acquired target replaces idle Travel even when it is close.
    -- If no pursuit action is needed, the idle cancellation stops the actor.
    if not action then action=idleAction end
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
local function hit(data)
    local obj=self.object
    if not melee.infected(obj.recordId) or types.Actor.isDead(obj) or type(data)~='table' then return end
    local attacker=data.attacker
    local profile=melee.weapons[data.weapon]
    if not profile or not attacker or not attacker:isValid() or attacker.type~=types.Player
        or types.Actor.isDead(attacker) or not obj.cell or obj.cell.name~='LC Donor Geometry'
        or attacker.cell~=obj.cell or not melee.validRange(attacker.position,obj.position,profile.range+.45) then return end
    local eye=util.vector3(0,0,1.4*units)
    if nearby.castRay(attacker.position+eye,obj.position+eye,
        {ignore=attacker,collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
            nearby.COLLISION_TYPE.HeightMap}).hit then return end
    local health=types.Actor.stats.dynamic.health(self)
    health.current=melee.afterHit(health.current,profile.damage)
end
local function noise(data)
    local obj=self.object
    if not melee.infected(obj.recordId) or types.Actor.isDead(obj)
        or type(data)~='table' or not data.position or not data.source then return end
    local source=data.source
    if not source:isValid() or source.type~=types.Player or not obj.cell
        or obj.cell.name~='LC Donor Geometry' or source.cell~=obj.cell then return end
    local at=metres(data.position)
    local listener=metres(obj.position)
    local profile=melee.infectedProfiles[obj.recordId]
    if not brain.canHear(listener,at,false,profile.hearing) then return end
    local eye=util.vector3(0,0,1.4*units)
    local muffled=nearby.castRay(obj.position+eye,data.position+eye,{
        ignore=obj,collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
            nearby.COLLISION_TYPE.HeightMap}).hit
    if brain.canHear(listener,at,muffled,profile.hearing) then heard=at end
end
return {engineHandlers={
    onUpdate=onUpdate,
    onLoad=function() state=brain.new(); patrol=wander.new(); bite=melee.newBite(); elapsed=0; heard=nil; doorCooldown=0 end,
},eventHandlers={LastColonyMeleeHit=hit,LastColonyNoise=noise}}
