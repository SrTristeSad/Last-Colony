-- SPDX-License-Identifier: GPL-3.0-or-later
local I=require('openmw.interfaces')
local types=require('openmw.types')
local catalog=require('scripts.lastcolony.survival-catalog')

-- Native inventory Use action (drag item onto character). Ground activation
-- remains normal pickup. Clothing remains normal native equip/unequip.
I.ItemUsage.addHandlerForType(types.Miscellaneous,function(item,actor)
    local data=catalog.food[item.recordId] or catalog.treatment[item.recordId]
    if not data then return end
    if actor.type~=types.Player or item.parentContainer~=actor or item.count<1 or types.Actor.isDead(actor) then
        return false
    end
    item:remove(1)
    actor:sendEvent('LastColonyConsume',{id=item.recordId,label=data.label})
    return false
end)
return {}
