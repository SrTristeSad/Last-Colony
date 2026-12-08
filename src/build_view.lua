local Iso=require("src.iso")
local Definitions=require("data.buildings")
local Art=require("src.art")
local V={}
local g=love.graphics
local function tile(x,y)
 local a,b=Iso.project(x,y)
 local c,d=Iso.project(x+1,y)
 local e,f=Iso.project(x+1,y+1)
 local j,k=Iso.project(x,y+1)
 return a,b,c,d,e,f,j,k
end
function V.floor(o)
 g.setColor(.48,.32,.18) g.polygon("fill",tile(o.x,o.y))
 g.setColor(.27,.18,.10) g.polygon("line",tile(o.x,o.y))
 for i=1,3 do
  local a,b=Iso.project(o.x+i/4,o.y)
  local c,d=Iso.project(o.x+i/4,o.y+1)
  g.line(a,b,c,d)
 end
end
function V.entity(o)
 local x,y=Iso.project(o.x+.5,o.y+.5)
 -- Pack walls are cell-centred, while our collision walls lie on edges.
 -- Keep precise original wall geometry rather than misaligning the hitbox.
 if o.kind=="chest" and Art.draw("chest",x,y+Iso.h/2) then return end
 if o.kind=="bench" then
  local image=Art.images.bench
  if image and Art.draw("bench",x,y+Iso.h/2,image.scale*.65) then return end
 end
 if o.kind=="wall" or o.kind=="door" then
  local a,b=Iso.project(o.x,o.y)
  local c,d=Iso.project(o.x+(o.rotation==0 and 1 or 0),o.y+(o.rotation==1 and 1 or 0))
  if o.kind=="door" and o.open then
   g.setColor(.55,.37,.20) g.line(a,b,a,b-46,c,d-46,c,d)
   return
  end
  g.setColor(o.kind=="door" and {.43,.27,.13} or {.62,.43,.24})
  g.polygon("fill",a,b,c,d,c,d-46,a,b-46)
  g.setColor(.29,.19,.10) g.polygon("line",a,b,c,d,c,d-46,a,b-46)
  if o.kind=="door" then
   g.setColor(.84,.69,.34) g.circle("fill",a+(c-a)*.77,b+(d-b)*.77-20,2)
  else
   for i=1,3 do local t=i/4; g.line(a+(c-a)*t,b+(d-b)*t,a+(c-a)*t,b+(d-b)*t-46) end
  end
 elseif o.kind=="chest" or o.kind=="bench" then
  local tall=o.kind=="chest" and 16 or 27
  g.setColor(.33,.22,.12) g.polygon("fill",x-21,y-tall,x,y+10-tall,x,y+10,x-21,y)
  g.setColor(.43,.30,.17) g.polygon("fill",x,y+10-tall,x+21,y-tall,x+21,y,x,y+10)
  g.setColor(.67,.47,.26) g.polygon("fill",x-21,y-tall,x,y-10-tall,x+21,y-tall,x,y+10-tall)
  g.setColor(.25,.16,.09) g.polygon("line",x-21,y-tall,x,y-10-tall,x+21,y-tall,x,y+10-tall)
  if o.kind=="chest" then g.setColor(.85,.72,.35) g.rectangle("fill",x+7,y-8,5,5) end
 end
end
function V.cursor(player,zoom,mx,my)
 local w,h=g.getDimensions()
 local px,py=Iso.project(player.x,player.y)
 local x,y=Iso.unproject((mx-w/2)/zoom+px,(my-h/2)/zoom+py)
 return math.floor(x),math.floor(y)
end
function V.preview(world,player,mode)
 local x,y=mode.x,mode.y
 if x<0 or y<0 or x>=world.size or y>=world.size then return end
 local ok
 if mode.kind=="demolish" then
  local _,o=world.buildings:target(x,y,mode.rotation)
  ok=o~=nil and (x+.5-player.x)^2+(y+.5-player.y)^2<=16
 else ok=world.buildings:canPlace(mode.kind,x,y,mode.rotation,player,world) end
 g.setColor(ok and {.24,.85,.43,.36} or {.91,.25,.24,.36})
 g.polygon("fill",tile(x,y))
 g.setColor(ok and {.36,1,.55} or {1,.38,.34})
 g.polygon("line",tile(x,y))
 local def=Definitions[mode.kind]
 if (def and def.layer=="edge") or mode.kind=="demolish" then
  local a,b=Iso.project(x,y)
  local c,d=Iso.project(x+(mode.rotation==0 and 1 or 0),y+(mode.rotation==1 and 1 or 0))
  g.setLineWidth(4) g.line(a,b,c,d) g.setLineWidth(1)
 end
end
function V.hud(mode,player)
 local w,h=g.getDimensions()
 g.setColor(.055,.075,.07,.94) g.rectangle("fill",16,h-130,w-32,68,6)
 g.setColor(1,1,1)
 g.print("1 Piso | 2 Parede | 3 Porta | 4 Bau | 5 Bancada | 6 Desmontar",28,h-120)
 local def=Definitions[mode.kind]
 local parts={}
 if def then
  local Items=require("data.items")
  for id,n in pairs(def.needs) do parts[#parts+1]=Items[id].name.." "..player.inventory:count(id).."/"..n end
  table.sort(parts)
 end
 g.print((def and def.name or "Desmontar").."  "..table.concat(parts,"  ").."  | R: girar | Clique: confirmar | B: sair",28,h-94)
end
return V
