local Items=require("data.items")
local Recipes=require("data.recipes")
local Art=require("src.art")
local U={open=false,chest=nil,station=nil}
local g=love.graphics
local function panel(x,y,w,h)
 g.setColor(.10,.12,.105,.96) g.rectangle("fill",x,y,w,h,8)
 g.setColor(.37,.38,.29) g.rectangle("line",x,y,w,h,8)
end
local function label(s,x,y)
 g.setColor(.92,.95,.91) g.print(s,x,y)
end
local function bar(name,v,x,y,color)
 label(name.." "..math.floor(v),x,y)
 g.setColor(.15,.19,.17) g.rectangle("fill",x,y+18,150,6,3)
 g.setColor(color) g.rectangle("fill",x,y+18,150*v/100,6,3)
end
local function layout()
 local w,h=g.getDimensions()
 return math.floor((w-668)/2),math.floor((h-408)/2)
end
function U.draw(player,world,prompt)
 local w,h=g.getDimensions()
 panel(16,16,184,116)
 bar("Vida",player.survival.health,29,25,{.77,.27,.30})
 bar("Fome",player.survival.hunger,29,59,{.78,.61,.26})
 bar("Sede",player.survival.thirst,29,93,{.24,.57,.79})
 panel(w-230,16,214,96)
 label("LAST COLONY  v0.0.5",w-217,27)
 label("Mochila: "..player.inventory:used().."/"..player.inventory.capacity,w-217,49)
 label("I / Tab: inventario",w-217,68)
 label(Art.ready and "Arte HD: ativa" or "Arraste WildCamp_FREE.zip",w-217,87)
 panel(16,h-54,w-32,38)
 g.setColor(1,1,1) g.printf(prompt,24,h-43,w-48,"center")
 if U.open and player.survival:alive() then
  g.setColor(0,0,0,.55) g.rectangle("fill",0,0,w,h)
  local x,y=layout()
  panel(x,y,668,408)
  label("MOCHILA",x+18,y+15)
  label(U.chest and (U.chest.kind=="chest" and "BAU" or "SAQUE") or (U.station and "BANCADA" or "FABRICACAO"),x+350,y+15)
  label("I / Esc: fechar",x+535,y+15)
  for i=1,player.inventory.capacity do
   local a=x+18+((i-1)%4)*76
   local b=y+48+math.floor((i-1)/4)*76
   local s=player.inventory.slots[i]
   g.setColor(.17,.19,.15) g.rectangle("fill",a,b,70,70,5)
   g.setColor(s and s.id==player.equipped and {.83,.69,.32} or {.25,.31,.27})
   g.rectangle("line",a,b,70,70,5)
   if s then
    local item=Items[s.id]
    if not Art.icon(s.id,a+15,b+3,40,33) then g.setColor(item.color) g.rectangle("fill",a+22,b+7,26,24,4) end
    g.setColor(1,1,1) g.printf(item.name,a+2,b+34,66,"center")
    g.printf(tostring(s.n),a+3,b+51,64,"right")
   end
  end
  if U.chest then
   for i=1,U.chest.inventory.capacity do
    local a=x+350+((i-1)%4)*76
    local b=y+48+math.floor((i-1)/4)*76
    local s=U.chest.inventory.slots[i]
    g.setColor(.13,.18,.16) g.rectangle("fill",a,b,70,70,5)
    g.setColor(.25,.31,.27) g.rectangle("line",a,b,70,70,5)
    if s then
     if not Art.icon(s.id,a+15,b+3,40,33) then g.setColor(Items[s.id].color) g.rectangle("fill",a+22,b+7,26,24,4) end
     g.setColor(1,1,1) g.printf(Items[s.id].name,a+2,b+34,66,"center")
     g.printf(tostring(s.n),a+3,b+51,64,"right")
    end
   end
  else
  for i,r in ipairs(Recipes) do
   if not r.station or r.station==U.station then
   local a,b=x+350,y+48+(i-1)*58
   local enough=true
   local parts={}
   for id,n in pairs(r.needs) do
    local have=player.inventory:count(id)
    if have<n then enough=false end
    parts[#parts+1]=Items[id].name.." "..have.."/"..n
   end
   table.sort(parts)
   g.setColor(enough and {.19,.32,.23} or {.15,.18,.17})
   g.rectangle("fill",a,b,298,54,5)
   label(Items[r.id].name,a+10,b+4)
   label(table.concat(parts,"  "),a+10,b+20)
   label(enough and "Clique para fabricar" or "Faltam materiais",a+10,b+36)
  end
  end
  end
  label(U.chest and "Clique para transferir a pilha." or "Clique em um item para usar ou equipar.",x+18,y+366)
  label("Equipado: "..(player.equipped and Items[player.equipped].name or "Nada"),x+350,y+350)
 end
 if not player.survival:alive() then
  g.setColor(0,0,0,.75) g.rectangle("fill",0,0,w,h)
  g.setColor(1,1,1) g.printf("VOCE MORREU\nR: iniciar nova partida",0,h/2-26,w,"center")
 end
end
function U.click(player,mx,my)
 if not U.open or not player.survival:alive() then return end
 local x,y=layout()
 for i=1,player.inventory.capacity do
  local a=x+18+((i-1)%4)*76
  local b=y+48+math.floor((i-1)/4)*76
  if mx>=a and mx<a+70 and my>=b and my<b+70 then
   if U.chest then
    if U.chest.kind~="chest" then return "Retire itens do saque" end
    local _,msg=player.inventory:transferSlot(i,U.chest.inventory)
    if player.equipped and player.inventory:count(player.equipped)==0 then player.equipped=nil end
    return msg
   end
   return player:useSlot(i)
  end
 end
 if U.chest then
  for i=1,U.chest.inventory.capacity do
   local a=x+350+((i-1)%4)*76
   local b=y+48+math.floor((i-1)/4)*76
   if mx>=a and mx<a+70 and my>=b and my<b+70 then
    local _,msg=U.chest.inventory:transferSlot(i,player.inventory)
    return msg
   end
  end
  return
 end
 for i,r in ipairs(Recipes) do
  local a,b=x+350,y+48+(i-1)*58
  if (not r.station or r.station==U.station) and mx>=a and mx<a+298 and my>=b and my<b+54 then
   local _,msg=player.inventory:craft(r)
   return msg
  end
 end
end
function U.close()
 U.open=false
 U.chest=nil
 U.station=nil
end
function U.show(chest,station)
 U.open=true
 U.chest=chest
 U.station=station
end
return U
