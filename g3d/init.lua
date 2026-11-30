-- written by groverbuger for g3d
-- MIT license

--[[
         __       __
       /'__`\    /\ \
   __ /\_\L\ \   \_\ \
 /'_ `\/_/_\_<_  /'_` \
/\ \L\ \/\ \L\ \/\ \L\ \
\ \____ \ \____/\ \___,_\
 \/___L\ \/___/  \/__,_ /
   /\____/
   \_/__/
--]]

local g3d = {
    _VERSION     = "g3d 1.6.0",
    _DESCRIPTION = "Simple and easy 3D engine for LÖVE.",
    _URL         = "https://github.com/groverburger/g3d",
    _LICENSE     = [[
        MIT License

        Copyright (c) 2026 groverburger

        Permission is hereby granted, free of charge, to any person obtaining a copy
        of this software and associated documentation files (the "Software"), to deal
        in the Software without restriction, including without limitation the rights
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
        copies of the Software, and to permit persons to whom the Software is
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
        SOFTWARE.
    ]],
    path = ...,
    shaderpath = (...):gsub("%.", "/") .. "/g3d.glsl",
}
package.loaded[g3d.path] = g3d

-- the shader is what does the heavy lifting, displaying 3D meshes on your 2D monitor
local shaderSource = love.filesystem.read(g3d.shaderpath)
assert(shaderSource, "g3d: unable to read shader " .. g3d.shaderpath)


--- Compiles one g3d shader with its sprite-batch and normal-map paths fixed.
local function newShaderVariant(spriteBatchEnabled, normalMappingEnabled)
    local defines = "#define G3D_SPRITE_BATCH_ENABLED " ..
        (spriteBatchEnabled and "1" or "0") .. "\n" ..
        "#define G3D_NORMAL_MAPPING_ENABLED " ..
        (normalMappingEnabled and "1" or "0") .. "\n"

    return love.graphics.newShader(defines .. shaderSource)
end

g3d.shader = newShaderVariant(false, false)
g3d.normalMapShader = newShaderVariant(false, true)
g3d.spriteBatchShader = newShaderVariant(true, false)
g3d.shaders = {g3d.shader, g3d.normalMapShader, g3d.spriteBatchShader}
g3d.aoOccluderVersion = 0


--- Invalidates cached SSAO geometry after an AO occluder changes.
function g3d.invalidateAOOccluders()
    g3d.aoOccluderVersion = g3d.aoOccluderVersion + 1
end


--- Sends a uniform to every g3d shader variant that exposes it.
function g3d.sendUniform(name, ...)
    local sent = false

    for i = 1, #g3d.shaders do
        local shader = g3d.shaders[i]
        if shader:hasUniform(name) then
            shader:send(name, ...)
            sent = true
        end
    end

    return sent
end


g3d.newModel = require("g3d.model")
g3d.camera = require("g3d.camera")
g3d.collisions = require("g3d.collisions")
g3d.loadObj = require("g3d.objloader")
g3d.vectors = require("g3d.vectors")
g3d.interpolationTick = 0
g3d.renderAlpha = 1


-- advances the interpolation generation and captures the camera's fixed-step state
function g3d.beginUpdate()
    g3d.interpolationTick = g3d.interpolationTick + 1
    g3d.camera.captureInterpolationState()
end


-- skips interpolation across teleports or complete world-state replacement
function g3d.resetInterpolation()
    g3d.interpolationTick = g3d.interpolationTick + 1
    g3d.camera.captureInterpolationState()
end


-- enables render-only interpolation for the supplied fixed-step alpha
function g3d.beginRender(alpha)
    g3d.renderAlpha = math.max(0, math.min(1, alpha or 1))
    g3d.camera.setRenderInterpolation(g3d.renderAlpha)
end


-- disables interpolation after presentation so update-time rendering uses current state
function g3d.endRender()
    g3d.renderAlpha = 1
    g3d.camera.clearRenderInterpolation()
end

g3d.camera.updateProjectionMatrix()
g3d.camera.updateViewMatrix()

-- so that far polygons don't overlap near polygons
love.graphics.setDepthMode("lequal", true)

return g3d
