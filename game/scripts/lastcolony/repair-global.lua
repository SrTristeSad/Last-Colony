-- SPDX-License-Identifier: GPL-3.0-or-later
local I=require('openmw.interfaces')
local types=require('openmw.types')
local repair=require('scripts.lastcolony.repair')

local function notify(actor,message)
    actor:sendEvent('LastColonyCraftMessage',{text=message})
end

-- Use the existing native inventory and item-use pathway. Do not create a
-- shadow durability, inventory or equipment store.
I.ItemUsage.addHandlerForType(types.Miscellaneous,function(item,actor)
    if item.recordId~='lc_repair_kit' then return end
    if actor.type~=types.Player or item.parentContainer~=actor or item.count<1 then return false end
    local weapon=types.Actor.getEquipment(actor,types.Actor.EQUIPMENT_SLOT.CarriedRight)
    if not weapon or not repair.maximum[weapon.recordId] then
        notify(actor,'Equip a supported melee weapon first.')
        return false
    end
    local data=types.Item.itemData(weapon)
    local nextCondition,reason=repair.plan(weapon.recordId,data.condition)
    if not nextCondition then notify(actor,reason); return false end
    data.condition=nextCondition
    item:remove(1)
    notify(actor,'Weapon repaired.')
    return false
end)
return {}
