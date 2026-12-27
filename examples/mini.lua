-- Change the color, radius, or speed and press ⌘S to try it.
local lw = require("luawork2d")
local ball = { x = 480, y = 270, radius = 32 }

function update(dt)
    lw.move(ball, 250, dt)
end

function draw()
    lw.background("#1b1b42")
    lw.circle(ball.x, ball.y, ball.radius, "#61f7cc")
    lw.text("Move the ball with WASD or the arrow keys.", 480, 36, 22, "#ffffff", "center")
end
