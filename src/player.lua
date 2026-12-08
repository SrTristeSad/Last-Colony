local Iso=require("src.iso")
local Inventory=require("src.inventory")
local P={}
P.__index=P
function P.new() return setmetatable({x=15,y=15,speed=3,radius=.22,inventory=Inventory.new()},P) end
function P:update(dt,world)
 local k=love.keyboard.isDown
 local sx=(k("d","right") and 1 or 0)-(k("a","left") and 1 or 0)
 local sy=(k("s","down") and 1 or 0)-(k("w","up") and 1 or 0)
 local x,y=Iso.unproject(sx,sy)
 local len=math.sqrt(x*x+y*y)
 if len==0 then return end
 x,y=x/len*self.speed*dt,y/len*self.speed*dt
 if not world:blocked(self.x+x,self.y,self.radius) then self.x=self.x+x end
 if not world:blocked(self.x,self.y+y,self.radius) then self.y=self.y+y end
end
function P:collect(world)
 local o=world:nearest(self.x,self.y)
 if not o then return "Nenhum recurso proximo" end
 if not self.inventory:add(o.kind,1) then return "Inventario cheio" end
 o.amount=o.amount-1
 return o.kind=="wood" and "Madeira coletada" or "Pedra coletada"
end
return P
