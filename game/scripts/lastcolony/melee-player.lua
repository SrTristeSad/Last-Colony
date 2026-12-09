-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local self=require('openmw.self')
local types=require('openmw.types')
local input=require('openmw.input')
local camera=require('openmw.camera')
local nearby=require('openmw.nearby')
local util=require('openmw.util')
local I=require('openmw.interfaces')
local ui=require('openmw.ui')
local animation=require('openmw.animation')
local rules=require('scripts.lastcolony.melee')
local held=false
local overridden=false
local previous=nil
local pending=nil

local function override(value)
    if value~=overridden then
        I.Controls.overrideCombatControls(value)
        overridden=value
    end
    if value then self.controls.use=self.ATTACK_TYPE.NoAttack end
end
local function onFrame()
    local obj=self.object
    local inFixture=obj.cell and obj.cell.name=='LC Donor Geometry'
    local weapon=inFixture and types.Actor.getEquipment(obj,types.Actor.EQUIPMENT_SLOT.CarriedRight)
    local profile=weapon and rules.weapons[weapon.recordId]
    override(not not profile)
    local down=input.getBooleanActionValue('Use')
    local pressed=down and not held
    held=down
    if not profile or I.UI.getMode() or types.Actor.isDead(obj)
        or camera.getMode()~=camera.MODE.FirstPerson then pending=nil; return end
    if core.isWorldPaused() then return end
    local now=core.getSimulationTime()
    local condition=types.Item.itemData(weapon).condition
    if pending and (pending.weapon~=weapon or now<pending.started) then pending=nil end
    if not pending then
        if not pressed then return end
        if not rules.canSwing(weapon.recordId,condition,now,previous) then
            if condition and condition<=0 then ui.showMessage('Weapon needs repair.') end
            return
        end
        previous=now
        pending={weapon=weapon,started=now,impact=now+profile.windup}
        animation.playLastColonyGesture(self,profile.gesture)
        return
    end
    if now<pending.impact then return end
    pending=nil
    if not condition or condition<=0 then return end
    local yaw=camera.getYaw()+camera.getExtraYaw()
    local pitch=camera.getPitch()+camera.getExtraPitch()
    local direction=util.transform.rotateZ(yaw):apply(
        util.transform.rotateX(pitch):apply(util.vector3(0,1,0)))
    local start=camera.getPosition()
    -- The first physical hit wins, so walls and other objects block a swing.
    local result=nearby.castRay(start,start+direction*(profile.range*rules.units),
        {ignore=obj,collisionType=nearby.COLLISION_TYPE.Default})
    local target=result.hitObject
    if target and not rules.infected(target.recordId) then target=nil end
    core.sendGlobalEvent('LastColonySwing',{player=obj,weapon=weapon.recordId,target=target})
end

local function bitten(data)
    local obj=self.object
    if type(data)~='table' or not data.attacker or types.Actor.isDead(obj) then return end
    local a=data.attacker
    if not a:isValid() or not rules.infected(a.recordId) or types.Actor.isDead(a)
        or not obj.cell or obj.cell.name~='LC Donor Geometry' or a.cell~=obj.cell
        or not rules.validRange(a.position,obj.position,rules.bite.range) then return end
    local eye=util.vector3(0,0,1.4*rules.units)
    if nearby.castRay(a.position+eye,obj.position+eye,
        {ignore=a,collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
            nearby.COLLISION_TYPE.HeightMap}).hit then return end
    local health=types.Actor.stats.dynamic.health(self)
    health.current=rules.afterHit(health.current,rules.bite.damage)
    ui.showMessage('Infected hit you.')
end
return {engineHandlers={onFrame=onFrame,onLoad=function()
    held=false; previous=nil; pending=nil; override(false)
end},eventHandlers={LastColonyBite=bitten}}
