-- SPDX-License-Identifier: GPL-3.0-or-later
local I = require('openmw.interfaces')
local types = require('openmw.types')
local world = require('openmw.world')
local crafting = require('scripts.lastcolony.crafting')

-- Only this original workbench is overridden. Native pickup, other
-- activators, inventory, save state and containers remain engine-owned.
I.Activation.addHandlerForType(types.Activator, function(obj, actor)
    if obj.recordId ~= 'lc_demo_house_a_counter' then return end
    if actor.type ~= types.Player then return false end
    local inventory = types.Actor.inventory(actor)
    local ok, message = crafting.craft(inventory, world.createObject, crafting.recipe)
    actor:sendEvent('LastColonyCraftMessage', { text = message, success = ok })
    if ok then print('LC_CRAFT_QUEUED lc_repair_kit') end
    return false
end)

return {}
