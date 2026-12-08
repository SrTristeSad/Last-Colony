local Iso=require("src.iso")
local Inventory=require("src.inventory")
local Survival=require("src.survival")
local Items=require("data.items")
local P={}
P.__index=P
function P.new()
 local self=setmetatable({x=15,y=15,speed=3,radius=.22,inventory=Inventory.new(),survival=Survival.new(),direction=0,walk=0,moving=false,cooldown=0,attackCooldown=0,attackFlash=0,damageFlash=0,equipped=nil},P)
 self.inventory:add("berry",2)
 self.inventory:add("water",2)
 return self
end
function P:update(dt,world,locked)
 self.cooldown=math.max(0,self.cooldown-dt)
 self.moving=false
 if self.survival:alive() and not locked then
  local k=love.keyboard.isDown
  local sx=(k("d","right") and 1 or 0)-(k("a","left") and 1 or 0)
  local sy=(k("s","down") and 1 or 0)-(k("w","up") and 1 or 0)
  local x,y=Iso.unproject(sx,sy)
  local len=math.sqrt(x*x+y*y)
  if len>0 then
   local speed=self.speed*(self.survival.hunger==0 and .7 or 1)
   x,y=x/len*speed*dt,y/len*speed*dt
   local ox,oy=self.x,self.y
   if not world:blocked(self.x+x,self.y,self.radius) then self.x=self.x+x end
   if not world:blocked(self.x,self.y+y,self.radius) then self.y=self.y+y end
   self.moving=ox~=self.x or oy~=self.y
   self.direction=math.floor((math.atan2(sy,sx)+math.pi/8)/(math.pi/4))%8
  end
 end
 if self.moving then self.walk=self.walk+dt*10 else self.walk=0 end
 self.survival:update(dt,self.moving)
end
function P:collect(world)
 if not self.survival:alive() then return "Sobrevivente morto" end
 if self.cooldown>0 then return "Aguarde" end
 local o=world:nearest(self.x,self.y)
 if not o then return "Nenhum recurso proximo" end
 local tool=self.equipped and Items[self.equipped]
 local boosted=tool and tool.tool==o.kind and self.inventory:count(self.equipped)>0
 local amount=math.min(o.amount,boosted and 2 or 1)
 amount=math.min(amount,self.inventory:freeFor(o.kind))
 if amount==0 then return "Mochila cheia" end
 if not self.inventory:add(o.kind,amount) then return "Mochila cheia" end
 o.amount=o.amount-amount
 self.cooldown=.35
 return "+"..amount.." "..Items[o.kind].name
end
function P:useSlot(i)
 if not self.survival:alive() then return "Sobrevivente morto" end
 local slot=self.inventory.slots[i]
 if not slot then return "Espaco vazio" end
 local item=Items[slot.id]
 if item.tool or item.weapon then
  self.equipped=self.equipped~=slot.id and slot.id or nil
  return self.equipped and ("Equipado: "..item.name) or "Equipamento guardado"
 end
 if self.survival:consume(item) then
  self.inventory:useSlot(i)
  return "Usado: "..item.name
 end
 return "Nao pode usar agora"
end
return P
