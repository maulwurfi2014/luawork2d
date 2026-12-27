# luawork2d

Build a 2D game in [main.lua](main.lua) and press **F5** to play. Save your changes to restart the game. The engine includes Lua 5.5.1, keyboard and mouse controls, sprites, collision checks, particles, and three playable examples.

![Star Catcher, a pixel-art game about a cat collecting stars in a flying saucer](docs/star-catcher.png)

## Install on macOS

You need macOS 12 or later on Apple silicon or Intel, Git, and [VS Code](https://code.visualstudio.com/). Lua is built in. There are no Lua packages or editor extensions to install.

Run this command in Terminal to download the engine and create a game in `~/MyGame`.

```bash
git clone --depth 1 https://github.com/maulwurfi2014/luawork2d.git && bash luawork2d/install.sh "$HOME/MyGame"
```

Already have the repository? Run `bash install.sh "$HOME/MyGame"` from its root. Choose a new folder name if you already have a project there. The installer copies the template, leaves out Git history, and checks the first frame. It makes no system-wide changes.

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

## Examples

Choose an example in **Run and Debug** or use one of these commands from the game folder.

| Game | Terminal command | Learn |
| --- | --- | --- |
| [Star Catcher](main.lua) | `./engine/luawork2d` | Sprites, scoring, and collisions |
| [Moving ball](examples/mini.lua) | `./engine/luawork2d examples/mini.lua` | Keyboard input and drawing |
| [Click targets](examples/click.lua) | `./engine/luawork2d examples/click.lua` | Mouse input and particles |

The snippets `lwsprite`, `lwkey`, and `lwhit` insert a sprite, a key press check, or a collision check.

## Lua commands

The canvas is 960 × 540. The top left corner is `(0, 0)`. X increases to the right and Y increases downward. Use hex colors such as `"#54deff"` or add an alpha channel with `"#54deff80"`.

| Example | What it does |
| --- | --- |
| `lw.width`, `lw.height` | Read the logical canvas size. |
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

[luawork2d.lua](luawork2d.lua) contains the Lua helpers. [engine/mac.m](engine/mac.m) handles the window, rendering, input, and runtime. [examples/space.lua](examples/space.lua) draws the scenery for Star Catcher.

- Run `bash tests/check.sh` to test the three games, movement, collisions, the win condition, installation, and error reporting.
- Run `./engine/luawork2d --check main.lua /tmp/game.png` to render the first frame without opening a window.
- Run `bash engine/build.sh` to rebuild the native executable from the bundled source. This optional step requires Apple's Command Line Tools.

Only run Lua projects you trust. Games run with your normal user permissions. The bundled [Lua 5.5.1 source](https://www.lua.org/ftp/) is distributed under [Lua's MIT license](engine/LUA-LICENSE.txt).
