-- Local Wild Camp pack adapter. No third-party PNGs are in Git.
local A={images={},ready=false,mounted=nil,serial=0}
local g=love.graphics
local fs=love.filesystem
local aliases={
 grass={"grass"}, dirt={"dirt"}, waterTile={"water","shallow_water","water_shallow"},
 tree={"tree_full","tree"}, pine={"pine_full","pine"}, chopped={"tree_chopped"}, stump={"tree_stump"},
 rock={"boulder_whole","boulder_full","boulder_intact","boulder"}, cracked={"boulder_cracked"}, rubble={"boulder_rubble"},
 berries={"berry_bush_full","berry_full","bush_full","berry_bush"}, picked={"berry_bush_empty","berry_bush_picked","berry_empty"},
 fern={"fern"}, grassTuft={"grass_tuft"}, pebbles={"pebbles"}, leaves={"fallen_leaves"}, shrub={"shrub"},
 wallX={"wall_x"}, wallY={"wall_y"}, gate={"gate_x"}, bench={"workbench"}, chest={"chest"}
}
local icons={wood={"wood"},stone={"stone"},berry={"berries","berry"},water={"water_flask","water"},axe={"stone_axe","axe"},pickaxe={"stone_pickaxe","pickaxe"},spear={"spear"},meat={"raw_meat","meat"},plank={"plank"},bandage={"bandage"},cloth={"cloth","fiber","plant_fiber"},hide={"hide","leather"}}
local function normalized(path)
 local s=path:match("([^/]+)%.png$") or ""
 return s:lower():gsub("^icon_",""):gsub("^sprite_",""):gsub("^tile_",""):gsub("@%d+$",""):gsub("_%d%d%d$",""):gsub("-","_")
end
local function walk(dir,out,depth)
 if depth>8 then return end
 for _,name in ipairs(fs.getDirectoryItems(dir)) do
  local path=dir.."/"..name
  local info=fs.getInfo(path)
  if info and info.type=="directory" then walk(path,out,depth+1)
  elseif info and name:lower():match("%.png$") and #out<4000 then out[#out+1]=path end
 end
end
local function choose(paths,names,category)
 local best,score
 for _,p in ipairs(paths) do
  local low=p:lower()
  if low:find("/"..category.."/",1,true) and not low:find("/2x2/",1,true) then
   for i,name in ipairs(names) do
    if normalized(low)==name then
     local rank=100-i*5+(low:find("@128",1,true) and 3 or 0)+(low:find("@256",1,true) and 2 or 0)
     if not score or rank>score then best,score=p,rank end
    end
   end
  end
 end
 return best
end
local function load(path)
 if not path then return nil end
 local ok,img=pcall(g.newImage,path)
 if not ok then return nil end
 img:setFilter("linear","linear")
 local scale=path:find("@256",1,true) and .25 or .5
 return {image=img,scale=scale,path=path}
end
function A.scan(root)
 local paths={}
 walk(root,paths,0)
 local images={}
 for id,names in pairs(aliases) do
  local category=(id=="grass" or id=="dirt" or id=="waterTile") and "tiles" or "sprites"
  images[id]=load(choose(paths,names,category))
 end
 for id,names in pairs(icons) do images["icon_"..id]=load(choose(paths,names,"icons")) end
 if not (images.grass and images.tree and images.rock) then return nil,"ZIP nao reconhecido: faltam terreno, arvore ou rocha" end
 local count=0
 for _ in pairs(images) do count=count+1 end
 return images,count
end
function A.init()
 if fs.getInfo("wildcamp.zip","file") and fs.mount("wildcamp.zip","wildcamp_local") then
  local images,count=A.scan("wildcamp_local")
  if images then A.images=images; A.ready=true; A.mounted="wildcamp.zip"; return count end
  fs.unmount("wildcamp.zip")
 end
 if fs.getInfo("assets/wildcamp","directory") then
  local images,count=A.scan("assets/wildcamp")
  if images then A.images=images; A.ready=true; return count end
 end
end
function A.import(file)
 if not file:getFilename():lower():match("%.zip$") then return false,"Arraste o WildCamp_FREE.zip" end
 local ok=file:open("r")
 if not ok then return false,"Nao foi possivel abrir ZIP" end
 if file:getSize()>100*1024*1024 then file:close(); return false,"ZIP muito grande" end
 local bytes=file:read()
 file:close()
 if not bytes then return false,"Falha ao ler ZIP" end
 A.serial=A.serial+1
 local root="wildcamp_import_"..A.serial
 local data=fs.newFileData(bytes,root..".zip")
 if not fs.mount(data,root) then return false,"ZIP invalido" end
 local images,count=A.scan(root)
 if not images then fs.unmount(data); return false,count end
 if A.mounted then fs.unmount(A.mounted) end
 A.images=images
 A.ready=true
 A.mounted=data
 local written=fs.write("wildcamp.zip",bytes)
 return true,"Arte HD: "..count.." sprites carregados"..(written and "" or " (somente nesta sessao)")
end
function A.draw(id,x,y,scale,flip)
 local s=A.images[id]
 if not s then return false end
 local img=s.image
 local k=scale or s.scale
 g.setColor(1,1,1)
 g.draw(img,x,y,0,flip and -k or k,k,img:getWidth()/2,img:getHeight())
 return true
end
function A.tile(id,x,y,w,h)
 local s=A.images[id]
 if not s then return false end
 local img=s.image
 g.setColor(1,1,1)
 g.draw(img,x-w/2,y,0,w/img:getWidth(),h/img:getHeight())
 return true
end
function A.icon(id,x,y,w,h)
 local s=A.images["icon_"..id]
 if not s then return false end
 local img=s.image
 local k=math.min(w/img:getWidth(),h/img:getHeight())
 g.setColor(1,1,1)
 g.draw(img,x+w/2,y+h/2,0,k,k,img:getWidth()/2,img:getHeight()/2)
 return true
end
return A
