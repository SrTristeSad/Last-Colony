-- Exercise the actual recipe module and mocked native stack interface.
package.path = 'game/?.lua;' .. package.path
local crafting = require('scripts.lastcolony.crafting')
local function check(value, msg) assert(value, msg) end
local function fixture(counts)
    local inventory = { stacks = {}, outputs = {} }
    for id, quantities in pairs(counts) do
        inventory.stacks[id] = {}
        for _, count in ipairs(quantities) do
            local item = { count = count }
            function item:remove(n)
                check(n > 0 and n <= self.count, 'invalid removal')
                self.count = self.count - n
            end
            table.insert(inventory.stacks[id], item)
        end
    end
    function inventory:findAll(id) return self.stacks[id] or {} end
    function inventory:count(id)
        local n = 0
        for _, item in ipairs(self:findAll(id)) do n = n + item.count end
        return n
    end
    local function create(id,count)
        return { moveInto = function(_, inv)
            inv.outputs[id] = (inv.outputs[id] or 0) + count
        end }
    end
    return inventory, create
end

local inv, create = fixture({ lc_scrap = {1,3}, lc_cloth = {1}, lc_components = {2} })
check(crafting.craft(inv,create,crafting.recipe), 'craft failed')
check(inv:count('lc_scrap') == 2, 'split-stack deduction')
check(inv:count('lc_cloth') == 0, 'cloth deduction')
check(inv:count('lc_components') == 1, 'component deduction')
check(inv.outputs.lc_repair_kit == 1, 'output missing')
local ok, reason = crafting.craft(inv,create,crafting.recipe)
check(not ok and reason:find('Cloth',1,true), 'missing ingredient not reported')
check(inv:count('lc_scrap') == 2 and inv.outputs.lc_repair_kit == 1, 'failed request changed inventory')

local empty, noCreate = fixture({})
ok, reason = crafting.craft(empty,noCreate,crafting.recipe)
check(not ok and reason:find('Metal scrap',1,true) and reason:find('Electronic components',1,true),
    'missing multiple ingredients')
check(next(empty.outputs) == nil, 'empty inventory crafted')

local dupe = {ingredients={{id='lc_scrap',count=1},{id='lc_scrap',count=2}}}
check(crafting.plan(inv,dupe)==nil, 'duplicate ingredient overcommit')

local enough = fixture({lc_scrap={2},lc_cloth={1},lc_components={1}})
local success = pcall(crafting.craft,enough,function() error('no output record') end,crafting.recipe)
check(not success and enough:count('lc_scrap')==2 and enough:count('lc_cloth')==1, 'failed output creation consumed inputs')

-- Load the actual global script with a mock of the pinned OpenMW interfaces.
local handler
local playerType, activatorType = {}, {}
local types = { Player=playerType, Activator=activatorType, Actor={ inventory=function(a) return a.inventory end } }
package.loaded['openmw.types']=types
package.loaded['openmw.world']={ createObject=create }
package.loaded['openmw.interfaces']={ Activation={ addHandlerForType=function(kind, fn)
    check(kind==activatorType,'wrong activation type'); handler=fn
end } }
local actor={type=playerType,inventory=inv}
function actor:sendEvent(name,data) self.message={name,data} end
dofile('game/scripts/lastcolony/crafting-global.lua')
check(type(handler)=='function','activation handler missing')
check(handler({recordId='other'},actor)==nil,'other activator overridden')
check(handler({recordId='lc_demo_house_a_counter'},{type={}})==false,'NPC activation')
check(handler({recordId='lc_demo_house_a_counter'},actor)==false,'native activation not suppressed')
check(actor.message[1]=='LastColonyCraftMessage' and not actor.message[2].success,'missing message')

local shown
package.loaded['openmw.ui']={showMessage=function(s) shown=s end}
local localScript=dofile('game/scripts/lastcolony/crafting-player.lua')
localScript.eventHandlers.LastColonyCraftMessage(actor.message[2])
check(shown==actor.message[2].text,'notification not displayed')
print('Crafting tests passed')
