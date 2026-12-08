local Iso=require("src.iso")
local BuildView=require("src.build_view")
local CombatView=require("src.combat_view")
local Scenery=require("src.scenery")
local Character=require("src.character_view")
local Art=require("src.art")
local R={}
local g=love.graphics
function R.init()
 Art.init()
 Scenery.init()
end
function R.draw(world,player,zoom,mode)
 local cx,cy=Iso.project(player.x,player.y)
 local w,h=g.getDimensions()
 g.push()
 g.translate(w/2,h/2)
 g.scale(zoom)
 g.translate(-cx,-cy)
 Scenery.ground(world)
 for _,o in pairs(world.buildings.floors) do BuildView.floor(o) end
 local entities={{x=player.x,y=player.y,kind="player"}}
 for _,o in pairs(world.buildings.edges) do
  entities[#entities+1]={x=o.x+(o.rotation==0 and .5 or 0),y=o.y+(o.rotation==1 and .5 or 0),structure=o}
 end
 for _,o in pairs(world.buildings.furniture) do
  entities[#entities+1]={x=o.x+.5,y=o.y+.5,structure=o}
 end
 for _,o in ipairs(world.objects) do
  if o.amount>0 or Art.ready then entities[#entities+1]=o end
 end
 for _,o in ipairs(Scenery.decor(world)) do entities[#entities+1]=o end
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
  elseif o.decor then Art.draw(o.decor,x,y+Iso.h/2)
  elseif o.kind=="player" then
   Character.draw(player,x,y)
   CombatView.attack(player,x,y)
  else
   if nearby==o then
    g.setColor(.94,.79,.40,.68) g.ellipse("line",x,y,18,9)
   end
   if not Scenery.resource(o) then Scenery.fallbackResource(o,x,y) end
  end
 end
 if mode then BuildView.preview(world,player,mode) end
 g.pop()
 -- Subtle edge shading, without changing the world or camera.
 g.setColor(.04,.06,.04,.14)
 g.rectangle("fill",0,0,w,8)
 g.rectangle("fill",0,h-8,w,8)
 g.setColor(1,1,1)
end
return R
