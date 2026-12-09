-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure crafting rules: all inventory state belongs to OpenMW.
local M = {}
M.recipe = {
    output = 'lc_repair_kit',
    count = 1,
    ingredients = {
        { id = 'lc_scrap', count = 2, name = 'Metal scrap' },
        { id = 'lc_cloth', count = 1, name = 'Cloth' },
        { id = 'lc_components', count = 1, name = 'Electronic components' },
    },
}

-- Plan exact stack deductions without changing any native inventory counts.
function M.plan(inventory, recipe)
    local plan, missing, required, labels = {}, {}, {}, {}
    local order = {}
    for _, input in ipairs(recipe.ingredients) do
        if not required[input.id] then
            order[#order + 1] = input.id
            required[input.id] = 0
            labels[input.id] = input.name or input.id
        end
        required[input.id] = required[input.id] + input.count
    end
    for _, id in ipairs(order) do
        local remaining = required[id]
        for _, item in ipairs(inventory:findAll(id)) do
            if remaining == 0 then break end
            if item.count > 0 then
                local take = math.min(item.count, remaining)
                plan[#plan + 1] = { item = item, count = take }
                remaining = remaining - take
            end
        end
        if remaining > 0 then
            missing[#missing + 1] = tostring(remaining) .. ' ' .. labels[id]
        end
    end
    if #missing > 0 then
        return nil, 'Missing: ' .. table.concat(missing, ', ')
    end
    return plan
end

function M.craft(inventory, createObject, recipe)
    local plan, reason = M.plan(inventory, recipe)
    if not plan then return false, reason end
    -- Create the disabled output before consuming anything. Native remove
    -- changes stack counts immediately, with side effects deferred by OpenMW.
    -- A successful request queues native inventory insertion; this API does
    -- not offer an atomic multi-operation transaction on engine exceptions.
    local result = createObject(recipe.output, recipe.count)
    for _, deduction in ipairs(plan) do
        deduction.item:remove(deduction.count)
    end
    result:moveInto(inventory)
    return true, 'Crafted: Repair kit'
end

return M
