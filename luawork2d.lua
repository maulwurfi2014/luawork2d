-- luawork2d · Lua game framework
local lw = assert(_runtime, "Start with F5 in VS Code or run ./engine/luawork2d from the project folder.")
local image, size = lw.image, lw.imageSize

local function path(name)
    if name:find("%.") or name:find("/") then return name end
    return "assets/" .. name .. ".png"
end

-- Sprites and images use their center as the origin.
function lw.image(name, x, y, width, height, angle, opacity)
    image(path(name), x, y, width, height, angle, opacity)
end

function lw.imageSize(name)
    return size(path(name))
end

function lw.sprite(name, x, y, radius)
    local w, h = lw.imageSize(name)
    return {
        image = name, x = x, y = y, width = w, height = h,
        radius = radius or math.min(w, h) / 2, angle = 0, opacity = 1
    }
end

function lw.draw(object)
    lw.image(object.image, object.x, object.y, object.width,
        object.height, object.angle, object.opacity)
end

function lw.background(color)
    lw.rect(0, 0, lw.width, lw.height, color)
end

-- Any Lua table with x, y and radius works here.
function lw.touching(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return dx * dx + dy * dy <= (a.radius + b.radius) ^ 2
end

local function axis(arrow, letter)
    if lw.down(arrow) or lw.down(letter) then return 1 end
    return 0
end

-- Speed is in pixels per second. Normalize diagonal movement.
function lw.move(object, speed, dt)
    local dx = axis("right", "d") - axis("left", "a")
    local dy = axis("down", "s") - axis("up", "w")
    local step = speed * dt / math.max(1, math.sqrt(dx * dx + dy * dy))
    local bx = math.min(lw.width / 2, (object.width or 2 * object.radius) / 2)
    local by = math.min(lw.height / 2, (object.height or 2 * object.radius) / 2)
    object.x = math.max(bx, math.min(lw.width - bx, object.x + dx * step))
    object.y = math.max(by, math.min(lw.height - by, object.y + dy * step))
    return dx ~= 0 or dy ~= 0
end

local particles = {}
function lw.sparks(x, y, color)
    for i = 1, 18 do
        local angle = i * math.pi / 9
        local v = math.random(65, 230)
        particles[#particles + 1] = {
            x = x, y = y, vx = v * math.cos(angle), vy = v * math.sin(angle),
            life = math.random(30, 60) / 100, color = color or (i % 2 == 0 and "#fffccc" or "#ffbf44")
        }
    end
end

-- The runtime calls this after draw().
function _effects(dt)
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(particles, i)
        else
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.vy = p.vy + 230 * dt
            local s = math.ceil(10 * p.life)
            lw.rect(math.floor(p.x), math.floor(p.y), s, s, p.color)
        end
    end
end

return lw
