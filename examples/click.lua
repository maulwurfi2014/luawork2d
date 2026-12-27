local lw = require("luawork2d")
local goal = { x = 480, y = 270, radius = 36 }
local hits = 0

function update(dt)
    local x, y = lw.mouse()
    local mouse = { x = x, y = y, radius = 0 }
    if lw.pressed("mouse1") and lw.touching(mouse, goal) then
        lw.sparks(x, y, "#69ffdc")
        hits = hits + 1
        goal.x = math.random(60, 900)
        goal.y = math.random(110, 475)
    end
end

function draw()
    lw.background("#111935")
    lw.text("Click the target!", 30, 18, 30)
    lw.text("Hits  " .. hits, 925, 22, 24, "#69ffdc", "right")
    lw.line(30, 70, 930, 70, "#424e72", 2)
    lw.circle(goal.x, goal.y, goal.radius, "#69ffdc")
    lw.circle(goal.x, goal.y, 24, "#182347")
    lw.circle(goal.x, goal.y, 13, "#69ffdc")
end
