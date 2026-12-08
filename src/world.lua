local W = {}
W.__index=W
function W.new()
 local self=setmetatable({size=30,objects={}},W)
 local rng=love.math.newRandomGenerator(42)
 for y=1,28 do
  for x=1,28 do
   if (x-15)^2+(y-15)^2>9 and rng:random()<0.12 then
    local kind=rng:random()<0.7 and "wood" or "stone"
    self.objects[#self.objects+1]={x=x+.5,y=y+.5,kind=kind,amount=3}
   end
  end
 end
 return self
end
function W:blocked(x,y,r)
 if x-r<0 or y-r<0 or x+r>self.size or y+r>self.size then return true end
 for _,o in ipairs(self.objects) do
  if o.amount>0 and (x-o.x)^2+(y-o.y)^2<(r+.32)^2 then return true end
 end
 return false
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
