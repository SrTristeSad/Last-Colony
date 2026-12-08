local Items=require("data.items")
local Recipes=require("data.recipes")
local U={open=false}
local g=love.graphics
local function panel(x,y,w,h)
 g.setColor(.055,.075,.07,.96) g.rectangle("fill",x,y,w,h,8)
 g.setColor(.26,.33,.29) g.rectangle("line",x,y,w,h,8)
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
 panel(w-230,16,214,76)
 label("LAST COLONY  v0.0.2",w-217,27)
 label("Mochila: "..player.inventory:used().."/"..player.inventory.capacity,w-217,49)
 label("I / Tab: inventario",w-217,68)
 panel(16,h-54,w-32,38)
 g.setColor(1,1,1) g.printf(prompt,24,h-43,w-48,"center")
 if U.open and player.survival:alive() then
  g.setColor(0,0,0,.55) g.rectangle("fill",0,0,w,h)
  local x,y=layout()
  panel(x,y,668,408)
  label("MOCHILA",x+18,y+15)
  label("FABRICACAO",x+350,y+15)
  label("I / Esc: fechar",x+535,y+15)
  for i=1,player.inventory.capacity do
   local a=x+18+((i-1)%4)*76
   local b=y+48+math.floor((i-1)/4)*76
   local s=player.inventory.slots[i]
   g.setColor(.13,.18,.16) g.rectangle("fill",a,b,70,70,5)
   g.setColor(s and s.id==player.equipped and {.83,.69,.32} or {.25,.31,.27})
   g.rectangle("line",a,b,70,70,5)
   if s then
    local item=Items[s.id]
    g.setColor(item.color) g.rectangle("fill",a+22,b+7,26,24,4)
    g.setColor(1,1,1) g.printf(item.name,a+2,b+34,66,"center")
    g.printf(tostring(s.n),a+3,b+51,64,"right")
   end
  end
  for i,r in ipairs(Recipes) do
   local a,b=x+350,y+48+(i-1)*88
   local enough=true
   local parts={}
   for id,n in pairs(r.needs) do
    local have=player.inventory:count(id)
    if have<n then enough=false end
    parts[#parts+1]=Items[id].name.." "..have.."/"..n
   end
   table.sort(parts)
   g.setColor(enough and {.19,.32,.23} or {.15,.18,.17})
   g.rectangle("fill",a,b,298,76,5)
   label(Items[r.id].name,a+10,b+8)
   label(table.concat(parts,"  "),a+10,b+29)
   label(enough and "Clique para fabricar" or "Faltam materiais",a+10,b+50)
  end
  label("Clique em um item para usar ou equipar.",x+18,y+366)
  label("Equipado: "..(player.equipped and Items[player.equipped].name or "Nada"),x+350,y+335)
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
  if mx>=a and mx<a+70 and my>=b and my<b+70 then return player:useSlot(i) end
 end
 for i,r in ipairs(Recipes) do
  local a,b=x+350,y+48+(i-1)*88
  if mx>=a and mx<a+298 and my>=b and my<b+76 then
   local _,msg=player.inventory:craft(r)
   return msg
  end
 end
end
return U
