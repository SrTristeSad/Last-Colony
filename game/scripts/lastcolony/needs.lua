-- SPDX-License-Identifier: GPL-3.0-or-later
-- Adapted from BasicNeeds/need.lua (Antti Joutsi, 2023), and its
-- game-time accumulation pattern in state.lua.
-- Original snapshot: vendor/BasicNeeds, commit e8f2dfc3ce96c63c9d495aaa771e7da999245107.
-- Removed Morrowind spell, localization, widget and rest dependencies.
local M={}
function M.clamp(v,low,high)
    if type(v)~='number' or v~=v or v==math.huge or v==-math.huge then return low end
    return math.max(low,math.min(high,v))
end
function M.status(value)
    return 1+math.floor(M.clamp(value,0,1000)/200)
end
function M.mod(value,change)
    return M.clamp(value+change,0,1000)
end
return M
