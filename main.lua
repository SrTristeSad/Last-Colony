local World=require("src.world")
local Player=require("src.player")
local Renderer=require("src.renderer")
local world,player
local zoom=1
local message,timer="",0
function love.load()
 love.graphics.setBackgroundColor(.09,.12,.10)
 world=World.new()
 player=Player.new()
end
function love.update(dt)
 player:update(math.min(dt,.05),world)
 timer=math.max(0,timer-dt)
end
function love.draw()
 Renderer.draw(world,player,zoom)
 local g=love.graphics
 local w,h=g.getDimensions()
 g.setColor(.06,.08,.07,.9) g.rectangle("fill",16,16,300,88,8)
 g.setColor(1,1,1)
 g.print("LAST COLONY | Prototype",28,26)
 g.print("Madeira: "..(player.inventory.items.wood or 0).."   Pedra: "..(player.inventory.items.stone or 0),28,49)
 g.print("Mochila: "..player.inventory:count().."/"..player.inventory.capacity,28,72)
 local prompt=world:nearest(player.x,player.y) and "E: coletar" or "WASD / setas: mover"
 if timer>0 then prompt=message end
 g.setColor(.06,.08,.07,.9) g.rectangle("fill",16,h-54,w-32,38,8)
 g.setColor(1,1,1) g.printf(prompt,24,h-43,w-48,"center")
end
function love.keypressed(key)
 if key=="escape" then love.event.quit()
 elseif key=="e" then message=player:collect(world); timer=2 end
end
function love.wheelmoved(_,y)
 zoom=math.max(.6,math.min(1.8,zoom+y*.1))
end
