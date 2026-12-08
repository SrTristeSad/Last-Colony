local I={}
I.__index=I
function I.new() return setmetatable({items={},capacity=40},I) end
function I:count()
 local n=0
 for _,v in pairs(self.items) do n=n+v end
 return n
end
function I:add(id,n)
 if n<=0 or self:count()+n>self.capacity then return false end
 self.items[id]=(self.items[id] or 0)+n
 return true
end
return I
