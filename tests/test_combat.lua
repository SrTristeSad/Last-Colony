local Combat=require("src.combat")
local Inventory=require("src.inventory")
local Survival=require("src.survival")
local p={x=2,y=2,direction=0,inventory=Inventory.new(),survival=Survival.new()}
local e=Combat.enemy("zombie",3,2)
local world={enemies={e},blocked=function() return false end}
assert(Combat.attack(world,p))
assert(e.health==47)
assert(not Combat.attack(world,p))
Combat.update(world,p,1)
assert(p.inventory:add("spear",1))
p.equipped="spear"
assert(Combat.attack(world,p) and e.health==24)
Combat.update(world,p,1)
assert(Combat.attack(world,p) and e.health==1)
Combat.update(world,p,1)
assert(Combat.attack(world,p) and e.health==0)
assert(e.inventory:count("cloth")==2 and Combat.nearestLoot(world,p)==e)
assert(e.inventory:transferSlot(1,p.inventory))
local enemy=Combat.enemy("wolf",2.5,2)
world.enemies={enemy}
local before=p.survival.health
Combat.update(world,p,.05)
assert(p.survival.health<before)
world.blocked=function(_,x) return x>=2.15 and x<=2.35 end
p.attackCooldown=0
assert(not Combat.attack(world,p))
assert(enemy.health==enemy.maxHealth)
before=p.survival.health
enemy.cooldown=0
Combat.update(world,p,.05)
assert(p.survival.health==before)
print("Last Colony combat tests passed")
