-- SPDX-License-Identifier: GPL-3.0-or-later
local core=require('openmw.core')
local world=require('openmw.world')
local types=require('openmw.types')
local rules=require('scripts.lastcolony.melee')
local previous

local function swing(data)
    if type(data)~='table' then return end
    local player=world.players[1]
    if not player or data.player~=player or not player:isValid() or types.Actor.isDead(player)
        or not player.cell or player.cell.name~='LC Donor Geometry' or core.isWorldPaused() then return end
    local weapon=types.Actor.getEquipment(player,types.Actor.EQUIPMENT_SLOT.CarriedRight)
    if not weapon or weapon.recordId~=data.weapon then return end
    local profile=rules.weapons[weapon.recordId]
    if not profile or profile.ranged then return end
    local condition=types.Item.itemData(weapon)
    local now=core.getSimulationTime()
    if not rules.canSwing(weapon.recordId,condition.condition,now,previous) then return end
    previous=now
    -- No arbitrary damage supplied by the caller. The receiving NPC checks
    -- distance and obstruction again before applying native health damage.
    local target=data.target
    if target and target:isValid() and target.cell==player.cell and rules.infected(target.recordId)
        and not types.Actor.isDead(target)
        and rules.validRange(player.position,target.position,profile.range+.45) then
        condition.condition=math.max(0,condition.condition-profile.wear)
        target:sendEvent('LastColonyMeleeHit',{attacker=player,weapon=weapon.recordId})
    end
end
return {engineHandlers={onLoad=function() previous=nil end},
    eventHandlers={LastColonySwing=swing}}
