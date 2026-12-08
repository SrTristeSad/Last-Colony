-- Original layered silhouette; replace later with directional PNG frames.
local V={}
local g=love.graphics
local function limb(x,y,x2,y2,width,c)
 g.setLineWidth(width+2) g.setColor(.12,.13,.12) g.line(x,y,x2,y2)
 g.setLineWidth(width) g.setColor(c) g.line(x,y,x2,y2)
end
function V.draw(p,x,y)
 local a=p.direction*math.pi/4
 local dx,dy=math.cos(a),math.sin(a)
 local walk=p.moving and math.sin(p.walk) or 0
 local bob=math.abs(walk)*1.5
 local z=y-bob
 g.setColor(.05,.06,.05,.27) g.ellipse("fill",x+5,y+2,16,7)
 local pants={.27,.30,.27}
 local coat=(p.damageFlash or 0)>0 and {1,.29,.23} or {.43,.43,.28}
 local skin={.74,.54,.36}
 local lx=x-4+dx*walk*5
 local rx=x+4-dx*walk*5
 limb(x-4,z-16,lx,y+dy*walk*3,6,pants)
 limb(x+4,z-16,rx,y-dy*walk*3,6,{.21,.25,.23})
 g.setColor(.15,.15,.12) g.ellipse("fill",lx+dx*2,y+dy*walk*3,5,2.7)
 g.ellipse("fill",rx+dx*2,y-dy*walk*3,5,2.7)
 local arm=walk*4
 limb(x-7,z-32,x-10+dx*arm,z-19,6,coat)
 limb(x+7,z-32,x+10-dx*arm,z-19,6,coat)
 g.setColor(skin) g.circle("fill",x-10+dx*arm,z-18,3)
 g.circle("fill",x+10-dx*arm,z-18,3)
 g.setColor(.19,.20,.16) g.polygon("fill",x-9,z-34,x+9,z-34,x+7,z-15,x-7,z-15)
 g.setColor(coat) g.polygon("fill",x-7,z-33,x+7,z-33,x+5,z-16,x-5,z-16)
 g.setColor(.62,.59,.40,.7) g.line(x-5,z-31,x-4,z-18)
 g.setColor(.24,.22,.15) g.rectangle("fill",x-7,z-19,14,4,1)
 g.setColor(.65,.57,.34) g.rectangle("fill",x-2,z-19,4,3)
 if dy<.3 then
  g.setColor(.20,.24,.19) g.rectangle("fill",x-6,z-34,12,15,4)
  g.setColor(.36,.38,.26) g.rectangle("fill",x-5,z-33,10,12,3)
  g.setColor(.52,.49,.33) g.line(x-4,z-29,x+4,z-29)
 end
 g.setColor(.21,.18,.13) g.ellipse("fill",x,z-39,7,9)
 g.setColor(skin) g.ellipse("fill",x+dx*1.4,z-38,5.5,7)
 g.setColor(.26,.23,.15) g.ellipse("fill",x-dx*1.7,z-43,6,4)
 if dy>-.6 then
  g.setColor(.20,.18,.14) g.circle("fill",x+dx*3-1,z-39,1)
  g.setColor(.48,.33,.20) g.line(x+dx*2-1,z-35,x+dx*2+2,z-35)
 end
 if p.equipped then
  local hx=x+10-dx*arm
  g.setLineWidth(2.5) g.setColor(.49,.31,.15)
  g.line(hx,z-18,hx+7+dx*5,z-36)
  g.setColor(.64,.66,.61)
  if p.equipped=="spear" then g.polygon("fill",hx+5+dx*5,z-35,hx+11+dx*5,z-46,hx+10+dx*5,z-34)
  else g.polygon("fill",hx+2+dx*5,z-39,hx+14+dx*5,z-36,hx+12+dx*5,z-30,hx+3+dx*5,z-34) end
 end
 g.setLineWidth(1)
end
return V
