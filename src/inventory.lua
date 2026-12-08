local Items=require("data.items")
local I={}
I.__index=I

function I.new(capacity)
 return setmetatable({slots={},capacity=capacity or 16},I)
end

function I:count(id)
 local n=0
 for i=1,self.capacity do
  local s=self.slots[i]
  if s and (not id or s.id==id) then n=n+s.n end
 end
 return n
end

function I:freeFor(id)
 local item=Items[id]
 if not item then return 0 end
 local n=0
 for i=1,self.capacity do
  local s=self.slots[i]
  if not s then n=n+item.stack
  elseif s.id==id then n=n+item.stack-s.n end
 end
 return n
end

local function validAmount(n)
 return type(n)=="number" and n>0 and n<math.huge and n==math.floor(n)
end

function I:add(id,n)
 if not validAmount(n) or not Items[id] or self:freeFor(id)<n then return false end
 local limit=Items[id].stack
 for i=1,self.capacity do
  local s=self.slots[i]
  if s and s.id==id then
   local take=math.min(n,limit-s.n)
   s.n=s.n+take
   n=n-take
   if n==0 then return true end
  end
 end
 for i=1,self.capacity do
  if not self.slots[i] then
   local take=math.min(n,limit)
   self.slots[i]={id=id,n=take}
   n=n-take
   if n==0 then return true end
  end
 end
 return false
end

function I:remove(id,n)
 if not validAmount(n) or self:count(id)<n then return false end
 for i=self.capacity,1,-1 do
  local s=self.slots[i]
  if s and s.id==id then
   local take=math.min(n,s.n)
   s.n=s.n-take
   n=n-take
   if s.n==0 then self.slots[i]=nil end
   if n==0 then return true end
  end
 end
 return false
end

function I:useSlot(index)
 local s=self.slots[index]
 if not s then return false end
 s.n=s.n-1
 if s.n==0 then self.slots[index]=nil end
 return true
end

function I:clone()
 local copy=I.new(self.capacity)
 for i=1,self.capacity do
  local s=self.slots[i]
  if s then copy.slots[i]={id=s.id,n=s.n} end
 end
 return copy
end

function I:transferSlot(index,destination)
 local s=self.slots[index]
 if not s or destination==self then return false,"Espaco vazio ou invalido" end
 if not destination:add(s.id,s.n) then return false,"Destino sem espaco" end
 self.slots[index]=nil
 return true,"Transferido"
end

-- Craft on a copy so failure never consumes ingredients.
function I:craft(recipe)
 local copy=self:clone()
 for id,n in pairs(recipe.needs) do
  if not copy:remove(id,n) then return false,"Faltam materiais" end
 end
 if not copy:add(recipe.id,recipe.amount) then return false,"Mochila cheia" end
 self.slots=copy.slots
 return true,"Fabricado: "..Items[recipe.id].name
end

function I:used()
 local n=0
 for i=1,self.capacity do if self.slots[i] then n=n+1 end end
 return n
end

return I
