local Iso=require("src.iso")
local R={}
local g=love.graphics
function R.draw(world,player,zoom)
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
 local entities={{x=player.x,y=player.y,kind="player"}}
 for _,o in ipairs(world.objects) do if o.amount>0 then entities[#entities+1]=o end end
 table.sort(entities,function(a,b) return a.x+a.y<b.x+b.y end)
 for _,o in ipairs(entities) do
  local x,y=Iso.project(o.x,o.y)
  g.setColor(0,0,0,.24)
  g.ellipse("fill",x+5,y+3,15,7)
  if o.kind=="wood" then
   g.setColor(.35,.22,.12) g.rectangle("fill",x-4,y-28,8,28)
   g.setColor(.12,.27,.16) g.circle("fill",x,y-38,23)
   g.setColor(.24,.43,.23) g.circle("fill",x-7,y-45,15)
  elseif o.kind=="stone" then
   g.setColor(.48,.51,.51) g.polygon("fill",x-16,y,x-13,y-13,x+3,y-20,x+15,y-7,x+12,y+3)
  else
   g.setColor(.18,.24,.30) g.rectangle("fill",x-7,y-20,14,20,4)
   g.setColor(.75,.57,.39) g.circle("fill",x,y-26,7)
  end
 end
 g.pop()
 g.setColor(1,1,1)
end
return R
