-- Star Catcher · Press F5 to play. Save to restart.
local lw = require("luawork2d")
local scene = require("examples.space")

local cat = lw.sprite("cat", 285, 280, 36)
local star = lw.sprite("star", 650, 280, 25)
local speed = 280
local goal = 5
local score = 0

function update(dt)
    if lw.pressed("r") then lw.restart() end
    if score >= goal then return end

    lw.move(cat, speed, dt)
    if lw.touching(cat, star) then
        score = score + 1
        lw.sparks(star.x, star.y)
        -- Keep the next star out of reach until the player moves.
        repeat
            star.x = math.random(60, 900)
            star.y = math.random(100, 440)
        until (star.x - cat.x)^2 + (star.y - cat.y)^2 > 180^2
    end
end

function draw()
    scene.sky(score)
    if score < goal then
        scene.glow(star)
        lw.draw(star)
    end
    scene.thruster(cat)
    lw.draw(cat)
    scene.hud(score, goal)
end
