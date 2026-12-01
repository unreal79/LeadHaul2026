# Copilot instructions (Love2D / Lua)

## Project goal

The goal of this project is to create a 3D shooter game using Love2D with efficient collision detection, physics, and rendering systems, while maintaining modular and reusable code for various game entities and mechanics.

The game aims to keep 60 frames per second for smooth gameplay even on low-end hardware (like integrated graphics or older GPUs) by optimizing rendering, physics, and collision detection.

### Some features

- **Lighting**: Dynamic point lights are managed by `Lighting.lua` and uploaded to all shared g3d shader variants.
- **SSAO**: Screen-space ambient occlusion adds contact shadows to the 3D scene. Several presets are available.
- **Normal mapping**: Surface normals add lighting detail to 3D models without increasing geometric complexity. Normal maps are created with additional script.
- **FXAA**: Fast approximate anti-aliasing smooths jagged edges in the rendered 3D scene.
- **Fog**: Depth-based fog fades distant geometry into the background.
- **Bloom**: Adds a soft glow around bright areas in the rendered 3D scene.
- **Flat shadows under enemies and pickups**: Lightweight ground shadows are rendered as flat geometry slightly above the ground to avoid z-fighting.
- **Save system**: Handles saving and loading game state, including player progress, entities, and global flags, using JSON files.
- **Load screen**: Displays a loading screen while the game loads assets.
- **Localization**: Displays in-game text in the player's selected language, with support for English and Russian translations.
- **Settings**: In-game settings menu for adjusting audio, graphics, and control preferences.

## Project structure

The project is organized into several directories, each containing Lua modules that handle specific aspects of the game, such as entities, physics, rendering, and user interface. The `src/` directory contains the core game modules, while the `objects/` subdirectories contain data-table definitions for various game elements.

Central part of the project is the `g3d` library, which contains the main game logic and modules that are loaded by `main.lua`. This includes the core 3D math utilities, collision detection functions, and rendering helpers essential for the game's 3D environment. The `g3d` library is designed to be highly efficient, minimizing memory allocations and leveraging low-level vector operations to ensure smooth performance in a real-time 3D game context.

### `src/` module reference

Each file is a self-contained module loaded by the file-priority system in `main.lua`.

| File | Responsibility |
| ------ | --------------- |
| `Animation.lua` | Sprite-sheet playback state with cached immutable g3d frame models and pooled particle playback instances |
| `Bars.lua` | Metal bar obstacles with two-sided rendering and world collision |
| `BulletHoleDecal.lua` | Batched wall/floor/ceiling bullet-hole decals and visual-activity notifications |
| `Canvas.lua` | Utility helpers for creating canvases and reading/writing pixel data |
| `Collision.lua` | Ray-casting helpers against world geometry and entity lists |
| `CollisionBox.lua` | AABBs with a spatial-hash broad phase, plus optional regular-polygon footprint resolved with SAT |
| `Controller.lua` | Keyboard/mouse input abstraction for player and menu control |
| `Corpse.lua` | Static enemy corpse sprites with squash-and-stretch spawn animation and visual-activity notifications |
| `Door.lua` | Sliding doors with key-lock support and exit-door variant |
| `Enemy.lua` | Base class for all enemies: AI states, visual-event investigation, hit reactions, death effects, crowd separation and doorway yielding |
| `Entity.lua` | Base class for all world objects; global entity list and parent hierarchy |
| `Explosion.lua` | Area-of-effect explosions: damage, particles, shockwave, camera shake |
| `Fan.lua` | Animated fan that populates the wind map in cardinal directions |
| `Flag.lua` | Boolean event flags for level-wide state (e.g. switches activated) |
| `Functions.lua` | Global math helpers, table utilities, and legacy audio utilities |
| `Game.lua` | Global game state manager (current screen, state transitions) |
| `Glass.lua` | Transparent glass pane obstacle with two-sided rendering |
| `Hud.lua` | Player HUD: crosshair, blood overlay starting below 60% health and remaining through death/game-over, health/armor/ammo bars, fixed weapon-inventory slots, armor-area key icons, boss health |
| `Input.lua` | Frame-buffered keyboard/mouse events and `PrintScreen` capture copied to the Windows clipboard through `set_clipboard_image()` |
| `Interactable.lua` | Levers and end-switches that set flags or trigger level completion |
| `Juice.lua` | Camera juice effects: screen shake, tilt rotation, zoom scale |
| `Lighting.lua` | Dynamic point light manager: frustum-filters light spheres and uploads the active light prefix to all g3d shader variants |
| `Localization.lua` | EN/RU player-facing translations and `get_localized()` formatting helper |
| `Menu.lua` | Menu system: manages menus keyed by game state, updates and draws the active one |
| `MenuButton.lua` | 9-slice button widget with hover state and click callback |
| `MenuImage.lua` | Static image element for menus |
| `MenuRect.lua` | Solid-colour rectangle element for menus |
| `MenuSlider.lua` | Horizontal slider widget for numeric settings |
| `MenuText.lua` | Text label with drop shadow for menus |
| `MeshBuilder.lua` | Builds wall/floor/ceiling UVs and axis-aligned vertex normals for the static world mesh |
| `Message.lua` | Timed on-screen text messages at the centre of the screen |
| `MusicPlayer.lua` | Background music controller: play, stop, switch songs, set volume |
| `Particle.lua` | Generic particle container with deferred reuse of particle-owned animation playback state |
| `Pawn.lua` | Mobile character base with collision box and multi-step environment collision |
| `Persistence.lua` | Full game-state save/load as versioned JSON, including player, level entities, globals, animations, and references |
| `Pickup.lua` | Pickup items (weapons, health, keys) with proximity detection |
| `Player.lua` | Player character: movement, camera, firing, melee, weapon switching, damage |
| `Projectile.lua` | Moving projectiles with homing, collision, and on-hit explosion |
| `Prop.lua` | Decorative billboard sprites from the shared prop atlas |
| `ProximityMessage.lua` | One-shot trigger that shows a message when the player enters its radius |
| `PushWall.lua` | Secret push-walls that slide away when the player interacts with them |
| `Screen.lua` | Manages the off-screen render canvas for the 3-D scene |
| `ScreenShaders.lua` | Screen post-process shader setup (currently pass-through) |
| `Settings.lua` | Independent JSON profile for fullscreen, V-sync, max FPS, master/music audio, sensitivity, field of view, language, visual toggles, and SSAO preset |
| `SecretArea.lua` | Secret area triggers that track player proximity and update the secrets counter |
| `Sound.lua` | 3-D positional sound wrapper around Love2D audio sources |
| `Sprite.lua` | Camera-facing billboards drawn in contiguous texture batches through the specialised g3d sprite shader, with frustum culling and per-vertex hit tint |
| `SSAO.lua` | Screen-space ambient occlusion: view-space depth prepass, hemisphere sampling, poisson denoise, temporal accumulation, artist controls |
| `Trail.lua` | Creates a chain of particles along a line segment (bullet trail) |
| `ViewModel.lua` | First-person weapon view model with sway, kick, charge, and bob animations; rendered after world bloom/SSAO and before FXAA |
| `Wind.lua` | Pixel-based wind map that pushes players and enemies |
| `FlatShadow.lua` | Frustum-filters and draws all ground shadows in one dynamic mesh with per-vertex opacity |
| `World.lua` | Level loading, static world mesh construction, atlas loading, and optional world-only normal mapping |
| `WorldSpawner.lua` | Maps pixel colours on level images to constructor calls for objects and enemies |

### Animation and particle resources

- `Animation` caches immutable frame `mesh`/`verts`/`texture` resources per source `Image`. Timers, loop flags, play time, and selected frame remain per animation instance.
- `Sprite` owns its transform model. `Sprite.applySpriteSheet` adopts shared frame geometry into that model; never mutate translation, scale, rotation, fill tint, or interpolation state on an `Animation.model` shared as a frame resource. `g3d model:cloneForTransform(...)` is the lightweight path for independent matrices backed by shared geometry.
- Particle-owned animation playback instances are pooled after the particle's update returns through `Particle.file:update`. Animations supplied externally, including Enemy gib animations, are never released to the particle pool.
- `Explosion` lazily caches its fire/smoke type table; it does not allocate that two-element table for every spawned particle.

### Collision broad phase

- `CollisionBox` maintains a 1-unit XZ spatial hash. `Pawn` and `Projectile` use `queryPotential()` to request nearby candidates, then keep the existing AABB/SAT narrow-phase checks unchanged.
- Moving boxes must use `CollisionBox:setPos` or `CollisionBox:move` so their occupied cells stay current. Direct `w`/`l` changes are resynchronised by `CollisionBox.update`.
- `queryPotential()` returns a shared scratch list in original `CollisionBox.list` order. Pawn requeries after a successful separation so chained overlaps preserve the old full-list collision order.
- Replacing `CollisionBox.list` during save/load is detected lazily on the next query and rebuilds the spatial hash.

### `menu/` module reference

Each file is a self-contained module loaded by the file-priority system in `main.lua`.

| File | Responsibility |
| ------ | --------------- |
| `Menu.lua` | Menu system: manages menus keyed by game state, updates and draws the active one |
| `MenuButton.lua` | 9-slice button widget with hover state and click callback |
| `MenuImage.lua` | Static image element for menus |
| `MenuRect.lua` | Solid-colour rectangle element for menus |
| `MenuSlider.lua` | Horizontal slider widget for numeric settings |
| `MenuText.lua` | Text label with drop shadow for menus |
| `menus/EndMenu.lua` | End-of-level menu with completion stats |
| `menus/GameoverMenu.lua` | Game over menu with retry and exit options |
| `menus/LevelSelectMenu.lua` | Level selection menu with available levels and navigation |
| `menus/MainMenu.lua` | Main menu with start, settings, and exit options |
| `menus/PauseMenu.lua` | Pause menu with resume, restart, and exit options |
| `menus/SettingsMenu.lua` | Two-column settings screen with audio/input controls and rendering/SSAO controls |

### `objects/` sub-directories

Each subdirectory contains data-table definitions loaded at startup.  The local variable names follow the directory convention:

| Directory | Local var | Export global | Description |
| ----------- | ----------- | --------------- | ------------- |
| `enemies/` | `enemy` | `enemy_<name>` | AI state, speed, health, `update(self)` |
| `particles/` | `particle` | `particle_<name>` | Visual effect; `init(self)` + `update(self)` |
| `pickups/` | `pickup` | `pickup_<name>` | Item data; `init(self)` + `pickup(self)` |
| `projectiles/` | `projectile` | `projectile_<name>` | Projectile stats; `init(self)` |
| `weapons/` | `weapon` | `weapon_<name>` | Weapon stats, model, crosshair; Charge rifle also owns its ephemeral beam lifecycle |

### Save and load

- `src/Persistence.lua` uses `JsonLib` (`libs/json.lua`) to write versioned JSON snapshots. Do not execute saved data as Lua and do not serialise raw LÖVE resources such as `Image`, `Source`, `Shader`, `Mesh`, or `Canvas`.
- `F1` calls `Persistence:save()` and writes the default `savegames/quicksave.json`; `F2` calls `Persistence:load()` and recreates the saved level before restoring runtime state. Menu saves such as `level_start` use the same JSON format and automatically receive the `.json` suffix.
- A gameplay save snapshot contains the current level, game state, player state, active level entities, timers and animation state, entity/global definition references, flags, kill/secret counters, `Juice`, and bullet-hole decals. Gameplay saves do not contain visual or interface settings. Active charge-rifle beams are intentionally ephemeral, collision-free effects and are not saved.
- Game settings are stored independently in `settings.json` by `src/Settings.lua`. This profile includes fullscreen, V-sync, maximum FPS, master volume, music volume, aim sensitivity, field of view (60-120 degrees, default 90), language, lighting/fog/FXAA/SSAO/bloom/normal-mapping toggles, and the SSAO preset. Loading a gameplay save must not overwrite this profile.
- Frame pacing is configured in `Settings.applyFramePacing()`: simulation stays on a fixed 60 Hz Tick update; V-sync owns presentation while enabled, otherwise Tick uses the configured maximum FPS only for presentation. Keep `libs/tick.lua` unchanged and avoid running the two presentation limiters together.
- Global `hdt` is the clamped per-tick delta derived from `love.update(dt)`; with the current Tick loop it is normally the fixed `Tick.rate` of `1/60` and drives gameplay, timers, animation, and physics. Presentation FPS does not change that rate: during gameplay `love.draw` interpolates models, camera, shadows, and dynamic light positions from `Tick.accum / Tick.rate` without advancing simulation; pause and pause-opened settings render the player's current camera without interpolation, and camera transitions reset the interpolation snapshot.
- Mouse movement is handled by `Controller.lua`; do not alter sensitivity semantics when changing frame pacing.
- Objects with GPU/audio resources are reconstructed through their normal constructors. Their plain mutable state is restored afterward, while derived child objects (`Sprite`, `CollisionBox`, `FlatShadow`, sounds, models, and parent links) are rebuilt or finalised by the existing runtime classes. AO-capable constructors must call `Entity:setAOOccluder(true)` after assigning the owned model so save/load reconstruction rebuilds the registry.
- Saved references and arrays use tagged JSON values (`table`, `entity`, `global`, `animation`) because runtime instances contain cycles and resource userdata that the JSON library cannot encode directly.
- `Enemy.noticeActivity(...)` only reacts to newly created visible corpses and bullet-hole decals; enemies have 360-degree vision and must be within `activityViewDistance` with line-of-sight. A visible player takes priority over investigating incidental activity. Player detection checks the collision-box center and four cardinal points on the collision-box perimeter so partially exposed bodies can be seen around corners; these points do not use the camera or eye height. Visibility and firing-lane results are cached per interpolation/simulation tick and invalidated when `CollisionBox.transformVersion` changes.
- AI line-of-sight uses `Collision.isSegmentClear`, which combines the existing sampled world, door, and optional glass checks into one pass while preserving the old sampled edge/endpoint semantics and activity tolerance. The shared `Collision.entityRay` remains the original sampled implementation for non-AI hitscan behavior.
- Taking non-lethal damage makes an enemy record the player's current position and enter the `search` state even without line-of-sight. A visible player immediately takes priority and switches the enemy to `react`.
- Player sightings, new visual activity, and non-lethal damage use `Enemy.alert()` to play `spottedSound` and spawn the `particle_playerSpotted` exclamation effect. Each enemy instance reserves this delayed alert once for its lifetime, and a pending alert is suppressed if the enemy is destroyed first.
- `Explosion:new(..., restoring)` suppresses sound and immediate damage when an in-progress explosion is reconstructed. `Corpse:new(..., restoring)` suppresses visual-activity notifications, and bullet-hole restoration uses the private non-notifying decoder path. Preserve these side-effect controls for reconstructed gameplay events.

**Important: adding or changing an entity type may require updating the save/load implementation.** Before considering the entity complete, determine whether it is persistent, derived, or intentionally ephemeral, then update every relevant part of `src/Persistence.lua`:

- Add the runtime class to `getEntityDescriptors()` when its instances must be saved.
- Add constructor inputs to `getEntitySpawn()` and the matching reconstruction branch to `createEntity()`.
- Add derived-resource synchronisation to `finalizeEntity()` when positions, models, collision boxes, sounds, animations, or parent relationships cannot be restored by generic state assignment alone.
- Extend `STATE_SKIP_KEYS`, `encodeValue()`, `decodeValue()`, or the global-reference registry when the entity owns non-JSON LÖVE resources, cycles, or a new global object-definition family.
- Add any entity-specific counters, lists, maps, or singleton state that is not derivable from the level and constructors to the snapshot, then restore it after the entities are rebuilt.
- Test both a same-level save/load and a load from a different level. Verify that every new entity survives the round trip with its constructor side effects, visual resources, collision state, timers, and references intact.

### Localization

`src/Localization.lua` stores EN/RU text in `t` and exposes `get_localized(key, ...)`; use translation keys for player-facing text and retain existing keys.

### Scaling & resolution

- Native interface and render resolution: `base_res_x/y` = 1920×1080 (`conf.lua`). `UI_SCALE` stays at `1.0`; at native resolution neither the scene nor the interface receives an additional global scale.
- Window: high-DPI is enabled, and `love.load` switches to fullscreen. `camera.aspectRatio` is read once at startup from the initial 16:9 window and remains tied to the fixed 1920×1080 render canvas.
- 3D scene: rendered to the fixed 1920×1080 off-screen canvas `Screen.canvas`. `Settings.apply()` calls `Screen:setCanvas()` to recreate it at native resolution.
- Canvas → window: `Hud.drawScreen()` blits the post-processed scene with `windowW / Screen.width` and `windowH / Screen.height`.
- UI coordinates, fonts, and layout are authored at 1920×1080. After the scene blit, `Hud.drawScreen()` resets the transform and applies exactly `windowW / Hud.w` and `windowH / Hud.h`; with `UI_SCALE=1.0` this is `1,1` on a native window and `window / 1920×1080` otherwise.
- `Hud`, `Message`, and `Menu` share that UI transform. Message widths use `Hud.w`, all menu centers use `x=960`, and menu hitboxes use the same native coordinates as drawing.
- Low-resolution pixel-art UI assets may still be drawn with a local integer scale inside their widget. That is asset presentation, not a global transform and must not affect text coordinates, cursor coordinates, or hit testing.
- `Controller:getCursorPos()` maps the raw OS cursor with `mouse.x * Hud.w / windowW` and `mouse.y * Hud.h / windowH`.
- LoadingScreen uses a separate pre-init transform from 1920×1080 to the current window, following the same scale contract.
- `Hud.scaleX/Y` records the active final UI transform for code that must temporarily render at 1:1 pixel scale, such as `Canvas.fromImage()`; it is reset at the start of every `Hud.draw()`.
- Camera zoom/shake uses `g3d.camera.fov` (`Player`, `Juice`) and is unrelated to UI or window scaling.

## Level file reference

Each level lives in `levels/<name>/` and contains six PNG maps (one pixel = one world tile), plus plain-text config files and an optional startup script.

| File | Purpose |
| --- | --- |
| `occ.png` | Occlusion / geometry map |
| `texture.png` | Texture atlas coordinates per tile |
| `elements.png` | Interactive objects (doors, switches, fans, …) |
| `entities.png` | Enemies and pickups |
| `props.png` | Decorative billboard sprites |
| `ids.png` | Numeric IDs linking levers to flag-locked doors |
| `nextlevel.txt` | Name of the next level (e.g. `e1m2`) |
| `song.txt` | Music filename inside `assets/audio/music/` |
| `onstart.lua` | *(optional)* Lua script executed once on level load |

`World:loadLevel(level, playerDir, playerPitch)` accepts optional yaw and pitch angles in radians. Both values are applied after the elements map has spawned the player, overriding the map look-target for that load; omitting them preserves the existing behavior. Example: `World:loadLevel("e1m1", rad(90), rad(0))`.

An `onstart.lua` script can override the map spawn and look-target for that level: `WorldSpawner:setPlayerLookTargetOverride(x,z)` and `WorldSpawner:setPlayerSpawnOverride(x,z)`. These overrides take priority over matching player pixels in `elements.png` and are cleared before the next level loads.

### `occ.png` — occlusion map

| Pixel colour | Meaning |
| --- | --- |
| Black `(0, 0, 0)` | Solid wall — blocks movement and line-of-sight |
| White `(255, 255, 255)` | Walkable room — floor and ceiling are rendered |

### `texture.png` — wall / floor / ceiling textures

Selects which tile from the 8 × 8 world texture atlas (`assets/worldAtlas.webp`) is applied at each position.

| Channel | Meaning |
| --- | --- |
| R | Atlas **column** (0 – 7) |
| G | Atlas **row** (0 – 7) |
| B | Unused, always 0 |

Pixel value per atlas coordinate:

| Column or row index | R / G value in image |
| --- | --- |
| 0 | 0 |
| 1 | 32 |
| 2 | 64 |
| 3 | 96 |
| 4 | 128 |
| 5 | 160 |
| 6 | 192 |
| 7 | 224 |

### `elements.png` — interactive objects

| RGB | Object |
| --- | --- |
| `(64, 64, 64)` | Door — lock ID read from `ids.png` (flag-locked; opened by a lever with the same ID) |
| `(128, 128, 128)` | Door — always unlocked (no lock) |
| `(76, 255, 0)` | Door — locked with green key |
| `(255, 0, 0)` | Door — locked with red key |
| `(0, 38, 255)` | Door — locked with blue key |
| `(91, 127, 0)` | Exit door — unlocked; transitions to next level |
| `(127, 201, 255)` | Glass pane (north–south orientation) |
| `(127, 146, 255)` | Glass pane (east–west orientation) |
| `(63, 100, 127)` | Metal bars (north–south orientation) |
| `(63, 73, 127)` | Metal bars (east–west orientation) |
| `(127, 51, 0)` | Lever — activates the flag whose ID matches `ids.png` at this tile |
| `(127, 0, 0)` | End-switch — activates flag and completes the level |
| `(192, 192, 192)` | Push-wall secret (subtle tint, slow push) |
| `(255, 255, 255)` | Push-wall secret (stronger tint, faster push) |
| `(0, 255, 255)` | Secret area trigger |
| `(178, 0, 255)` | Fan — weak wind (force 1.25) |
| `(255, 0, 110)` | Fan — medium wind (force 2) |
| `(255, 0, 220)` | Fan — strong wind (force 5.5) |
| `(182, 255, 0)` | Player spawn position |
| `(38, 127, 0)` | Player look-at target (sets initial camera direction) |

### `entities.png` — enemies and pickups

#### Keys

| RGB | Item |
| --- | --- |
| `(76, 255, 0)` | Green key |
| `(255, 0, 0)` | Red key |
| `(0, 38, 255)` | Blue key |

#### Ammo and special items

| RGB | Item |
| --- | --- |
| `(255, 178, 127)` | Bullets |
| `(255, 127, 127)` | Shells |
| `(127, 201, 255)` | Energy cells |
| `(218, 255, 127)` | Explosives |
| `(255, 233, 127)` | Golden melee item |
| `(214, 127, 255)` | Loot chest |
| `(255, 127, 237)` | Vitality chest |

#### Health items

| RGB | Item |
| --- | --- |
| `(127, 255, 197)` | Medkit |
| `(165, 255, 127)` | Med pouch |
| `(63, 127, 98)` | Rum |
| `(82, 127, 63)` | Barrel of rum |

#### Weapons

| RGB | Item |
| --- | --- |
| `(127, 63, 63)` | Shotgun |
| `(127, 89, 63)` | Machine gun |
| `(63, 100, 127)` | Charge rifle |
| `(127, 63, 118)` | Rocket launcher |

#### Enemies

| RGB | Enemy |
| --- | --- |
| `(255, 0, 110)` | Deckhand |
| `(255, 0, 220)` | Boatswain |
| `(178, 0, 255)` | Powder Monkey |
| `(72, 0, 255)` | Cooper |
| `(127, 0, 55)` | Striker |
| `(20, 105, 195)` | Captain (boss) |

### `props.png` — decorative sprites

Only pixels with **alpha > 0** spawn a prop. Set alpha = 255 for all prop pixels.

| Channel | Meaning |
| --- | --- |
| R | Prop sprite column in `assets/props/props.png` (0 – 7); value ≈ column × 16 |
| G | Row: `0` = ground row (solid, has collision box); any value > 0 = upper row (no collision) |
| A | Must be > 0; transparent pixels are skipped |

### `ids.png` — flag / door link IDs

Encodes a numeric ID at each tile: `id = R/255 + (G/255) × 10 + (B/255) × 100`.

**Practical usage:** paint the flag-locked door tile and its lever tile in `ids.png` with the **same unique pixel colour**. The exact colour does not matter as long as it is unique per door–lever pair.

Workflow to link a lever to a door:

1. In `elements.png` paint the door tile `(64, 64, 64)` and the lever tile `(127, 51, 0)`.
2. In `ids.png` paint **both** tiles with the same colour (e.g. `(255, 0, 0)` for pair 1, `(0, 255, 0)` for pair 2, `(0, 0, 255)` for pair 3, …).
3. When the player activates the lever the matching flag-locked door unlocks.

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

### g3d library (version 1.6.0, in `g3d/`, patched)

- Entry point: `g3d = require "g3d"`
- `g3d.newModel(verts, texture, translation, rotation, scale)` — create a 3D model and cache a conservative local bounding sphere
- `model:cloneForTransform(translation, rotation, scale)` — creates an independent matrix/fill-color model backed by the source model's immutable mesh geometry
- `model:draw([shader])` — draws a model after conservative sphere-frustum culling; default models use `g3d.shader`, while normal-mapped models select `g3d.normalMapShader`; explicit custom shaders such as the SSAO/beam passes keep precedence
- `g3d.spriteBatchShader` is reserved for pretransformed billboard vertices; `g3d.sendUniform(name, ...)` updates every specialised shader that exposes the supplied uniform
- Registered SSAO models notify `g3d.invalidateAOOccluders()` through `model:notifyChange()`; unchanged translation/rotation/scale values avoid matrix rebuilds and invalidation
- `model.frustumCullingEnabled = false` — required for meshes whose GPU vertex storage is updated independently of the model's original CPU vertices
- `model.fillColor = {r, g, b, a}` — color overlay; `a=0` means normal rendering, `a>0` adds tint (used for hit flash, world tint, etc.)
- `model.normalMap` plus `model.normalMapEnabled` opt a model into normal mapping; all other models retain the original lighting path
- `g3d.camera` — singleton camera; call `camera.lookInDirection(x,y,z, dir, pitch)` or `camera.lookAt(...)` to move it; `camera.isSphereVisible(x,y,z,radius)` performs conservative culling against the active render frustum
- `camera.updateViewMatrix()` / `camera.updateProjectionMatrix()` — resend matrices to default shader only; per-model matrices are sent in `model:draw()`
- `model:clone()`, `model:setTexture(tex)`, `model:compress()` available

### World normal mapping

- `assets/worldAtlas_normal.webp` is generated from `assets/worldAtlas.webp` by `_scripts/create_normal_maps.py`; the images must retain identical dimensions and tile UV layout.
- `bloom_enabled` and `normal_mapping_enabled` are independent states: **F7** calls `Controller.toggleBloom`, while **F8** calls only `Controller.toggleNormalMapping`.
- Normal mapping lives in `g3d/g3d.glsl`; `World.model` is the only model with `normalMap` and `normalMapEnabled` set.
- `MeshBuilder` stores one unit axis normal per vertex. The shader reconstructs tangent/bitangent analytically from that normal, so the 90-degree world grid needs no tangent attributes, derivatives, or extra per-vertex vectors.
- When **F8** is off, the world selects the standard g3d light response (`lightFactor = 1`). When it is on, `model:draw()` selects the compile-time normal-map shader variant, which performs one normal-map sample and modulates each active light relative to the flat face normal, so bloom no longer appears to toggle with F8.
- The light loop stops after `activeLightCount` and skips lights with zero radial attenuation before normal-map direction work; `Lighting.lua` keeps only active, frustum-visible light spheres in that contiguous prefix. Doors, push-walls, bars, sprites, projectiles, props, and view models use the standard variant without normal-map texture sampling.

### g3d compatibility notes

- g3d submodules resolve the singleton with `package.loaded.g3d`; do not use top-level `...` for module paths.
- Keep `g3d/` aligned with the legacy behavior expected by the project assets and runtime code.
- OBJ import must preserve the old coordinate convention: X/Y positions are negated and V coordinates are flipped to match the legacy loader output.
- The project relies on `fillColor` being present on every model and sent to the active shader before drawing.
- Transparent textures must be discarded in the pixel shader (`texcolor.a < 0.001`) to avoid invisible doors, bars, and walls.

### g3d shader (`g3d/g3d.glsl`)

- Split into `#ifdef VERTEX` / `#ifdef PIXEL` blocks (both in one file)
- Vertex varyings exported: `worldPosition`, `viewPosition`, `screenPosition`, `vertexNormal`, `vertexColor`
- Pixel shader discards `texcolor.a < 0.001` and applies `fillColor` overlay
- Compile-time `G3D_NORMAL_MAPPING_ENABLED` and `G3D_SPRITE_BATCH_ENABLED` defines remove unused model/sprite branches from the generated shader variants; `World.model` selects the normal-map variant only while enabled
- `extern vec4 fillColor` — use `shader:hasUniform("fillColor")` before sending in custom shaders
- The sprite variant consumes pretransformed `VertexPosition` and per-vertex `VertexFillColor`; ordinary models continue to use `modelMatrix` and `fillColor`
- `extern int activeLightCount` — bounds the point-light loop without recompiling or changing the 32-slot arrays; zero-attenuation lights are skipped before normal-map direction calculations
- `uniform bool isCanvasEnabled` — flips Y when rendering to a canvas

### Love2D GLSL conventions

- Use `Texel(image, uv)` to sample textures (not `texture2D`)
- Uniforms declared with `extern`, not `uniform`
- No `#version` or `#pragma language` needed for constant-bound loops (GLSL 1.20 compat)
- Canvas can be passed as `Image` uniform via `shader:send("name", canvas)`
- Uniform **arrays** only accept the spread form: `shader:send("samples", unpack(samples))` —
  a table of tables (`shader:send("samples", samples)`) throws `number expected, got table`
- Samplers must be `Image`; `extern vec4 foo = vec4(...)` defaults are supported
- `--` is not a comment in GLSL (use `//`), and `vec4(a, b)` is invalid — use `vec4(a, b, b, b)`
- Canvas textures are stored vertically flipped: a projected point needs `uv.y = 1 - uv.y`;
  sampling with a full-screen quad's `uv` already matches screen orientation

## Canvas post-process pipeline

Every 3-D pass must start with deterministic shader, blend, depth, and cull state. `love.draw` explicitly clears the scene canvas depth buffer each frame, and `LoadingScreen:present()` restores the font, shader, blend, depth, and cull state it temporarily changes. `ViewModel.draw()` restores the world camera matrices after the weapon pass, so a render-only Tick frame cannot draw the world with weapon camera state. SSAO restores its captured graphics state, and `Hud.drawScreen()` starts the 2-D post-process chain with depth testing disabled. The first-person view model is deliberately not present in `Screen.canvas`; it is rendered after world bloom and SSAO with a separate cleared depth buffer, so level AO cannot affect or show through the weapon.

The scene is rendered through a **full-screen post-process** chain each frame:

1. `lg.setCanvas({Screen.canvas, depth = true})` — render the world and scene content without the first-person view model
2. `lg.setCanvas()` — restore the default render target
3. `Hud.drawScreen()` optionally extracts bloom at 25% resolution and runs horizontal/vertical 5-tap blurs
4. `assets/shaders/postprocessing.glsl` applies bloom and SSAO independently but composites them together into `fxaa_source_canvas` in one full-resolution pass; when both effects are off, `Hud.drawScreen()` uses a direct blit instead
5. `ViewModel.draw()` overlays the weapon, muzzle flash, and melee model with a freshly cleared depth buffer
6. The FXAA 3.11 shader anti-aliases that source canvas and draws it to the window
7. HUD and message elements are drawn afterward in HUD coordinates

## Screen-space ambient occlusion (SSAO)

N8AO-derived SSAO, ported to LÖVE and adapted to a view-space (no inverse-matrix) implementation.
It runs inside `love.update` (priority 50, after `Player` has positioned the camera). `Tick.frame`
gates the GPU chain to at most one update between presentation frames, so fixed-step catch-up updates
cannot run SSAO repeatedly before a single `love.draw`. The HUD composite in `Hud.drawScreen` only
samples the finished occlusion buffer.

### Files

| File | Responsibility |
| --- | --- |
| `src/SSAO.lua` | Buffers, passes, temporal history, artist controls |
| `assets/shaders/ssao_depth.glsl` | Renders the world and pretransformed AO occluder batches into an `rgba16f` view-space position buffer |
| `assets/shaders/ssao.glsl` | Hemisphere sampling: writes `r = occlusion`, `gb = octahedral view normal`, `a = positive view depth` |
| `assets/shaders/ssao_blur.glsl` | Fast depth-aware poisson denoise; each tap reads the packed AO buffer once, then the final iteration blends directly into history |
| `assets/shaders/ssao_accumulate.glsl` | Zero-denoise fallback for alpha-blending the raw AO result into history |
| `assets/shaders/ssao_composite.glsl` | Standalone AO composite retained for compatibility; normal HUD rendering uses `postprocessing.glsl` |
| `assets/shaders/bloom_extract.glsl` | Threshold extraction and downsample to 25% resolution |
| `assets/shaders/bloom_blur.glsl` | Separable 5-tap Gaussian blur for the low-resolution bloom buffers |
| `assets/shaders/postprocessing.glsl` | Composites preblurred bloom and SSAO over the full-resolution scene in one pass, with independent enable uniforms |
| `assets/textures/blueNoise.png` | 64×64 RGBA blue noise (one decorrelated channel per denoise iteration); rebake with `python misc/make_blue_noise.py` |

### Pipeline (per frame)

1. `renderPosition` – draws `World.model` with the regular depth shader, then draws registered entity occluders as cached pretransformed meshes grouped by texture with the batch depth shader. The full pass is skipped while camera matrices, level, and occluder version are unchanged.
2. `renderAO` – `aoSamples` hemisphere samples rotated by blue noise + golden-ratio frame jitter. The result packs occlusion, an octahedral normal, and positive view depth into one `rgba16f` texture.
3. `renderBlur` – depth/normal-aware poisson taps read only that packed texture (one fetch per tap), reconstruct view position from UV + depth, and ping-pong intermediate `rgba16f` buffers when a preset uses multiple passes.
4. The final blur writes `alpha = 1/(frame+1)` and blends directly into `historyCanvas`, removing a separate
   accumulation full-screen pass. `renderAccumulation` remains the fallback for zero denoise iterations.
5. `SSAO:isCompositeActive()` reports whether history is valid. `Hud.drawScreen` combines that state with
   `bloom_enabled` in `postprocessing.glsl`, so bloom and SSAO can be disabled independently without stale
   history or an unused bloom pass affecting the output. The first-person view model is drawn afterward,
   so the world-only AO buffer never composites onto weapon pixels.

### Quality presets

`DEFAULT_CONFIG` holds the artist defaults; `PRESETS` is derived from N8AO and tuned to the packed-buffer blur implementation.
Switch with `]` (higher) / `[` (lower) — handled by `Input:isScancodePressed` in `src/Input.lua`, so the
binding works on a non-latin layout and ignores auto-repeat. `SSAO:setPreset(name)` / `SSAO:cyclePreset(n)`
are the API entry points; `SSAO.presetName` / `SSAO.presetIndex` report the active mode.

| Preset | AO samples | Denoise samples | Denoise radius | Denoise iterations | Resolution scale | Motion history persistence |
| --- | --- | --- | --- | --- | --- | --- |
| `AO Off` | — (`enabled = false`) | — | — | — | — | 0 |
| `Very Low` | 8 | 4 | 16 | 2 | 0.25 | 0 |
| `Low` | 8 | 4 | 8 | 2 | 0.5 | 0 |
| `Medium` (default) | 16 | 8 | 6 | 1 | 0.5 | 0 |
| `High` | 16 | 16 | 5 | 1 | 0.75 | 0.25 |
| `Ultra` | 32 | 16 | 4 | 2 | 1.0 | 0.75 |

Presets touch sampling and motion-history persistence; `aoRadius`, `distanceFalloff`, `intensity` and
`color` stay under artist control. High and Ultra retain previous AO history while the camera moves,
reducing single-frame noise at those levels. Medium replaces the history on every moving-camera frame.
The blur gives darker AO values a lighter center weight, so its neighbour samples suppress dark-scene
noise without a separate low-performance cleanup pass.

### Things to remember

- AO buffers are `readable = true` `rgba16f` canvases at `Screen.width * resolutionScale` (default 0.5).
  Depth-format canvases (`depth24stencil8`) are **not** shader-readable in LÖVE, hence the colour prepass.
- The prepass must use `lg.setCanvas({canvas, depth = true})`; canvases have no depth buffer otherwise.
- Model-owning entities register with `Entity:setAOOccluder(true)`; do not assign `aoOccluder` directly. The registry drives `Entity.aoOccluders`, and model transforms, frame geometry, texture, hidden state, registration, and destruction advance `g3d.aoOccluderVersion` only when the cached batches may actually change.
- AO entity vertices are transformed once into reusable dynamic meshes keyed by texture. Camera-only changes redraw these meshes with new view/projection matrices without rescanning `Entity.list` or resubmitting every model's uniforms.
- Sample positions are projected with `offset.y = 1 - offset.y` because canvas textures are stored flipped.
- Normals are reconstructed from neighbouring positions, flipped to face the camera, and octahedrally encoded with positive view depth in the AO buffer; the blur no longer samples the position prepass per tap.
- Blur edge weights use a cheap quadratic depth rejection instead of `exp`, while `sampleScale` and `inverseDistance` are precomputed on the CPU.
- Invariant AO/blur uniforms stay bound to the shader until a buffer or sample-count shader is rebuilt; hot-path code only sends frame-varying values.
- `lg.push()` + `lg.origin()` wrap the passes: update-time drawing otherwise inherits the HUD transform
  left over from the previous frame. Depth/blend/shader state is restored manually.
- Defines `SSAO.aoRadius` (0.75), `distanceFalloff` (1.0), `intensity` (2.5), `color` (black). N8AO's
  reference defaults are 5.0 / 1.0 / 5.0 / black, but this world is one unit per tile, so a 5.0 radius
  occludes everything — raise it only for large open spaces.
- `SSAO:invalidate()` drops the position buffer and temporal history (after level or geometry changes).
- `SSAO.update_and_draw()` records the current `Tick.frame` after a successful render; repeated fixed updates before the next `love.draw` return early. Level changes are still detected before that guard so stale AO history cannot survive a level transition.
- Changing `aoSamples` / `denoiseSamples` recompiles that shader on the spot, so presets are cheap but a
  rapid key-repeat would stutter — hence the auto-repeat filter in `Input:isScancodePressed`.
- FXAA 3.11 runs in `Hud.drawScreen()` after bloom and SSAO compositing.

## FXAA shader (`assets/shaders/FXAA_311.glsl`)

Love2D GLSL fragment shader. Entry: `vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screen_coords)`.

### Uniforms

| name                       | type   | description                         |
|----------------------------|--------|-------------------------------------|
| `resolution`               | vec2   | source canvas pixel dimensions      |
| `qualitySubpix`            | float  | sub-pixel alias removal amount      |
| `qualityEdgeThreshold`     | float  | contrast threshold for edge tests   |
| `qualityEdgeThresholdMin`  | float  | minimum edge threshold              |

## Love2D version

11.5 on Windows 10 x64. Shader language: GLSL 1.20 compatible (Love2D default).

## Extending and running the game

### Documentation maintenance

Whenever project functionality, structure, conventions, formats, or validation steps change, update this file so the instructions remain accurate.

### Screenshot functionality

Use `take_screenshot(file_name)` function to capture the current screen and copy it to the clipboard or save it to a PNG file if `file_name` is provided. Could be used in conjunction with `KnifeTimer`.

### Check Lua syntax (luac)

```powershell
& 'D:\gamedev\Love2D\Lua5.1\luac.exe' -p 'path\to\file.lua'
if ($LASTEXITCODE -ne 0) { throw 'Lua syntax check failed.' }
```

Exit code `0` means success; a non-zero exit code means syntax error.

### Quick syntax check for all Lua files

Run the command from the project root:

```powershell
$luac = 'D:\gamedev\Love2D\Lua5.1\luac.exe'
$failed = @()

Get-ChildItem -Recurse -File -Filter *.lua | ForEach-Object {
  & $luac -p $_.FullName
  if ($LASTEXITCODE -ne 0) { $failed += $_.FullName }
}

if ($failed.Count -gt 0) {
  throw "Lua syntax check failed for:`n$($failed -join "`n")"
}

Write-Host 'Lua syntax check passed.'
```

### Run the game (Love2D)

Run this from the project root:

```powershell
& 'D:\gamedev\Love2D\love-11.5-win64\love.exe' '.'
```
