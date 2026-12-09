-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local self=require('openmw.self')
local types=require('openmw.types')
local ui=require('openmw.ui')
local util=require('openmw.util')
local survival=require('scripts.lastcolony.survival')

local state=survival.new()
local previous
local widget
local units=69.99125109
local function display(temperature)
    local message=string.format('Hunger %d%%   Thirst %d%%   Cold %d%%   Heat %d%%   Wet %d%%   %.0f C',
        math.floor(state.hunger/10),math.floor(state.thirst/10),math.floor(state.cold/10),
        math.floor(state.heat/10),math.floor(state.wetness),temperature)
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
    local damage=survival.advance(state,elapsed,env)
    if damage>0 then
        local health=types.Actor.stats.dynamic.health(self)
        health.current=math.max(0,health.current-damage)
    end
    display(env.temperature)
end

return {
    engineHandlers={
        onUpdate=onUpdate,
        onSave=function() return survival.new(state) end,
        onLoad=function(saved) state=survival.new(saved); previous=nil end,
    },
    eventHandlers={
        LastColonyConsume=function(data)
            if type(data)=='table' and survival.consume(state,data.id) then
                ui.showMessage('Consumed: '..tostring(data.label))
            end
        end,
    },
}
