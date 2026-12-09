-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure inventory repair policy. The native item stores its own condition.
local M={}
M.maximum={lc_knife=80,lc_axe=120,lc_pistol=100}
function M.plan(id,condition)
    local maximum=M.maximum[id]
    if not maximum then return nil,'Equip a supported weapon first.' end
    if type(condition)~='number' or condition~=condition then
        return nil,'Weapon condition unavailable.'
    end
    if condition>=maximum then return nil,'Weapon is already in good condition.' end
    return math.min(maximum,math.max(0,condition)+40)
end
return M
