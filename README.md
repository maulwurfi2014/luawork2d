# luawork2d

Build a 2D game in [main.lua](main.lua) and press **F5** to play. Save your changes to restart the game. The engine includes Lua 5.5.1, keyboard and mouse controls, sprites, collision checks, particles, and the Star Catcher starter game.

## Install on macOS

You need macOS 12 or later on Apple silicon or Intel, Apple Command Line Tools (including Git), and [VS Code](https://code.visualstudio.com/). Lua is built in. There are no Lua packages or editor extensions to install.

If needed, run `xcode-select --install` first. The installer builds the runtime locally from the included source.

Run this command in Terminal to download the engine and create a game in `~/MyGame`.

```bash
git clone --depth 1 https://github.com/maulwurfi2014/luawork2d.git && bash luawork2d/install.sh "$HOME/MyGame"
```

Already have the repository? Run `bash install.sh "$HOME/MyGame"` from its root. Choose a new folder name if you already have a project there. The installer copies the template, leaves out Git history, and checks the first frame. After a successful check, the installer deletes its own install.sh from the downloaded folder. It leaves no installer in the game folder. In a Git clone, restore it with `git restore install.sh` to install another copy.

## Play your first game

1. Open the **MyGame folder** in VS Code. Review the files before trusting the folder if VS Code asks.
2. Open `main.lua` and press **F5** or **Fn + F5**. You can also use **Cmd + Shift + B**.
3. Move with **WASD** or the **arrow keys** to catch five stars. Press **R** to restart or **Esc** to quit.
4. Change `local speed = 280` to `local speed = 420`. Save with **Cmd + S** to try the faster spaceship.

If a Lua error appears in the game window, fix the line shown and save again. F5 launches the game through VS Code's built-in terminal. It does not provide Lua breakpoints.

## Write your own game

Replace the contents of `main.lua` with this example. You can also type `lwgame` in a Lua file and select the VS Code snippet.

```lua
local lw = require("luawork2d")
local cat = lw.sprite("cat", 480, 270)

function update(dt)
    lw.move(cat, 250, dt)
end

function draw()
    lw.background("#1b1b42")
    lw.draw(cat)
end
```

The engine calls `update(dt)` to advance your game, then `draw()` to paint the frame. The value `dt` is the elapsed time in seconds since the last frame. Keep state such as the cat's position outside these functions so it survives between frames.

To use your own art, save a PNG as `assets/robot.png` and change `"cat"` to `"robot"`. You can also pass a relative file path. A sprite has `x`, `y`, `image`, `width`, `height`, `radius`, `angle` in degrees, and `opacity` from 0 to 1. Set the collision radius separately when resizing a sprite.

The snippets `lwsprite`, `lwkey`, and `lwhit` insert a sprite, a key press check, or a collision check.

## Set the window size

Put these lines at the top of main.lua, before creating sprites.

```lua
local lw = require("luawork2d")
lw.width = 800
lw.height = 600
```

Save to resize. Both dimensions accept whole numbers from 64 to 4096. The default is 960 × 540. The spelling `lw.witdh` also works. Larger windows scale to fit your screen. Mouse coordinates and movement bounds follow the canvas. You can also change the dimensions in update. Use `lw.width / 2` and `lw.height / 2` to center a sprite. Existing fixed coordinates stay unchanged.

## Lua commands

The default canvas is 960 × 540. The top left corner is `(0, 0)`. X increases to the right and Y increases downward. Use hex colors such as `"#54deff"` or add an alpha channel with `"#54deff80"`.

| Example | What it does |
| --- | --- |
| `lw.width`, `lw.height` | Read or set the window and canvas size. |
| `lw.sprite("cat", 100, 200, 36)` | Create a sprite at its center with an optional collision radius. |
| `lw.draw(cat)` | Draw the current sprite. |
| `lw.move(cat, 250, dt)` | Move at 250 pixels per second and stay on screen. |
| `lw.touching(cat, star)` | Test whether two collision circles touch. |
| `lw.down("a")` | Check whether A is held. |
| `lw.pressed("space")` | React once per press. |
| `local x, y = lw.mouse()` | Get the mouse position. Buttons use `"mouse1"` and `"mouse2"`. |
| `lw.background("#191932")` | Fill the canvas. |
| `lw.image("sky", 480, 270)` | Draw a centered image. Optional arguments are width, height, angle, and opacity. |
| `lw.imageSize("cat")` | Return image width and height. |
| `lw.circle(200, 150, 32, "#53ffc0")` | Draw a filled circle with radius 32. |
| `lw.rect(10, 10, 90, 50, "#ffffff", 8)` | Draw a rectangle from its top left corner with optional corner rounding. |
| `lw.line(10, 30, 80, 90, "#ffffff", 3)` | Draw a line between two points with a width of 3 pixels. |
| `lw.text("Hello", 480, 20, 24, "#ffffff", "center")` | Draw text aligned left, center, or right. |
| `lw.sparks(300, 240)` | Trigger a burst of particles. |
| `lw.time()` | Return seconds since the game started. |
| `lw.restart()` | Load a fresh game on the next frame. |

## Development

[luawork2d.lua](luawork2d.lua) contains the Lua helpers. [engine/mac.m](engine/mac.m) handles the window, rendering, input, and runtime. [main.lua](main.lua) draws the scenery for Star Catcher.

- Run `./engine/luawork2d --check main.lua /tmp/game.png` to render the first frame without opening a window.
- Run `bash engine/build.sh` to rebuild the native executable from the bundled source. If macOS cannot verify a downloaded executable, run this command from your existing project folder before pressing F5. It preserves your Lua files and assets. Leave Gatekeeper enabled.

Only run Lua projects you trust. Games run with your normal user permissions. The bundled [Lua 5.5.1 source](https://www.lua.org/ftp/) is distributed under [Lua's MIT license](engine/LUA-LICENSE.txt).

## Interact with a sprite

Replace the contents of main.lua with this example. Fly to the star and press Space while touching it. Holding Space adds just one point. Move away and press Space again to see how the collision check works.

```lua
local lw = require("luawork2d")
local cat = lw.sprite("cat", 200, 270, 36)
local star = lw.sprite("star", 650, 270, 25)
local points = 0

function update(dt)
    lw.move(cat, 280, dt)
    if lw.touching(cat, star) and lw.pressed("space") then
        points = points + 1
        lw.sparks(star.x, star.y)
    end
end

function draw()
    lw.background("#191932")
    lw.draw(cat)
    lw.draw(star)
    lw.text("Points  " .. points, 24, 20)
end
```

Both objects need x, y, and radius. Touching includes the instant the circles meet. Use lw.down("space") for continuous input. Pressing Space before reaching the star and holding it will not trigger this example.

## More helpers

| Call | Result |
| --- | --- |
| `lw.distance(a, b)` | Distance between centers in pixels. |
| `lw.moveTo(cat, star, 100, dt)` | Move toward the star without overshooting. Returns true on arrival. |
| `lw.clicked(cat)` | Click inside the collision circle. Pass "mouse2" as a second argument for right click. |
| `lw.clamp(health, 0, 100)` | Keep a number within limits. |
| `lw.lerp(10, 20, 0.5)` | Interpolate between two numbers. This returns 15. |
| `local ready = lw.timer(2)` | Create once outside update. Call `ready()` in update. It returns true once after two seconds. |

## Edit text files

Use relative paths such as `notes.txt`. Files live in your game folder. Create any subfolders first. These functions work with UTF-8 text. File operations return `nil` and an error message on failure. Invalid arguments raise a Lua error.

| Call | Result |
| --- | --- |
| `lw.readFile("notes.txt")` | Read the entire file as a string. |
| `lw.writeFile("notes.txt", "Hello")` | Create the file or replace its entire contents. |
| `lw.appendFile("notes.txt", " world")` | Add text at the end, creating the file if needed. |
| `lw.replaceText("notes.txt", "Hello", "Hi")` | Replace all literal matches and return the number of replacements. |

Use `lw.pressed` to save once per key press. This example adds a line each time you press Space and displays the saved text after a restart.

```lua
local lw = require("luawork2d")
local notes = lw.readFile("notes.txt") or ""

function update(dt)
    if lw.pressed("space") then
        local ok, err = lw.appendFile("notes.txt", "Hello!\n")
        if ok then notes = assert(lw.readFile("notes.txt")) else print(err) end
    end
end

function draw()
    lw.background("#191932")
    lw.text(notes, 20, 20, 22)
end
```
