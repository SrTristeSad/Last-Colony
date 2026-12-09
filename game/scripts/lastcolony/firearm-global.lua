-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local world=require('openmw.world')
local types=require('openmw.types')
local ammo=require('scripts.lastcolony.firearm')
local rules=require('scripts.lastcolony.melee')
-- The fixture contains exactly one pistol. Bind its loaded resource to the
-- actual native object; if that reference changes, never duplicate ammo.
local magazine={weapon=nil,loaded=0}
local reload,previous,lastStatus
local function equipped()
    local player=world.players[1]
    if not player or not player:isValid() or types.Actor.isDead(player) or
        not player.cell or player.cell.name~='LC Donor Geometry' then return end
    local w=types.Actor.getEquipment(player,types.Actor.EQUIPMENT_SLOT.CarriedRight)
    if not w or w.recordId~='lc_pistol' then return end
    return player,w
end
local function selectWeapon(w)
    if magazine.weapon~=w then
        magazine={weapon=w,loaded=0}; reload=nil; previous=nil; lastStatus=nil
    end
end
local function stock(player)
    local items=types.Actor.inventory(player):findAll(ammo.ammoId)
    local count=0
    for _,item in ipairs(items) do count=count+item.count end
    return items,count
end
local function status(player,force)
    local _,reserve=stock(player)
    local key=tostring(magazine.loaded)..':'..tostring(reserve)..':'..tostring(reload~=nil)
    if force or key~=lastStatus then
        lastStatus=key
        player:sendEvent('LastColonyAmmo',{loaded=magazine.loaded,capacity=ammo.capacity,
            reserve=reserve,reloading=reload~=nil})
    end
end
local function feedback(player,name)
    player:sendEvent('LastColonyGunFeedback',{name=name})
end
local function emitNoise(player)
    local position=player.position
    for _,actor in pairs(world.activeActors) do
        if actor~=player and actor.cell==player.cell and rules.infected(actor.recordId)
            and not types.Actor.isDead(actor) then
            actor:sendEvent('LastColonyNoise',{source=player,position=position})
        end
    end
end
local function onUpdate()
    local player,w=equipped()
    if not player then reload=nil; lastStatus=nil; return end
    selectWeapon(w)
    if reload and core.getSimulationTime()>=reload.finish and not core.isWorldPaused() then
        local plan,total=ammo.planReload(magazine.loaded,stock(player))
        for _,entry in ipairs(plan) do entry.item:remove(entry.count) end
        magazine.loaded=ammo.count(magazine.loaded+total)
        reload=nil
        if total>0 then feedback(player,'ready') end
    end
    status(player)
end
local function request(data)
    if type(data)~='table' or core.isWorldPaused() then return end
    local player,w=equipped()
    if not player or data.player~=player or data.weapon~=w then return end
    selectWeapon(w)
    return player,w
end
local function beginReload(data)
    local player,w=request(data)
    if not player or reload or magazine.loaded>=ammo.capacity then return end
    local _,reserve=stock(player)
    if reserve<=0 then status(player,true); return end
    reload={finish=core.getSimulationTime()+ammo.reloadSeconds}
    feedback(player,'reload')
    status(player,true)
end
local function fire(data)
    local player,w=request(data)
    if not player or reload then return end
    local profile=rules.weapons.lc_pistol
    local condition=types.Item.itemData(w)
    local now=core.getSimulationTime()
    if not rules.canSwing('lc_pistol',condition.condition,now,previous) then return end
    local remaining,ok=ammo.spend(magazine.loaded)
    if not ok then feedback(player,'empty'); status(player,true); return end
    magazine.loaded=remaining
    previous=now
    condition.condition=math.max(0,condition.condition-profile.wear)
    feedback(player,'shot')
    emitNoise(player)
    local target=data.target
    if target and target:isValid() and target.cell==player.cell and rules.infected(target.recordId)
        and not types.Actor.isDead(target)
        and rules.validRange(player.position,target.position,profile.range+.45) then
        target:sendEvent('LastColonyMeleeHit',{attacker=player,weapon='lc_pistol'})
    end
    status(player,true)
end
return {engineHandlers={
    onUpdate=onUpdate,
    onSave=function() return {weapon=magazine.weapon,loaded=magazine.loaded} end,
    onLoad=function(data)
        magazine={weapon=type(data)=='table' and data.weapon or nil,
            loaded=ammo.count(type(data)=='table' and data.loaded or 0)}
        reload=nil; previous=nil; lastStatus=nil
    end,
},eventHandlers={LastColonyReload=beginReload,LastColonyFire=fire}}
