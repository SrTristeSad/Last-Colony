-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure perception/state logic. Coordinates are metres.
local M = {
    acquireRadius = 16,
    retainRadius = 22,
    memorySeconds = 6,
    hearingRadius = 26,
    muffledFactor = .45,
    stopDistance = 1.5,
    retargetDistance = 1.5,
}

local function distance(a,b)
    local dx,dy,dz=a.x-b.x,a.y-b.y,a.z-b.z
    return math.sqrt(dx*dx+dy*dy+dz*dz)
end

local function copy(p)
    return {x=p.x,y=p.y,z=p.z}
end

function M.canHear(listener,source,muffled,multiplier)
    return distance(listener,source)<=M.hearingRadius*(multiplier or 1)*(muffled and M.muffledFactor or 1)
end

function M.new()
    return {mode='idle', lastSeen=nil, unseen=0, issued=nil}
end

function M.step(state, observation, dt)
    dt=math.max(0,math.min(dt,.5))
    local me=observation.position
    if not observation.alive then
        state.mode='idle'
        state.lastSeen=nil
    else
        local target=observation.target
        local radius=(state.mode=='idle' and M.acquireRadius or M.retainRadius)*(observation.vision or 1)
        if target and observation.visible and distance(me,target)<=radius then
            state.lastSeen=copy(target)
            state.unseen=0
            state.mode='pursue'
        elseif observation.heard then
            state.lastSeen=copy(observation.heard)
            state.unseen=0
            state.mode='investigate'
        elseif state.lastSeen then
            state.unseen=state.unseen+dt
            if state.unseen>=M.memorySeconds or distance(me,state.lastSeen)<=M.stopDistance then
                state.lastSeen=nil
                state.mode='idle'
            else
                if state.mode~='investigate' then state.mode='search' end
            end
        else
            state.mode='idle'
        end
    end

    local goal=state.lastSeen
    if not goal or distance(me,goal)<=M.stopDistance then
        state.issued=nil
        if observation.travelling then return {kind='stop'} end
        return nil
    end
    if not observation.travelling or not state.issued or distance(state.issued,goal)>=M.retargetDistance then
        state.issued=copy(goal)
        return {kind='travel',goal=copy(goal)}
    end
    return nil
end

return M
