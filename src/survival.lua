local S={}
S.__index=S
function S.new()
 return setmetatable({health=100,hunger=100,thirst=100},S)
end
function S:alive() return self.health>0 end
function S:update(dt,moving)
 if not self:alive() then return end
 local rate=moving and 1.35 or 1
 self.hunger=math.max(0,self.hunger-dt*.16*rate)
 self.thirst=math.max(0,self.thirst-dt*.25*rate)
 local damage=(self.hunger==0 and 1.4 or 0)+(self.thirst==0 and 2.4 or 0)
 self.health=math.max(0,self.health-dt*damage)
end
function S:consume(item)
 if not self:alive() then return false end
 local changed=false
 if item.food and self.hunger<100 then self.hunger=math.min(100,self.hunger+item.food); changed=true end
 if item.drink and self.thirst<100 then self.thirst=math.min(100,self.thirst+item.drink); changed=true end
 if item.heal and self.health<100 then self.health=math.min(100,self.health+item.heal); changed=true end
 return changed
end
return S
