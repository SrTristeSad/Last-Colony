local Building=require("src.building")
local Combat=require("src.combat")
local W={}
W.__index=W
function W.new()
 local self=setmetatable({size=30,objects={}},W)
 self.buildings=Building.new(self.size)
 local rng=love.math.newRandomGenerator(42)
 for y=1,28 do
  for x=1,28 do
   if (x-15)^2+(y-15)^2>9 and rng:random()<.15 then
    local p=rng:random()
    local kind=p<.45 and "wood" or p<.72 and "stone" or p<.90 and "berry" or "water"
    self.objects[#self.objects+1]={x=x+.5,y=y+.5,kind=kind,amount=kind=="water" and 5 or 3}
   end
  end
 end
 -- Guaranteed early resources close to spawn.
 local starter={{12.5,15.5,"wood"},{17.5,15.5,"stone"},{15.5,12.5,"berry"},{15.5,17.5,"water"}}
 for _,s in ipairs(starter) do
  self.objects[#self.objects+1]={x=s[1],y=s[2],kind=s[3],amount=6}
 end
 self.enemies=Combat.spawn(self)
 return self
end
function W:blocked(x,y,r)
 if x-r<0 or y-r<0 or x+r>self.size or y+r>self.size then return true end
 for _,o in ipairs(self.objects) do
  if o.amount>0 and (o.kind=="wood" or o.kind=="stone") and (x-o.x)^2+(y-o.y)^2<(r+.32)^2 then return true end
 end
 return self.buildings:blocked(x,y,r)
end
function W:nearest(x,y)
 local best,d=nil,1.45^2
 for _,o in ipairs(self.objects) do
  local v=(x-o.x)^2+(y-o.y)^2
  if o.amount>0 and v<d then best,d=o,v end
 end
 return best
end
return W
