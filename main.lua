local Art=require("src.art")
local World=require("src.world")
local Player=require("src.player")
local Renderer=require("src.renderer")
local UI=require("src.ui")
local Items=require("data.items")
local BuildView=require("src.build_view")
local Definitions=require("data.buildings")
local Combat=require("src.combat")
local world,player,mode
local zoom=1
local message,timer="",0
local choices={"floor","wall","door","chest","bench","demolish"}
local function notify(msg)
 if msg then message,timer=msg,2.5 end
end
local function restart()
 world=World.new()
 player=Player.new()
 zoom=1
 UI.close()
 mode=nil
 message,timer="",0
end
function love.load()
 love.graphics.setBackgroundColor(.12,.16,.11)
 Renderer.init()
 restart()
end
local function cursor(x,y)
 mode.x,mode.y=BuildView.cursor(player,zoom,x,y)
end
function love.update(dt)
 local step=math.min(dt,.05)
 player:update(step,world,UI.open)
 Combat.update(world,player,step)
 timer=math.max(0,timer-dt)
 if not player.survival:alive() then UI.close(); mode=nil end
 if mode then cursor(love.mouse.getPosition()) end
end
function love.draw()
 Renderer.draw(world,player,zoom,mode)
 local o=world:nearest(player.x,player.y)
 local structure=world.buildings:nearest(player.x,player.y)
 local prompt=o and ("E: coletar "..Items[o.kind].name) or "WASD: mover | B: construir"
 if structure then prompt=prompt.." | F: "..Definitions[structure.kind].name end
 if Combat.nearestLoot(world,player) then prompt=prompt.." | G: saque" end
 local threat=Combat.nearestThreat(world,player)
 if threat then prompt=prompt.." | Espaco: atacar" end
 if mode then
  if mode.kind=="demolish" then prompt="Desmontar estrutura | metade dos materiais (arredondado para baixo)"
  else local _,reason=world.buildings:canPlace(mode.kind,mode.x,mode.y,mode.rotation,player,world); prompt=reason end
 end
 if timer>0 then prompt=message end
 UI.draw(player,world,prompt)
 if mode then BuildView.hud(mode,player) end
end
function love.keypressed(key)
 if key=="escape" then
  if UI.open then UI.close() elseif mode then mode=nil else love.event.quit() end
  return
 end
 if not player.survival:alive() then if key=="r" then restart() end; return end
 if key=="i" or key=="tab" then
  mode=nil
  if UI.open then UI.close() else UI.show() end
 elseif key=="b" then
  UI.close()
  if mode then mode=nil else mode={kind="floor",rotation=0}; cursor(love.mouse.getPosition()) end
 elseif mode then
  local n=tonumber(key)
  if n and choices[n] then mode.kind=choices[n]
  elseif key=="r" then mode.rotation=1-mode.rotation end
 elseif not UI.open then
  if key=="space" then local _,msg=Combat.attack(world,player); notify(msg)
  elseif key=="g" then local loot=Combat.nearestLoot(world,player); if loot then UI.show(loot) else notify("Nenhum saque proximo") end
  elseif key=="e" then notify(player:collect(world))
  elseif key=="f" then
   local o=world.buildings:nearest(player.x,player.y)
   if not o then notify("Nenhuma estrutura proxima")
   elseif o.kind=="door" then local _,msg=world.buildings:toggleDoor(o,player,world.enemies); notify(msg)
   elseif o.kind=="chest" then UI.show(o)
   elseif o.kind=="bench" then UI.show(nil,"bench") end
  end
 end
end
function love.mousepressed(x,y,button)
 if button~=1 or not player.survival:alive() then return end
 if UI.open then notify(UI.click(player,x,y))
 elseif mode then
  cursor(x,y)
  local _,msg
  if mode.kind=="demolish" then _,msg=world.buildings:demolish(mode.x,mode.y,mode.rotation,player)
  else _,msg=world.buildings:place(mode.kind,mode.x,mode.y,mode.rotation,player,world) end
  notify(msg)
 end
end
function love.filedropped(file)
 local _,msg=Art.import(file)
 notify(msg)
end
function love.wheelmoved(_,y)
 if not UI.open then zoom=math.max(.6,math.min(1.8,zoom+y*.1)); if mode then cursor(love.mouse.getPosition()) end end
end
