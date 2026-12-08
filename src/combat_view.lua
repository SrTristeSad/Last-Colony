local Iso=require("src.iso")
local Def=require("data.enemies")
local V={}
local g=love.graphics
function V.draw(e,x,y)
 if e.health<=0 then
  g.setColor(.12,.14,.12,.55) g.ellipse("fill",x,y,17,7)
  g.setColor(Def[e.kind].color) g.ellipse("fill",x,y-3,14,5)
  if e.inventory and e.inventory:used()>0 then
   g.setColor(.93,.76,.32) g.rectangle("fill",x-4,y-15,8,7,2)
  end
  return
 end
 g.setColor(0,0,0,.27) g.ellipse("fill",x+3,y+2,14,6)
 g.setColor(e.flash>0 and {1,.35,.30} or Def[e.kind].color)
 if e.kind=="wolf" then
  g.ellipse("fill",x,y-11,15,8)
  g.circle("fill",x+12,y-15,6)
  g.polygon("fill",x+8,y-18,x+8,y-25,x+14,y-19)
  g.line(x-12,y-12,x-22,y-19)
  g.line(x-8,y-7,x-9,y,x+7,y-7,x+9,y)
 else
  g.rectangle("fill",x-8,y-23,16,17,3)
  g.circle("fill",x,y-29,7)
  g.line(x-6,y-7,x-5,y,x+5,y-7,x+6,y)
  g.line(x-7,y-19,x-13,y-12)
  g.line(x+7,y-19,x+13,y-12)
 end
 if e.state=="chase" or e.health<e.maxHealth then
  g.setColor(.10,.12,.10) g.rectangle("fill",x-17,y-43,34,4)
  g.setColor(.84,.24,.24) g.rectangle("fill",x-17,y-43,34*e.health/e.maxHealth,4)
 end
end
function V.attack(player,x,y)
 if (player.attackFlash or 0)<=0 then return end
 local a=player.direction*math.pi/4
 g.setColor(.95,.84,.49,.8)
 g.setLineWidth(3)
 g.arc("line","open",x,y-10,24,a-.75,a+.75)
 g.setLineWidth(1)
end
return V
