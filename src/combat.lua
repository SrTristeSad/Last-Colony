local Definitions=require("data.enemies")
local Inventory=require("src.inventory")
local Items=require("data.items")
local Iso=require("src.iso")
local C={}
local function dist(x,y,a,b) return math.sqrt((x-a)^2+(y-b)^2) end

function C.enemy(kind,x,y)
 local d=assert(Definitions[kind])
 return {kind=kind,x=x,y=y,radius=.22,health=d.health,maxHealth=d.health,state="idle",cooldown=0,flash=0,homeX=x,homeY=y}
end

function C.spawn(world)
 local out={}
 local locations={{5.5,5.5,"zombie"},{24.5,6.5,"zombie"},{7.5,24.5,"wolf"},{24.5,24.5,"wolf"},{15.5,24.5,"zombie"},{24.5,15.5,"zombie"}}
 for _,p in ipairs(locations) do
  local placed=false
  for dy=-2,2 do
   for dx=-2,2 do
    local x,y=p[1]+dx,p[2]+dy
    if not placed and not world:blocked(x,y,.22) then
     out[#out+1]=C.enemy(p[3],x,y)
     placed=true
    end
   end
  end
 end
 return out
end

-- Sample the segment between actors to prevent hits through solid walls.
function C.clear(world,x,y,tx,ty)
 local n=math.max(1,math.ceil(dist(x,y,tx,ty)/.12))
 for i=0,n do
  local t=i/n
  if world:blocked(x+(tx-x)*t,y+(ty-y)*t,.045) then return false end
 end
 return true
end

local function step(e,world,tx,ty,dt,speed)
 local dx,dy=tx-e.x,ty-e.y
 local length=math.sqrt(dx*dx+dy*dy)
 if length<.02 then return end
 local travel=math.min(length,speed*dt)
 dx,dy=dx/length*travel,dy/length*travel
 -- Direct motion first, then local steering around obstacles.
 local candidates={{dx,dy},{dx,0},{0,dy},{-dy,dx},{dy,-dx}}
 for _,v in ipairs(candidates) do
  if v[1]~=0 or v[2]~=0 then
   local nx,ny=e.x+v[1],e.y+v[2]
   if not world:blocked(nx,ny,e.radius) then
    e.x,e.y=nx,ny
    return
   end
  end
 end
end

function C.update(world,player,dt)
 player.attackCooldown=math.max(0,(player.attackCooldown or 0)-dt)
 player.attackFlash=math.max(0,(player.attackFlash or 0)-dt)
 player.damageFlash=math.max(0,(player.damageFlash or 0)-dt)
 for _,e in ipairs(world.enemies) do
  e.flash=math.max(0,e.flash-dt)
  e.cooldown=math.max(0,e.cooldown-dt)
  if e.health>0 and player.survival:alive() then
   local d=Definitions[e.kind]
   local distance=dist(e.x,e.y,player.x,player.y)
   if distance<=d.detect and C.clear(world,e.x,e.y,player.x,player.y) then e.state="chase" end
   if e.state=="chase" and distance>d.detect+3 then e.state="return" end
   if e.state=="chase" then
    if distance<=d.reach and C.clear(world,e.x,e.y,player.x,player.y) then
     if e.cooldown==0 then
      player.survival.health=math.max(0,player.survival.health-d.damage)
      player.damageFlash=.2
      e.cooldown=d.interval
     end
    else step(e,world,player.x,player.y,dt,d.speed) end
   elseif e.state=="return" then
    if dist(e.x,e.y,e.homeX,e.homeY)<.15 then e.state="idle"
    else step(e,world,e.homeX,e.homeY,dt,d.speed*.65) end
   end
  end
 end
end

function C.attack(world,player)
 if not player.survival:alive() then return false,"Sobrevivente morto" end
 if (player.attackCooldown or 0)>0 then return false,"Aguarde o ataque" end
 local item=player.equipped and player.inventory:count(player.equipped)>0 and Items[player.equipped]
 local weapon=item and item.weapon or {damage=8,reach=1.1,interval=.65}
 local best,range=nil,weapon.reach
 for _,e in ipairs(world.enemies) do
  local d=dist(player.x,player.y,e.x,e.y)
  if e.health>0 and d<=range and C.clear(world,player.x,player.y,e.x,e.y) then best,range=e,d end
 end
 player.attackCooldown=weapon.interval
 player.attackFlash=.18
 if not best then return false,"Ataque sem alvo" end
 local sx,sy=Iso.project(best.x-player.x,best.y-player.y)
 if math.atan2 then player.direction=math.floor((math.atan2(sy,sx)+math.pi/8)/(math.pi/4))%8 end
 best.health=math.max(0,best.health-weapon.damage)
 best.flash=.2
 if best.health==0 then
  best.state="dead"
  best.inventory=Inventory.new(8)
  for id,n in pairs(Definitions[best.kind].loot) do assert(best.inventory:add(id,n)) end
  return true,Definitions[best.kind].name.." derrotado"
 end
 best.state="chase"
 return true,Definitions[best.kind].name.." -"..weapon.damage.." HP"
end

function C.nearestLoot(world,player)
 local best,range=nil,1.6
 for _,e in ipairs(world.enemies) do
  local d=dist(player.x,player.y,e.x,e.y)
  if e.health==0 and e.inventory and e.inventory:used()>0 and d<=range and C.clear(world,player.x,player.y,e.x,e.y) then best,range=e,d end
 end
 return best
end

function C.nearestThreat(world,player)
 local best,range=nil,5
 for _,e in ipairs(world.enemies) do
  local d=dist(player.x,player.y,e.x,e.y)
  if e.health>0 and d<=range then best,range=e,d end
 end
 return best
end
return C
