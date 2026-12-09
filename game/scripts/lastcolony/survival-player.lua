-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local self=require('openmw.self')
local types=require('openmw.types')
local ui=require('openmw.ui')
local util=require('openmw.util')
local survival=require('scripts.lastcolony.survival')
local wounds=require('scripts.lastcolony.wounds')
local rules=require('scripts.lastcolony.melee')
local nearby=require('openmw.nearby')

local state=survival.new()
local injuries=wounds.new()
local previous
local widget
local units=69.99125109
local function display(temperature)
    local message=string.format('Hunger %d%%   Thirst %d%%   Cold %d%%   Heat %d%%   Wet %d%%   %.0f C',
        math.floor(state.hunger/10),math.floor(state.thirst/10),math.floor(state.cold/10),
        math.floor(state.heat/10),math.floor(state.wetness),temperature)
    message=message..string.format('\nBleeding %d%%   Infection %d%%%s',math.floor(injuries.bleeding),
        math.floor(injuries.infection),injuries.suppression>0 and ' (suppressed)' or '')
    if not widget then
        widget=ui.create{
            layer='HUD',type=ui.TYPE.Text,
            props={relativePosition=util.vector2(.5,.035),anchor=util.vector2(.5,0),
                text=message,textSize=16,textColor=util.color.rgba(1,1,1,1)}
        }
    else
        widget.layout.props.text=message
        widget:update()
    end
end

local function onUpdate(dt)
    local obj=self.object
    if not obj.cell or obj.cell.name~='LC Donor Geometry' or types.Actor.isDead(obj) then
        previous=nil
        if widget then widget:destroy(); widget=nil end
        return
    end
    local now=core.getGameTime()
    if previous==nil or now<previous then previous=now end
    if core.isWorldPaused() or dt<=0 then return end
    if now-previous<10 then return end
    local elapsed=now-previous
    previous=now
    local p=obj.position
    local env=survival.environment(now,p.x/units,p.y/units)
    env.equipment={}
    for slot,item in pairs(types.Actor.getEquipment(obj)) do
        env.equipment[slot]=item.recordId
    end
    env.swimming=types.Actor.isSwimming(obj)
    local damage=survival.advance(state,elapsed,env)+wounds.advance(injuries,elapsed)
    if damage>0 then
        local health=types.Actor.stats.dynamic.health(self)
        health.current=math.max(0,health.current-damage)
    end
    display(env.temperature)
end

local function bitten(data)
    local obj=self.object
    if type(data)~='table' or not data.attacker or types.Actor.isDead(obj) then return end
    local a=data.attacker
    if not a:isValid() or not rules.infected(a.recordId) or types.Actor.isDead(a)
        or not obj.cell or obj.cell.name~='LC Donor Geometry' or a.cell~=obj.cell
        or not rules.validRange(a.position,obj.position,rules.infectedProfiles[a.recordId].range) then return end
    local eye=util.vector3(0,0,1.4*rules.units)
    if nearby.castRay(a.position+eye,obj.position+eye,
        {ignore=a,collisionType=nearby.COLLISION_TYPE.World+nearby.COLLISION_TYPE.Door+
            nearby.COLLISION_TYPE.HeightMap}).hit then return end
    local health=types.Actor.stats.dynamic.health(self)
    health.current=rules.afterHit(health.current,rules.infectedProfiles[a.recordId].damage)
    wounds.bite(injuries)
    ui.showMessage('Infected bite: bleeding and infection.')
end
return {
    engineHandlers={
        onUpdate=onUpdate,
        onSave=function()
            return {needs=survival.new(state),injuries=wounds.new(injuries)}
        end,
        onLoad=function(saved)
            saved=type(saved)=='table' and saved or {}
            state=survival.new(saved.needs or saved)
            injuries=wounds.new(saved.injuries)
            previous=nil
        end,
    },
    eventHandlers={
        LastColonyBite=bitten,
        LastColonyConsume=function(data)
            if type(data)~='table' or types.Actor.isDead(self.object) then return end
            if survival.consume(state,data.id) then
                ui.showMessage('Consumed: '..tostring(data.label))
                return
            end
            local heal=wounds.treat(injuries,data.id)
            if heal~=nil then
                if heal>0 then
                    local health=types.Actor.stats.dynamic.health(self)
                    health.current=math.min(health.base+health.modifier,health.current+heal)
                end
                ui.showMessage('Used: '..tostring(data.label))
            end
        end,
    },
}
