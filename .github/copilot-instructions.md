# Copilot instructions (Love2D / Lua)

## Project goal

## Project structure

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

## Lua conventions used here
- `lg = love.graphics` alias used throughout
- `math.clamp` is added by `utils.lua`
- `print_log(msg)` for debug output (defined in `utils.lua`)

## Love2D version
11.5 on Windows 10 x64. Shader language: GLSL 1.20 compatible (Love2D default).
