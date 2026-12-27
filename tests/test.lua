-- ./engine/luawork2d --check tests/test.lua
local lw = require("luawork2d")
local keys = {}
local originalDown = lw.down
lw.down = function(name) return keys[name] end
local function approx(a, b) assert(math.abs(a - b) < 0.00001) end

local player = lw.sprite("cat", 200, 200, 36)
local star = lw.sprite("star", 261, 200, 25)
assert(lw.touching(player, star))
star.x = 262
assert(not lw.touching(player, star))
assert(not lw.move(player, 100, 1))

keys.d = true
lw.move(player, 100, 0.5)
approx(player.x, 250)
approx(player.y, 200)
keys.up = true
lw.move(player, 100, 1)
approx((player.x - 250)^2 + (player.y - 200)^2, 10000)
assert(player.y < 200)
keys = { a = true, left = true, up = true }
lw.move(player, 1000, 1)
approx(player.x, player.width / 2)
approx(player.y, player.height / 2)
local ball = { x = 120, y = 80, radius = 15 }
keys = { right = true, down = true }
lw.move(ball, 2000, 1)
approx(ball.x, lw.width - 15)
approx(ball.y, lw.height - 15)
keys = { a = true, right = true }
assert(not lw.move(player, 40, 0.5))
lw.down = originalDown

-- Play a full round through the real collision and rendering code.
local original, objects = lw.sprite, {}
lw.sprite = function(name, ...)
    objects[name] = original(name, ...)
    return objects[name]
end
dofile("main.lua")
lw.sprite = original
local won = false
local showText = lw.text
lw.text = function(value, ...)
    if value == "You caught every star!" then won = true end
    showText(value, ...)
end
for n = 1, 5 do
    objects.cat.x, objects.cat.y = objects.star.x, objects.star.y
    update(1/60)
    draw()
    assert(won == (n == 5))
    assert(not lw.touching(objects.cat, objects.star))
end
local restarted = false
lw.pressed = function(name) return name == "r" end
lw.restart = function() restarted = true end
update(1/60)
assert(restarted)
print("Movement, bounds, collisions, win state and restart passed.")
