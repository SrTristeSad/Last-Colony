-- Original textured terrain fallback and asset-based scenery.
local Iso=require("src.iso")
local Art=require("src.art")
local S={tiles={}}
local g=love.graphics
local function hash(x,y) return ((x*73856093+y*19349663)%10007)/10007 end
local function clamp(v) return math.max(0,math.min(1,v)) end
local function tileTexture(kind,seed)
 local data=love.image.newImageData(128,64)
 local base=kind=="dirt" and {.35,.29,.19} or {.27,.34,.18}
 for y=0,63 do
  for x=0,127 do
   local inside=math.abs((x+.5-64)/64)+math.abs((y+.5-32)/32)<=1
   if inside then
    local a=love.math.noise(x*.045+seed*17,y*.075)
    local b=love.math.noise(x*.21,y*.23+seed*13)
    local grain=(hash(x+seed*37,y)-.5)*.09
    local v=(a-.5)*.16+(b-.5)*.10+grain
    data:setPixel(x,y,clamp(base[1]+v),clamp(base[2]+v),clamp(base[3]+v*.8),1)
   end
  end
 end
 local img=g.newImage(data)
 img:setFilter("linear","linear")
 return img
end
function S.init()
 for _,kind in ipairs({"grass","dirt"}) do
  S.tiles[kind]={}
  for i=1,6 do S.tiles[kind][i]=tileTexture(kind,i) end
 end
end
function S.ground(world)
 for y=0,world.size-1 do
  for x=0,world.size-1 do
   local a,b=Iso.project(x,y)
   -- Dirt clearing with a subtle irregular boundary; grid only in build mode.
   local d=(x-15)^2+(y-15)^2
   local kind=d<6+hash(x,y)*5 and "dirt" or "grass"
   if not Art.tile(kind,a,b,Iso.w,Iso.h) then
    local img=S.tiles[kind][1+math.floor(hash(x,y)*6)]
    g.setColor(1,1,1)
    g.draw(img,a-Iso.w/2,b,0,Iso.w/128,Iso.h/64)
   end
  end
 end
end
function S.decor(world)
 local occupied={}
 for _,o in ipairs(world.objects) do occupied[math.floor(o.x)..":"..math.floor(o.y)]=true end
 local out={}
 local names={"fern","grassTuft","pebbles","leaves","shrub"}
 if not Art.ready then return out end
 for y=1,world.size-2 do
  for x=1,world.size-2 do
   local key=x..":"..y
   if not occupied[key] and not world.buildings.floors[key] and (x-15)^2+(y-15)^2>12 and hash(x+91,y+13)<.24 then
    out[#out+1]={x=x+.5,y=y+.5,decor=names[1+math.floor(hash(x+23,y+11)*#names)]}
   end
  end
 end
 return out
end
function S.resource(o)
 local x,y=Iso.project(o.x+.5,o.y+.5)
 local name
 if o.kind=="wood" then name=o.amount==0 and "stump" or (o.amount==1 and "chopped" or (hash(math.floor(o.x),math.floor(o.y))>.70 and "pine" or "tree"))
 elseif o.kind=="stone" then name=o.amount==0 and "rubble" or (o.amount==1 and "cracked" or "rock")
 elseif o.kind=="berry" then name=o.amount==0 and "picked" or "berries"
 elseif o.kind=="water" and o.amount>0 then
  local a,b=Iso.project(math.floor(o.x),math.floor(o.y))
  return Art.tile("waterTile",a,b,Iso.w,Iso.h)
 end
 if not name then return false end
 return Art.draw(name,x,y) or (o.amount>0 and Art.draw(o.kind=="wood" and "tree" or o.kind=="stone" and "rock" or "berries",x,y))
end
function S.fallbackResource(o,x,y)
 if o.amount<=0 then return end
 if o.kind=="wood" then
  g.setColor(.15,.10,.06,.6) g.ellipse("fill",x+4,y+2,14,5)
  g.setColor(.26,.18,.10) g.polygon("fill",x-5,y,x+4,y,x+3,y-44,x-2,y-44)
  g.setColor(.50,.34,.17) g.line(x-2,y-3,x-1,y-40)
  for i=1,22 do
   local u=hash(i+math.floor(o.x)*19,math.floor(o.y)*7)
   local v=hash(i+math.floor(o.y)*31,math.floor(o.x)*13)
   local px=x+(u-.5)*43
   local py=y-43+(v-.5)*37
   local c=.8+hash(i,7)*.4
   g.setColor(.18*c,.29*c,.12*c)
   g.ellipse("fill",px+3,py+3,12+u*6,10+v*5)
   g.setColor(.29*c,.40*c,.18*c)
   g.ellipse("fill",px-2,py-3,10+u*6,8+v*5)
  end
 elseif o.kind=="stone" then
  g.setColor(.21,.23,.21) g.polygon("fill",x-17,y,x-13,y-14,x+3,y-23,x+16,y-12,x+14,y+3)
  g.setColor(.49,.50,.43) g.polygon("fill",x-13,y-14,x+3,y-23,x+16,y-12,x+2,y-8)
  g.setColor(.36,.38,.33) g.polygon("fill",x-17,y,x-13,y-14,x+2,y-8,x+2,y+3)
  g.setColor(.62,.61,.52,.65) g.line(x-11,y-13,x+3,y-21,x+11,y-15)
 elseif o.kind=="berry" then
  for i=1,12 do
   local u,v=hash(i,11),hash(i,31)
   g.setColor(.18+u*.12,.31+v*.13,.13) g.ellipse("fill",x+(u-.5)*30,y-7-v*9,8,6)
  end
  for i=1,7 do
   g.setColor(.65,.17,.20) g.circle("fill",x+(hash(i,9)-.5)*25,y-5-hash(i,3)*13,2)
  end
 elseif o.kind=="water" then
  g.setColor(.13,.22,.19) g.ellipse("fill",x,y,25,13)
  g.setColor(.25,.45,.49) g.ellipse("fill",x,y-1,21,10)
  g.setColor(.56,.73,.70,.45) g.ellipse("line",x-2,y-3,15,5)
 end
end
return S
