local World=require("src.world")
local Player=require("src.player")
local Renderer=require("src.renderer")
local UI=require("src.ui")
local Items=require("data.items")
local world,player
local zoom=1
local message,timer="",0
local function notify(msg)
 if msg then message,timer=msg,2.5 end
end
local function restart()
 world=World.new()
 player=Player.new()
 zoom=1
 UI.open=false
 message,timer="",0
end
function love.load()
 love.graphics.setBackgroundColor(.09,.12,.10)
 restart()
end
function love.update(dt)
 player:update(math.min(dt,.05),world,UI.open)
 timer=math.max(0,timer-dt)
end
function love.draw()
 Renderer.draw(world,player,zoom)
 local o=world:nearest(player.x,player.y)
 local prompt=o and ("E: coletar "..Items[o.kind].name) or "WASD / setas: mover"
 if timer>0 then prompt=message end
 UI.draw(player,world,prompt)
end
function love.keypressed(key)
 if key=="escape" then
  if UI.open then UI.open=false else love.event.quit() end
 elseif key=="r" and not player.survival:alive() then restart()
 elseif (key=="i" or key=="tab") and player.survival:alive() then UI.open=not UI.open
 elseif key=="e" and not UI.open then notify(player:collect(world)) end
end
function love.mousepressed(x,y,button)
 if button==1 then notify(UI.click(player,x,y)) end
end
function love.wheelmoved(_,y)
 if not UI.open then zoom=math.max(.6,math.min(1.8,zoom+y*.1)) end
end
