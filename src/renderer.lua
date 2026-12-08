local Iso=require("src.iso")
local BuildView=require("src.build_view")
local CombatView=require("src.combat_view")
local R={}
local g=love.graphics
function R.draw(world,player,zoom,mode)
 local cx,cy=Iso.project(player.x,player.y)
 local w,h=g.getDimensions()
 g.push()
 g.translate(w/2,h/2)
 g.scale(zoom)
 g.translate(-cx,-cy)
 for y=0,world.size-1 do
  for x=0,world.size-1 do
   local a,b=Iso.project(x,y)
   local c,d=Iso.project(x+1,y)
   local e,f=Iso.project(x+1,y+1)
   local j,k=Iso.project(x,y+1)
   local shade=((x*13+y*7)%5)*.012
   g.setColor(.23+shade,.34+shade,.22+shade)
   g.polygon("fill",a,b,c,d,e,f,j,k)
   g.setColor(.18,.26,.17,.45)
   g.polygon("line",a,b,c,d,e,f,j,k)
  end
 end
 for _,o in pairs(world.buildings.floors) do BuildView.floor(o) end
 local entities={{x=player.x,y=player.y,kind="player"}}
 for _,o in pairs(world.buildings.edges) do
  entities[#entities+1]={x=o.x+(o.rotation==0 and .5 or 0),y=o.y+(o.rotation==1 and .5 or 0),structure=o}
 end
 for _,o in pairs(world.buildings.furniture) do
  entities[#entities+1]={x=o.x+.5,y=o.y+.5,structure=o}
 end
 for _,o in ipairs(world.objects) do if o.amount>0 then entities[#entities+1]=o end end
 for _,e in ipairs(world.enemies) do entities[#entities+1]={x=e.x,y=e.y,enemy=e} end
 table.sort(entities,function(a,b)
  local da,db=a.x+a.y,b.x+b.y
  if da==db then return a.x<b.x end
  return da<db
 end)
 local nearby=world:nearest(player.x,player.y)
 for _,o in ipairs(entities) do
  local x,y=Iso.project(o.x,o.y)
  if o.structure then BuildView.entity(o.structure)
  elseif o.enemy then CombatView.draw(o.enemy,x,y)
  else
  g.setColor(0,0,0,.24)
  g.ellipse("fill",x+5,y+3,15,7)
  if nearby==o then
   g.setColor(.95,.79,.39,.85) g.ellipse("line",x,y,21,10)
  end
  if o.kind=="wood" then
   g.setColor(.35,.22,.12) g.rectangle("fill",x-4,y-28,8,28)
   g.setColor(.12,.27,.16) g.circle("fill",x,y-38,23)
   g.setColor(.24,.43,.23) g.circle("fill",x-7,y-45,15)
  elseif o.kind=="stone" then
   g.setColor(.48,.51,.51) g.polygon("fill",x-16,y,x-13,y-13,x+3,y-20,x+15,y-7,x+12,y+3)
  elseif o.kind=="berry" then
   g.setColor(.19,.43,.18) g.ellipse("fill",x,y-9,17,12)
   g.setColor(.78,.22,.31)
   for i=1,5 do g.circle("fill",x-15+i*5,y-10+(i%2)*5,3) end
  elseif o.kind=="water" then
   g.setColor(.19,.39,.48) g.ellipse("fill",x,y,23,11)
   g.setColor(.30,.67,.79) g.ellipse("fill",x-1,y-2,18,8)
  else
   local walk=math.sin(player.walk)
   local angle=player.direction*math.pi/4
   local bob=player.moving and math.abs(walk)*2 or 0
   g.setColor(.19,.23,.28)
   g.line(x-4,y-9-bob,x-5+walk*3,y)
   g.line(x+4,y-9-bob,x+5-walk*3,y)
   g.setColor((player.damageFlash or 0)>0 and {1,.32,.30} or {.34,.46,.45}) g.rectangle("fill",x-8,y-24-bob,16,16,4)
   g.setColor(.75,.57,.39) g.circle("fill",x,y-28-bob,7)
   g.setColor(.22,.19,.15) g.circle("fill",x+math.cos(angle)*4,y-28-bob+math.sin(angle)*4,2)
   if player.equipped then
    g.setColor(.65,.45,.24) g.line(x+8,y-16-bob,x+15,y-30-bob)
    g.setColor(.7,.73,.74) g.line(x+10,y-32-bob,x+20,y-28-bob)
   end
   CombatView.attack(player,x,y)
  end
  end
 end
 if mode then BuildView.preview(world,player,mode) end
 g.pop()
 g.setColor(1,1,1)
end
return R
