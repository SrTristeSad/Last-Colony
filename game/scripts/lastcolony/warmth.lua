-- SPDX-License-Identifier: MIT
-- Port of Zara Survival Engine's BodyStatusController.GetWarmthLevel().
-- Copyright (c) 2020-2021 Vadim Gromov.
-- MIT notice: vendor/Zara/LICENSE; source commit e7f1671af8c47abe1c19acb2a83be20f85ec2f97.
-- Simplifies the cancelling temperature terms; clamps fixture inputs.
-- No Zara inventory, disease engine or Unity dependency.
local M={}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function M.level(temp,wetness,wind,coldResistance)
    local wet=-clamp(wetness,0,100)/100*10
    wind=clamp(wind,0,35)
    local windBonus=math.min(0,(wind*(temp/35)-wind)/35*15)
    local resistance=clamp(coldResistance,0,100)
    return temp+wet+windBonus-22+resistance/2
end
return M
