# Copilot instructions (Love2D / Lua)

## Project goal

The goal of this project is to create a 3D game using Love2D with efficient collision detection, physics, and rendering systems, while maintaining modular and reusable code for various game entities and mechanics.

## Project structure

The project is organized into several directories, each containing Lua modules that handle specific aspects of the game, such as entities, physics, rendering, and user interface. The `src/` directory contains the core game modules, while the `objects/` subdirectories contain data-table definitions for various game elements.

Central part of the project is the `g3d` library, which contains the main game logic and modules that are loaded by `main.lua`. This includes the core 3D math utilities, collision detection functions, and rendering helpers essential for the game's 3D environment. The `g3d` library is designed to be highly efficient, minimizing memory allocations and leveraging low-level vector operations to ensure smooth performance in a real-time 3D game context.

### `src/` module reference
Each file is a self-contained module loaded by the file-priority system in `main.lua`.

| File | Responsibility |
|------|---------------|
| `Animation.lua` | Sprite-sheet animations mapped to g3d quad models (one model per frame) |
| `Bars.lua` | Metal bar obstacles with two-sided rendering and world collision |
| `Canvas.lua` | Utility helpers for creating canvases and reading/writing pixel data |
| `Collision.lua` | Ray-casting helpers against world geometry and entity lists |
| `CollisionBox.lua` | Axis-aligned bounding boxes for physics and hit detection |
| `Controller.lua` | Keyboard/mouse input abstraction for player and menu control |
| `Corpse.lua` | Static enemy corpse sprites with squash-and-stretch spawn animation |
| `Door.lua` | Sliding doors with key-lock support and exit-door variant |
| `Enemy.lua` | Base class for all enemies: AI states, hit reactions, death effects |
| `Entity.lua` | Base class for all world objects; global entity list and parent hierarchy |
| `Explosion.lua` | Area-of-effect explosions: damage, particles, shockwave, camera shake |
| `Fan.lua` | Animated fan that populates the wind map in cardinal directions |
| `Flag.lua` | Boolean event flags for level-wide state (e.g. switches activated) |
| `Functions.lua` | Global math helpers, table utilities, and legacy audio utilities |
| `Game.lua` | Global game state manager (current screen, state transitions) |
| `Glass.lua` | Transparent glass pane obstacle with two-sided rendering |
| `Hud.lua` | Player HUD: crosshair, health/armor/ammo bars, key icons, boss health |
| `Interactable.lua` | Levers and end-switches that set flags or trigger level completion |
| `Juice.lua` | Camera juice effects: screen shake, tilt rotation, zoom scale |
| `Menu.lua` | Menu system: manages menus keyed by game state, updates and draws the active one |
| `MenuButton.lua` | 9-slice button widget with hover state and click callback |
| `MenuImage.lua` | Static image element for menus |
| `MenuRect.lua` | Solid-colour rectangle element for menus |
| `MenuSlider.lua` | Horizontal slider widget for numeric settings |
| `MenuText.lua` | Text label with drop shadow for menus |
| `MeshBuilder.lua` | Builds wall/floor/ceiling vertex arrays from texture-atlas UV coordinates |
| `Message.lua` | Timed on-screen text messages at the centre of the screen |
| `MusicPlayer.lua` | Background music controller: play, stop, switch songs, set volume |
| `Particle.lua` | Generic particle container for visual effects (fire, blood, hits) |
| `Pawn.lua` | Mobile character base with collision box and multi-step environment collision |
| `Persistence.lua` | Save/load player progress by serialising state to a Lua script file |
| `Pickup.lua` | Pickup items (weapons, health, keys) with proximity detection |
| `Player.lua` | Player character: movement, camera, firing, melee, weapon switching, damage |
| `Projectile.lua` | Moving projectiles with homing, collision, and on-hit explosion |
| `Prop.lua` | Decorative billboard sprites from the shared prop atlas |
| `ProximityMessage.lua` | One-shot trigger that shows a message when the player enters its radius |
| `PushWall.lua` | Secret push-walls that slide away when the player interacts with them |
| `Screen.lua` | Manages the off-screen render canvas for the 3-D scene |
| `ScreenShaders.lua` | Screen post-process shader setup (currently pass-through) |
| `SecretArea.lua` | Secret area triggers that track player proximity and update the secrets counter |
| `Sound.lua` | 3-D positional sound wrapper around Love2D audio sources |
| `Sprite.lua` | Billboard sprites that always face the camera, with hit-flash support |
| `Trail.lua` | Creates a chain of particles along a line segment (bullet trail) |
| `ViewModel.lua` | First-person weapon view model with sway, kick, charge, and bob animations |
| `Wind.lua` | Pixel-based wind map that pushes players and enemies |
| `World.lua` | Level loading, world mesh construction, occlusion lookup, texture management |
| `WorldSpawner.lua` | Maps pixel colours on level images to constructor calls for objects and enemies |

### `menu/` module reference
Each file is a self-contained module loaded by the file-priority system in `main.lua`.

| File | Responsibility |
|------|---------------|
| `menus/` | `menu` | `menu_<name>` | Menu elements, optional `updateMenu`/`initMenu` |
| `Menu.lua` | Menu system: manages menus keyed by game state, updates and draws the active one |
| `MenuButton.lua` | 9-slice button widget with hover state and click callback |
| `MenuImage.lua` | Static image element for menus |
| `MenuRect.lua` | Solid-colour rectangle element for menus |
| `MenuSlider.lua` | Horizontal slider widget for numeric settings |
| `MenuText.lua` | Text label with drop shadow for menus |

### `objects/` sub-directories
Each subdirectory contains data-table definitions loaded at startup.  The local variable names follow the directory convention:

| Directory | Local var | Export global | Description |
|-----------|-----------|---------------|-------------|
| `enemies/` | `enemy` | `enemy_<name>` | AI state, speed, health, `update(self)` |
| `particles/` | `particle` | `particle_<name>` | Visual effect; `init(self)` + `update(self)` |
| `pickups/` | `pickup` | `pickup_<name>` | Item data; `init(self)` + `pickup(self)` |
| `projectiles/` | `projectile` | `projectile_<name>` | Projectile stats; `init(self)` |
| `weapons/` | `weapon` | `weapon_<name>` | Weapon stats, model, crosshair (no functions) |

## Lua conventions used here
- `lg = love.graphics` alias used throughout
- `math.clamp` is added by `utils.lua`
- `print_log(msg)` for debug output (defined in `utils.lua`)

### Code style
- **No spaces** inside any bracket pair — applies to `()`, `{}`, and `[]`:
  - `func(a, b)` not `func( a, b )`
  - `{1, 2, 3}` not `{ 1, 2, 3 }`
  - `tbl[key]` not `tbl[ key ]`
- Multi-line table bodies and multi-line call argument lists are exempt (closing `}` / `)` on their own line is fine as-is)
- **2 blank lines** before every function block (before the `---` doc comment, or before `function` if there is none)
- **2 blank lines** before the final `return file` at the end of every module
- File header: single `--` comment on **line 1** describing the module's responsibility
- Function doc comment: `---` (LDoc) **single line** immediately above `function`, describing what the function does — no `@param`/`@return` tags needed

### g3d library (version 1.6.0, in `g3d/`)
- Entry point: `g3d = require "g3d"`
- `g3d.newModel(verts, texture, translation, rotation, scale)` — create a 3D model
- `model:draw([shader])` — draws model; sends `modelMatrix`, `viewMatrix`, `projectionMatrix`, `isCanvasEnabled`, `fillColor` uniforms
- `model.fillColor = {r, g, b, a}` — color overlay; `a=0` means normal rendering, `a>0` adds tint (used for hit flash, world tint, etc.)
- `g3d.camera` — singleton camera; call `camera.lookInDirection(x,y,z, dir, pitch)` or `camera.lookAt(...)` to move it
- `camera.updateViewMatrix()` / `camera.updateProjectionMatrix()` — resend matrices to default shader only; per-model matrices are sent in `model:draw()`
- `model:clone()`, `model:setTexture(tex)`, `model:compress()` available

### g3d compatibility notes
- Keep `g3d/` aligned with the legacy behavior expected by the project assets and runtime code.
- OBJ import must preserve the old coordinate convention: X/Y positions are negated and V coordinates are flipped to match the legacy loader output.
- The project relies on `fillColor` being present on every model and sent to the active shader before drawing.
- Transparent textures must be discarded in the pixel shader (`texcolor.a < 0.001`) to avoid invisible doors, bars, and walls.

### g3d shader (`g3d/g3d.vert`)
- Split into `#ifdef VERTEX` / `#ifdef PIXEL` blocks (both in one file)
- Vertex varyings exported: `worldPosition`, `viewPosition`, `screenPosition`, `vertexNormal`, `vertexColor`
- Pixel shader discards `texcolor.a < 0.001` and applies `fillColor` overlay
- `extern vec4 fillColor` — use `shader:hasUniform("fillColor")` before sending in custom shaders
- `uniform bool isCanvasEnabled` — flips Y when rendering to a canvas

### Love2D GLSL conventions
- Use `Texel(image, uv)` to sample textures (not `texture2D`)
- Uniforms declared with `extern`, not `uniform`
- No `#version` or `#pragma language` needed for constant-bound loops (GLSL 1.20 compat)
- Canvas can be passed as `Image` uniform via `shader:send("name", canvas)`

## Canvas post-process pipeline
The Begotten effect is applied as a **full-screen post-process** each frame:
1. `lg.setCanvas(begotten_canvas)` — render scene into a canvas
2. `CameraMgr.attach()` … `CameraMgr.detach()` — draw world content
3. `lg.setCanvas()` — restore default render target
4. Set shader uniforms (`time`, `resolution`, `prevFrame`) and draw the canvas to screen
5. Copy raw canvas → `prev_canvas` for next-frame temporal ghosting

New scenes should always be rendered between `CameraMgr.attach()` and `CameraMgr.detach()`
inside the `lg.setCanvas(begotten_canvas)` block.

## Begotten shader (`assets/shaders/begotten.glsl`)
Love2D GLSL fragment shader. Entry: `vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screen_coords)`.

### Uniforms
| name         | type    | description                                    |
|--------------|---------|------------------------------------------------|
| `time`       | float   | `love.timer.getTime()` — drives all animation  |
| `resolution` | vec2    | window pixel size for texel calculations       |
| `prevFrame`  | Image   | previous raw canvas for temporal ghosting      |

## Love2D version
11.5 on Windows 10 x64. Shader language: GLSL 1.20 compatible (Love2D default).

## Lua validation & running the game

### Check Lua syntax (luac)
```powershell
D:\gamedev\Love2D\Lua5.1\luac.exe -p path\to\file.lua
```
Returns exit code 0 on success, non-zero on syntax error.

### Run the game (Love2D)
```powershell
D:\gamedev\Love2D\love-11.5-win64\love.exe .
```

### Quick syntax check for all Lua files
```powershell
Get-ChildItem -Recurse -Filter *.lua | ForEach-Object { D:\gamedev\Love2D\Lua5.1\luac.exe -p $_.FullName }
```
