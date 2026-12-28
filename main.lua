-- Star Catcher · Press F5 to play. Save to restart.
local lw = require("luawork2d")
local scene = {}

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

-- Star Catcher artwork and interface
local function twinkle(x, y, r, color)
    x, y = math.floor(x), math.floor(y)
    lw.rect(x-1, y-r, 2, 2*r, color)
    lw.rect(x-r, y-1, 2*r, 2, color)
    lw.rect(x-2, y-2, 4, 4, color)
end

function scene.sky(score)
    lw.image("sky", 480, 270)
    local t = lw.time()
    for i = 1, 22 do
        local r = math.floor(3 * math.sin(t * 2 + i * 0.9) + 2)
        if r > 1 then
            twinkle((i * 197) % 950, (i * 89) % 420, r, "#d5d9ffa0")
        end
    end
    if score == 0 then
        lw.image("title", 480, 105)
        twinkle(244, 98, 9, "#ffe587")
        twinkle(716, 98, 9, "#ffe587")
    end
end

function scene.glow(star)
    local t = lw.time()
    for i = 1, 12 do
        lw.circle(star.x, star.y, 26 + i*3, "#ffbd4106")
    end
    for i = 1, 5 do
        local a = i * 2 * math.pi / 5 + t * 0.65
        local r = math.floor(5 + math.cos(t*3 + i)*3)
        twinkle(star.x + 45*math.cos(a), star.y + 43*math.sin(a), r, "#fff29e")
    end
end

function scene.thruster(player)
    local t = lw.time()
    local x, y = math.floor(player.x), math.floor(player.y) + 42
    for i = 1, 3 do
        local phase = (t*2 + i*0.4) % 1
        local s = math.ceil(5 * (1 - phase))
        lw.rect(x + (i-2)*9, y + 22 + math.floor(phase*24), s, s, "#9cfff3bc")
    end
    lw.rect(x-12, y-4, 24, 14, "#25aadb")
    lw.rect(x-9, y+10, 18, 5, "#238ade")
    lw.rect(x-6, y+15, 12, 4 + math.floor(3*math.sin(t*20)), "#61e8ff")
    lw.rect(x-9, y-2, 18, 8, "#7afcff")
    lw.rect(x-5, y+3, 10, 8, "#f7ffff")
end

function scene.hud(score, goal)
    lw.rect(22, 20, 118, 48, "#130f33c0", 14)
    lw.image("star", 50, 44, 32, 30)
    lw.text(score .. " / " .. goal, 77, 29, 22)
    if score >= goal then
        lw.rect(0, 0, 960, 540, "#100d29a6")
        lw.image("star", 480, 187)
        lw.text("You caught every star!", 480, 237, 36, "#fff3ac", "center")
        lw.text("Press R to play again", 480, 301, 21, "#ffffff", "center")
    elseif score == 0 then
        lw.rect(300, 458, 360, 46, "#140f34da", 13)
        lw.text("WASD", 322, 469, 17, "#90fff1")
        lw.text("or arrow keys", 386, 469, 17)
        lw.line(518, 471, 518, 491, "#8473ab", 2)
        lw.text("R", 540, 469, 17, "#90fff1")
        lw.text("Restart", 565, 469, 17)
    end
end
