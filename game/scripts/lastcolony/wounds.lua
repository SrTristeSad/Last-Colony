-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fictional infection and injury game mechanics, not a medical model.
local clamp=require('scripts.lastcolony.needs').clamp
local M={}
function M.new(saved)
    saved=type(saved)=='table' and saved or {}
    return {bleeding=clamp(saved.bleeding or 0,0,100),
        infection=clamp(saved.infection or 0,0,100),
        suppression=clamp(saved.suppression or 0,0,7200)}
end
function M.bite(state)
    state.bleeding=clamp(state.bleeding+25,0,100)
    state.infection=clamp(state.infection+12,0,100)
end
function M.treat(state,id)
    if id=='lc_bandage' then
        state.bleeding=clamp(state.bleeding-60,0,100)
        return 0
    elseif id=='lc_inhibitor' then
        state.infection=clamp(state.infection-30,0,100)
        state.suppression=7200
        return 0
    elseif id=='lc_medkit' then
        state.bleeding=0
        return 20
    end
    return nil
end
function M.advance(state,seconds)
    if type(seconds)~='number' or seconds~=seconds or seconds<=0 or seconds==math.huge then return 0 end
    local remaining=math.min(seconds,86400)
    local damage=0
    while remaining>0 do
        local step=math.min(remaining,60)
        if state.suppression>0 then step=math.min(step,state.suppression) end
        remaining=remaining-step
        local h=step/3600
        state.bleeding=clamp(state.bleeding-6*h,0,100)
        if state.suppression>0 then
            state.suppression=math.max(0,state.suppression-step)
        elseif state.infection>0 then
            state.infection=clamp(state.infection+9*h,0,100)
        end
        damage=damage+h*(state.bleeding*.16+math.max(0,state.infection-45)*.20)
    end
    return damage
end
return M
