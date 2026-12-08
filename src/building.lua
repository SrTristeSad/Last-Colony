local Definitions=require("data.buildings")
local Inventory=require("src.inventory")
local B={}
B.__index=B
function B.new(size)
 return setmetatable({size=size,floors={},edges={},furniture={}},B)
end
local function key(x,y) return x..":"..y end
local function edgeKey(x,y,rotation) return key(x,y)..":"..rotation end
local function distance(x,y,a,b)
 return (x-a)^2+(y-b)^2
end
local function circleRect(x,y,r,a,b,c,d)
 local dx=x-math.max(a,math.min(c,x))
 local dy=y-math.max(b,math.min(d,y))
 return dx*dx+dy*dy<r*r
end
local function edgeBlocked(e,x,y,r)
 if e.kind=="door" and e.open then return false end
 if e.rotation==0 then
  return circleRect(x,y,r,e.x,e.y-.06,e.x+1,e.y+.06)
 end
 return circleRect(x,y,r,e.x-.06,e.y,e.x+.06,e.y+1)
end
function B:blocked(x,y,r)
 for _,e in pairs(self.edges) do if edgeBlocked(e,x,y,r) then return true end end
 for _,o in pairs(self.furniture) do
  if circleRect(x,y,r,o.x+.16,o.y+.16,o.x+.84,o.y+.84) then return true end
 end
 return false
end
function B:canPlace(kind,x,y,rotation,player,world)
 local def=Definitions[kind]
 if not def or (rotation~=0 and rotation~=1) then return false,"Estrutura invalida" end
 if x<0 or y<0 or x>=self.size or y>=self.size then return false,"Fora do mapa" end
 if distance(x+.5,y+.5,player.x,player.y)>4^2 then return false,"Muito distante" end
 local k=key(x,y)
 if def.layer=="floor" and self.floors[k] then return false,"Ja existe piso" end
 if def.layer~="floor" and not self.floors[k] then return false,"Construa um piso primeiro" end
 if def.layer=="edge" and self.edges[edgeKey(x,y,rotation)] then return false,"Borda ocupada" end
 if def.layer=="furniture" and self.furniture[k] then return false,"Espaco ocupado" end
 for _,o in ipairs(world.objects) do
  if o.amount>0 and math.floor(o.x)==x and math.floor(o.y)==y then return false,"Remova o recurso primeiro" end
 end
 if def.layer=="edge" and edgeBlocked({kind=kind,x=x,y=y,rotation=rotation},player.x,player.y,player.radius) then
  return false,"Personagem no caminho"
 end
 if def.layer=="furniture" and circleRect(player.x,player.y,player.radius,x+.16,y+.16,x+.84,y+.84) then
  return false,"Personagem no caminho"
 end
 for _,e in ipairs(world.enemies or {}) do
  if e.health>0 then
   if def.layer=="edge" and edgeBlocked({kind=kind,x=x,y=y,rotation=rotation},e.x,e.y,e.radius) then return false,"Inimigo no caminho" end
   if def.layer=="furniture" and circleRect(e.x,e.y,e.radius,x+.16,y+.16,x+.84,y+.84) then return false,"Inimigo no caminho" end
  end
 end
 for id,n in pairs(def.needs) do if player.inventory:count(id)<n then return false,"Faltam materiais" end end
 return true,"Construir "..def.name
end
function B:place(kind,x,y,rotation,player,world)
 local ok,msg=self:canPlace(kind,x,y,rotation,player,world)
 if not ok then return false,msg end
 local def=Definitions[kind]
 for id,n in pairs(def.needs) do assert(player.inventory:remove(id,n)) end
 local o={kind=kind,x=x,y=y,rotation=rotation,open=false}
 if def.slots then o.inventory=Inventory.new(def.slots) end
 if def.layer=="floor" then self.floors[key(x,y)]=o
 elseif def.layer=="edge" then self.edges[edgeKey(x,y,rotation)]=o
 else self.furniture[key(x,y)]=o end
 return true,"Construido: "..def.name
end
function B:target(x,y,rotation)
 local k=key(x,y)
 local ek=edgeKey(x,y,rotation)
 if self.edges[ek] then return self.edges,self.edges[ek],ek end
 if self.furniture[k] then return self.furniture,self.furniture[k],k end
 if self.floors[k] then return self.floors,self.floors[k],k end
end
function B:demolish(x,y,rotation,player)
 if distance(x+.5,y+.5,player.x,player.y)>4^2 then return false,"Muito distante" end
 local group,o,k=self:target(x,y,rotation)
 if not o then return false,"Nada para desmontar" end
 if o.inventory and o.inventory:used()>0 then return false,"Esvazie o bau primeiro" end
 if o.kind=="floor" and (self.furniture[k] or self.edges[edgeKey(x,y,0)] or self.edges[edgeKey(x,y,1)]) then
  return false,"Remova as estruturas sobre o piso"
 end
 local copy=player.inventory:clone()
 for id,n in pairs(Definitions[o.kind].needs) do
  local refund=math.floor(n/2)
  if refund>0 and not copy:add(id,refund) then return false,"Mochila sem espaco para materiais" end
 end
 player.inventory.slots=copy.slots
 group[k]=nil
 return true,"Desmontado: "..Definitions[o.kind].name
end
function B:nearest(x,y,kind)
 local best,d=nil,1.7^2
 local function check(o,a,b)
  if kind and o.kind~=kind then return end
  local v=distance(x,y,a,b)
  if v<d then best,d=o,v end
 end
 for _,o in pairs(self.furniture) do check(o,o.x+.5,o.y+.5) end
 for _,o in pairs(self.edges) do
  if o.kind=="door" then check(o,o.x+(o.rotation==0 and .5 or 0),o.y+(o.rotation==1 and .5 or 0)) end
 end
 return best
end
function B:toggleDoor(o,player,enemies)
 if not o or o.kind~="door" then return false,"Porta invalida" end
 if o.open then
  local closed={kind="door",x=o.x,y=o.y,rotation=o.rotation,open=false}
  if edgeBlocked(closed,player.x,player.y,player.radius) then return false,"Saia da passagem" end
  for _,e in ipairs(enemies or {}) do if e.health>0 and edgeBlocked(closed,e.x,e.y,e.radius) then return false,"Inimigo na passagem" end end
 end
 o.open=not o.open
 return true,o.open and "Porta aberta" or "Porta fechada"
end
return B
