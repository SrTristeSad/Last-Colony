-- SPDX-License-Identifier: GPL-3.0-or-later
local need=require('scripts.lastcolony.needs')
local warmth=require('scripts.lastcolony.warmth')
local catalog=require('scripts.lastcolony.survival-catalog')
local M={}
local clamp=need.clamp

function M.new(saved)
    saved=type(saved)=='table' and saved or {}
    return {
        hunger=clamp(saved.hunger or 0,0,1000),
        thirst=clamp(saved.thirst or 0,0,1000),
        wetness=clamp(saved.wetness or 0,0,100),
        cold=clamp(saved.cold or 0,0,1000),
        heat=clamp(saved.heat or 0,0,1000),
    }
end

function M.clothing(equipment)
    local cold,water=0,0
    local seen={}
    for _,id in pairs(equipment) do
        local garment=catalog.clothes[id]
        if garment and not seen[id] then
            cold=cold+garment.cold
            water=water+garment.water
            seen[id]=true
        end
    end
    return clamp(cold,0,100),clamp(water,0,100)
end

-- The current synthetic block is one interior CELL. Use its authored house
-- bounds for shelter and a deterministic cold-weather cycle until the
-- real weather/3DWorld integration supplies these values.
function M.environment(gameTime,x,y)
    local sheltered=y>11.2 and y<16.8 and ((x>14.2 and x<21.8) or (x>34.2 and x<41.8))
    local hour=(gameTime/3600)%24
    local outdoor=8+5*math.cos((hour-14)*math.pi/12)
    return {temperature=sheltered and 18 or outdoor, wind=sheltered and 0 or 4, sheltered=sheltered}
end

function M.consume(state,id)
    local item=catalog.food[id]
    if not item then return false end
    state.hunger=need.mod(state.hunger,-item.hunger)
    state.thirst=need.mod(state.thirst,-item.thirst)
    return true
end

function M.advance(state,seconds,env)
    if type(seconds)~='number' or seconds~=seconds or seconds<=0 or seconds==math.huge then return 0 end
    -- Bounded subdivisions make waiting/sleeping less frame-rate dependent.
    local remaining=math.min(seconds,24*3600)
    local damage=0
    while remaining>0 do
        local step=math.min(remaining,60)
        remaining=remaining-step
        local h=step/3600
        local cold,water=M.clothing(env.equipment or {})
        state.hunger=need.mod(state.hunger,32*h)
        state.thirst=need.mod(state.thirst,(62+(env.active and 25 or 0))*h)
        if env.swimming then
            state.wetness=clamp(state.wetness+160*h*(1-water/100),0,100)
        elseif env.raining and not env.sheltered then
            state.wetness=clamp(state.wetness+70*h*(1-water/100),0,100)
        else
            state.wetness=clamp(state.wetness-(env.sheltered and 90 or 35)*h,0,100)
        end
        local level=warmth.level(env.temperature,state.wetness,env.wind,cold)
        state.cold=need.mod(state.cold,(level < -5 and (-level-5)*9 or -80)*h)
        state.heat=need.mod(state.heat,(level > 5 and (level-5)*9 or -80)*h)
        state.thirst=need.mod(state.thirst,math.max(0,level-5)*2*h)
        -- Only critical deficits cause native health loss; tuning is provisional.
        damage=damage+h*(math.max(0,state.hunger-800)/200*6+
            math.max(0,state.thirst-800)/200*12+
            math.max(0,state.cold-800)/200*10+
            math.max(0,state.heat-800)/200*10)
    end
    return damage
end

function M.status(value) return need.status(value) end
return M
