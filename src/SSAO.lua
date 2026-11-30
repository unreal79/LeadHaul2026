-- Screen-space ambient occlusion: view-space depth prepass, hemisphere sampling, poisson denoise, and temporal accumulation.
-- Ported from N8AO js (CC0)
local file = {priority = 50}

SSAO = {}

-- Quality presets (performance: aoSamples × denoiseIterations × resolutionScale²)
local PRESETS = {
    ["AO Off"] = {
        enabled = false, temporalPersistence = 0.0,
    },
    ["Very Low"] = {
        enabled = true, aoSamples = 8, denoiseSamples = 4, denoiseRadius = 16,
        denoiseIterations = 1, resolutionScale = .25, temporalPersistence = 0.0,
    },
    ["Low"] = {
        enabled = true, aoSamples = 8, denoiseSamples = 6, denoiseRadius = 8,
        denoiseIterations = 1, resolutionScale = .5, temporalPersistence = 0.0,
    },
    ["Medium"] = {
        enabled = true, aoSamples = 16, denoiseSamples = 8, denoiseRadius = 6,
        denoiseIterations = 1, resolutionScale = .5, temporalPersistence = 0.0,
    },
    ["High"] = {
        enabled = true, aoSamples = 16, denoiseSamples = 16, denoiseRadius = 5,
        denoiseIterations = 1, resolutionScale = .75, temporalPersistence = .25,
    },
    ["Ultra"] = {
        enabled = true, aoSamples = 32, denoiseSamples = 16, denoiseRadius = 4,
        denoiseIterations = 2, resolutionScale = 1, temporalPersistence = .75,
    },
}

-- Artist controls. Change these fields at runtime (call SSAO:applyConfig() afterwards
-- when changing the sample counts) or pass a table to SSAO:setConfig().
--
-- aoRadius          : world-space sampling radius of the occlusion search. N8AO ships 5.0, but this
--                     world uses one unit per tile (a room is ~1 unit tall), so 5.0 would occlude
--                     the entire screen. 0.75 is tuned for tile-sized geometry.
-- distanceFalloff   : how quickly occlusion fades when the depth difference grows
-- intensity         : exponent applied to the AO term; higher values darken corners more
--                     (N8AO's default is 5.0, which is very aggressive on a 0.75 radius)
-- color             : colour of fully occluded pixels
-- colorMultiply     : true tints the scene, false replaces occluded pixels with `color`
-- aoSamples         : hemisphere samples per pixel (quality / cost)
-- denoiseSamples    : poisson taps per denoise iteration
-- denoiseRadius     : denoise radius in AO-buffer pixels
-- denoiseIterations : number of denoise passes
-- resolutionScale   : AO buffer size relative to the 3D render canvas
-- accumulate        : temporal accumulation while the camera is static
-- temporalPersistence: fraction of previous-frame AO retained while the camera moves
local DEFAULT_CONFIG = {
    enabled             = true,
    aoSamples           = PRESETS["Medium"].aoSamples,
    denoiseSamples      = PRESETS["Medium"].denoiseSamples,
    denoiseRadius       = PRESETS["Medium"].denoiseRadius,
    denoiseIterations   = PRESETS["Medium"].denoiseIterations,
    resolutionScale     = PRESETS["Medium"].resolutionScale,
    aoRadius            = 0.75,
    distanceFalloff     = 1.0,
    intensity           = 2.5,
    color               = {0, 0, 0},
    colorMultiply       = true,
    biasOffset          = 0.0,
    biasMultiplier      = 0.0,
    accumulate          = true,
    temporalPersistence = PRESETS["Medium"].temporalPersistence,
}

-- Cycle order for the "[" / "]" hotkeys.
local PRESET_ORDER = {
    "AO Off",
    "Very Low",
    "Low",
    "Medium",
    "High",
    "Ultra",
}

local PRESET_LABELS = {
    ["AO Off"] = t.ao_off,
    ["Very Low"] = t.ao_very_low,
    ["Low"] = t.ao_low,
    ["Medium"] = t.ao_medium,
    ["High"] = t.ao_high,
    ["Ultra"] = t.ao_ultra,
}

-- Physical keys (scancodes) that switch presets, so the binding also works on a non-latin layout.
local PRESET_NEXT_SCANCODE = "]"
local PRESET_PREVIOUS_SCANCODE = "["

local NOISE_PATH = "assets/textures/blueNoise.png"
local NOISE_SIZE = 64 -- Blue-noise texture dimensions in pixels.
local DENOISE_RINGS = 11 -- Number of spiral turns in the denoise sample disk.
local OCCLUDER_BATCH_VERTEX_FORMAT = {
    {"VertexPosition", "float", 3},
    {"VertexTexCoord", "float", 2},
}

local SSAOClass = {}


--- Returns the position of a preset name in PRESET_ORDER (defaults to 1).
local function presetIndexOf(name)
    for i, presetName in ipairs(PRESET_ORDER) do
        if presetName == name then
            return i
        end
    end

    return 1
end


--- Generates hemisphere sample directions around the normal (N8AO's golden-angle spiral).
local function generateHemisphereSamples(count)
    local samples = {}

    for k = 0, count - 1 do
        local theta = 2.399963 * k
        local r = math.sqrt(k + .5) / math.sqrt(count)
        local x = r * math.cos(theta)
        local y = r * math.sin(theta)
        local z = math.sqrt(max(0, 1 - (x * x + y * y)))

        samples[#samples + 1] = {x, y, z}
    end

    return samples
end


--- Generates the poisson disk used by the denoise pass (N8AO's spiral disk).
local function generateDenoiseSamples(count, rings)
    local samples = {}
    local angleStep = 2 * pi * rings / count
    local radiusStep = 1 / count
    local radius = radiusStep
    local angle = 0

    for i = 1, count do
        local r = radius ^ .75
        samples[#samples + 1] = {cos(angle) * r, sin(angle) * r}

        radius = radius + radiusStep
        angle = angle + angleStep
    end

    return samples
end


--- Loads a shader file and replaces placeholder tokens with the given values.
local function loadShader(path, replacements)
    local source = lf.read(path)
    if not source then
        error("SSAO: unable to read shader " .. tostring(path))
    end

    for token, value in pairs(replacements) do
        source = source:gsub(token, tostring(value))
    end

    return lg.newShader(source)
end


--- Creates a readable float canvas; falls back to the default format on weak GPUs.
local function newBuffer(width, height)
    local ok, canvas = pcall(lg.newCanvas, width, height, {format = "rgba16f", readable = true})
    if not ok or not canvas then
        canvas = lg.newCanvas(width, height, {readable = true})
    end

    return canvas
end


--- Creates a blank 16-element matrix used to detect camera changes.
local function newMatrixState()
    local matrix = {}

    for i = 1, 16 do
        matrix[i] = 0
    end

    return matrix
end


--- Returns true when two 4x4 matrices differ.
local function matrixChanged(a, b)
    for i = 1, 16 do
        if abs(a[i] - b[i]) > .000001 then
            return true
        end
    end

    return false
end


--- Copies a 4x4 matrix into the given destination table.
local function copyMatrix(source, destination)
    for i = 1, 16 do
        destination[i] = source[i]
    end
end


--- Sends shader uniforms that remain valid until shaders or buffers are rebuilt.
local function bindStaticShaderUniforms(instance)
    if not instance.positionCanvas or not instance.noiseImage then
        return
    end

    local aoShader = instance.aoShader
    aoShader:send("posTex", instance.positionCanvas)
    aoShader:send("blueNoise", instance.noiseImage)
    aoShader:send("resolution", instance.bufferResolution)
    aoShader:send("samples", unpack(instance.samples))
    aoShader:send("noiseSize", NOISE_SIZE)

    local blurShader = instance.blurShader
    blurShader:send("blueNoise", instance.noiseImage)
    blurShader:send("poissonDisk", unpack(instance.denoiseDisk))
    blurShader:send("noiseSize", NOISE_SIZE)
end


--- Creates the SSAO singleton, its shaders, and its render buffers.
function SSAOClass:new()
    local inst = Class:init(SSAOClass)

    inst:setConfig(DEFAULT_CONFIG, true)
    inst.presetName = "Medium"
    inst.presetIndex = presetIndexOf(inst.presetName)
    inst.samples = generateHemisphereSamples(inst.aoSamples)
    inst.denoiseDisk = generateDenoiseSamples(inst.denoiseSamples, DENOISE_RINGS)
    inst.builtAOSamples = inst.aoSamples
    inst.builtDenoiseSamples = inst.denoiseSamples

    inst.depthShader = loadShader("assets/shaders/ssao_depth.glsl", {
        __SSAO_PRETRANSFORMED__ = 0,
    })
    inst.batchDepthShader = loadShader("assets/shaders/ssao_depth.glsl", {
        __SSAO_PRETRANSFORMED__ = 1,
    })
    inst.aoShader = loadShader("assets/shaders/ssao.glsl", {__AO_SAMPLES__ = inst.aoSamples})
    inst.blurShader = loadShader("assets/shaders/ssao_blur.glsl", {__DENOISE_SAMPLES__ = inst.denoiseSamples})
    inst.accumulateShader = lg.newShader("assets/shaders/ssao_accumulate.glsl")
    inst.compositeShader = lg.newShader("assets/shaders/ssao_composite.glsl")

    inst.noiseImage = lg.newImage(NOISE_PATH)
    inst.noiseImage:setFilter("nearest", "nearest")
    inst.noiseImage:setWrap("repeat", "repeat")

    local quadData = love.image.newImageData(1, 1)
    quadData:setPixel(0, 0, 1, 1, 1, 1)
    inst.quad = lg.newImage(quadData)

    inst.frame = 0
    inst.lastRenderFrame = -1
    inst.cameraMoved = true
    inst.positionValid = false
    inst.historyValid = false
    inst.levelName = nil
    inst.occluderVersion = -1
    inst.occluderBatches = {}
    inst.activeOccluderBatches = {}
    inst.fallbackOccluders = {}
    inst.occluderBatchValid = false
    inst.lastViewMatrix = newMatrixState()
    inst.lastProjectionMatrix = newMatrixState()
    inst.bufferResolution = {0, 0}
    inst.projectionScale = {1, 1}
    inst.sampleScale = {0, 0}
    inst.biasAdjustment = {0, 0}

    inst.width,inst.height = 0,0
    inst:createBuffers()

    return inst
end


--- Copies the given config values onto the instance.
function SSAOClass.setConfig(self, config, silent)
    for key, value in pairs(config) do
        if type(value) == "table" then
            self[key] = {unpack(value)}
        else
            self[key] = value
        end
    end

    if not silent then
        self:applyConfig()
    end
end


--- Rebuilds sample-dependent shaders when the sample counts change.
function SSAOClass.applyConfig(self)
    local shaderRebuilt = false

    if self.builtAOSamples ~= self.aoSamples then
        self.builtAOSamples = self.aoSamples
        self.samples = generateHemisphereSamples(self.aoSamples)
        self.aoShader = loadShader("assets/shaders/ssao.glsl", {__AO_SAMPLES__ = self.aoSamples})
        self:invalidate()
        shaderRebuilt = true
    end

    if self.builtDenoiseSamples ~= self.denoiseSamples then
        self.builtDenoiseSamples = self.denoiseSamples
        self.denoiseDisk = generateDenoiseSamples(self.denoiseSamples, DENOISE_RINGS)
        self.blurShader = loadShader("assets/shaders/ssao_blur.glsl", {__DENOISE_SAMPLES__ = self.denoiseSamples})
        self:invalidate()
        shaderRebuilt = true
    end

    if shaderRebuilt then
        bindStaticShaderUniforms(self)
    end
end


--- Drops the cached position buffer and temporal history so the next frame starts fresh.
function SSAOClass.invalidate(self)
    self.frame = 0
    self.positionValid = false
    self.historyValid = false
end


--- Applies a named quality preset (see PRESETS) and rebuilds the sample dependent resources.
function SSAOClass.setPreset(self, name, silent)
    local preset = PRESETS[name]

    if not preset then
        return false
    end

    self.presetName = name
    self.presetIndex = presetIndexOf(name)
    self:setConfig(preset, true)
    self:applyConfig()
    self:checkBuffers()
    self:invalidate()

    if not silent then
        print_log("SSAO preset: " .. name
            .. " (aoSamples=" .. self.aoSamples
            .. ", denoiseSamples=" .. self.denoiseSamples
            .. ", denoiseRadius=" .. self.denoiseRadius
            .. ", scale=" .. self.resolutionScale
            .. ", motionPersistence=" .. self.temporalPersistence .. ")", true)

        Settings:setSSAOPreset(name)
    end

    if not silent then
        -- replace the previous notification instead of stacking one line per key press
        if self.presetMessage then
            self.presetMessage:destroy()
        end

        local presetLabel = get_localized(PRESET_LABELS[name])
        self.presetMessage = Message:new(get_localized(t.ambient_occlusion, presetLabel), 1.5)
    end

    return true
end


--- Moves through PRESET_ORDER by the given offset, wrapping around.
function SSAOClass.cyclePreset(self, offset)
    local count = #PRESET_ORDER
    local index = ((self.presetIndex or 1) - 1 + offset) % count + 1

    return self:setPreset(PRESET_ORDER[index])
end


--- Switches quality presets with the "[" (previous) and "]" (next) keys.
--- Uses scancodes so the binding keeps working on a non-latin keyboard layout.
function SSAOClass.handle_preset_input(self)
    if not Input.isScancodePressed then
        return
    end

    if Input:isScancodePressed(PRESET_NEXT_SCANCODE) then
        self:cyclePreset(1)
    elseif Input:isScancodePressed(PRESET_PREVIOUS_SCANCODE) then
        self:cyclePreset(-1)
    end
end


--- Creates the AO render buffers at the current screen resolution.
function SSAOClass.createBuffers(self)
    local width = max(1, floor(Screen.width * self.resolutionScale))
    local height = max(1, floor(Screen.height * self.resolutionScale))

    self.width,self.height = width,height
    self.bufferResolution[1],self.bufferResolution[2] = width,height

    self.positionCanvas = newBuffer(width, height)
    self.positionCanvas:setFilter("nearest", "nearest")

    self.aoCanvas = newBuffer(width, height)
    self.blurCanvas = newBuffer(width, height)
    self.historyCanvas = newBuffer(width, height)

    self.aoCanvas:setFilter("linear", "linear")
    self.blurCanvas:setFilter("linear", "linear")
    self.historyCanvas:setFilter("linear", "linear")

    self.historyValid = false
    bindStaticShaderUniforms(self)
end


--- Recreates the buffers when the resolution scale or the 3D canvas size changes.
function SSAOClass.checkBuffers(self)
    local width = max(1, floor(Screen.width * self.resolutionScale))
    local height = max(1, floor(Screen.height * self.resolutionScale))

    if width ~= self.width or height ~= self.height then
        self:createBuffers()
        self:invalidate()
    end
end


--- Appends a model's transformed vertices to a pretransformed depth batch.
local function appendOccluderModel(batch, model)
    local matrix = model.matrix

    for i = 1, #model.verts do
        local vertex = model.verts[i]
        local x,y,z = vertex[1],vertex[2],vertex[3]
        batch.vertexCount = batch.vertexCount + 1

        local output = batch.vertices[batch.vertexCount]
        if not output then
            output = {}
            batch.vertices[batch.vertexCount] = output
        end

        output[1] = matrix[1] * x + matrix[2] * y + matrix[3] * z + matrix[4]
        output[2] = matrix[5] * x + matrix[6] * y + matrix[7] * z + matrix[8]
        output[3] = matrix[9] * x + matrix[10] * y + matrix[11] * z + matrix[12]
        output[4] = vertex[4] or 0
        output[5] = vertex[5] or 0
    end
end


--- Rebuilds cached world-space occluder batches after geometry or visibility changes.
function SSAOClass.rebuildOccluderBatches(self)
    for _, batch in pairs(self.occluderBatches) do
        batch.active = false
        batch.vertexCount = 0
    end

    for i = #self.activeOccluderBatches, 1, -1 do
        self.activeOccluderBatches[i] = nil
    end
    for i = #self.fallbackOccluders, 1, -1 do
        self.fallbackOccluders[i] = nil
    end

    for _, entity in ipairs(Entity.aoOccluders) do
        local model = entity.model

        if model and not entity.hidden then
            if model.verts and model.texture then
                local batch = self.occluderBatches[model.texture]

                if not batch then
                    batch = {
                        texture = model.texture,
                        vertices = {},
                        vertexCount = 0,
                        capacity = 0,
                    }
                    self.occluderBatches[model.texture] = batch
                end

                if not batch.active then
                    batch.active = true
                    self.activeOccluderBatches[#self.activeOccluderBatches + 1] = batch
                end

                appendOccluderModel(batch, model)
            elseif model.mesh then
                self.fallbackOccluders[#self.fallbackOccluders + 1] = model
            end
        end
    end

    for _, batch in ipairs(self.activeOccluderBatches) do
        if not batch.mesh or batch.capacity < batch.vertexCount then
            if batch.mesh then
                batch.mesh:release()
            end

            batch.mesh = lg.newMesh(
                OCCLUDER_BATCH_VERTEX_FORMAT,
                batch.vertexCount,
                "triangles",
                "dynamic"
            )
            batch.capacity = batch.vertexCount
        end

        batch.mesh:setTexture(batch.texture)
        batch.mesh:setVertices(batch.vertices)
        batch.mesh:setDrawRange(1, batch.vertexCount)
    end

    self.occluderBatchValid = true
end


--- Draws every cached AO occluder batch with the pretransformed depth shader.
function SSAOClass.drawOccluderBatches(self)
    if not self.occluderBatchValid then
        self:rebuildOccluderBatches()
    end

    local shader = self.batchDepthShader
    lg.setShader(shader)
        shader:send("viewMatrix", g3d.camera.getRenderViewMatrix())
        shader:send("projectionMatrix", g3d.camera.getRenderProjectionMatrix())
        shader:send("isCanvasEnabled", true)

        for _, batch in ipairs(self.activeOccluderBatches) do
            if batch.vertexCount > 0 then
                lg.draw(batch.mesh)
            end
        end
    lg.setShader()

    for _, model in ipairs(self.fallbackOccluders) do
        model:draw(self.depthShader)
    end
end


--- Renders the static world and registered entity geometry into the position buffer.
function SSAOClass.renderPosition(self)
    lg.setCanvas({self.positionCanvas, depth = true})
    lg.clear(0, 0, 0, 0)

    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("replace", "premultiplied")
    lg.setDepthMode("lequal", true)

    World.model:draw(self.depthShader)

    -- Thin bars and push-walls remain two-sided in the SSAO prepass.
    lg.setMeshCullMode("none")
    self:drawOccluderBatches()
    lg.setMeshCullMode("back")
    lg.setShader()
end


--- Returns true when registered AO occluder geometry changed since the last prepass.
function SSAOClass.occludersMoved(self)
    local version = g3d.aoOccluderVersion or 0
    if self.occluderVersion == version then
        return false
    end

    self.occluderVersion = version
    self.occluderBatchValid = false
    return true
end


--- Runs hemisphere sampling and packs occlusion, normal, and view depth into one buffer.
function SSAOClass.renderAO(self)
    local shader = self.aoShader
    local biasAdjustment = self.biasAdjustment
    biasAdjustment[1],biasAdjustment[2] = self.biasOffset,self.biasMultiplier

    lg.setCanvas(self.aoCanvas)
    lg.clear(0, 0, 0, 0)

    lg.setBlendMode("replace", "premultiplied")
    lg.setDepthMode()
    lg.setColor(1, 1, 1, 1)
    lg.setShader(shader)
        shader:send("projectionMatrix", g3d.camera.projectionMatrix)
        shader:send("biasAdjustment", biasAdjustment)
        shader:send("radius", self.aoRadius)
        shader:send("distanceFalloff", self.distanceFalloff)
        shader:send("frame", self.frame)

        lg.draw(self.quad, 0, 0, 0, self.width, self.height)
    lg.setShader()
end


--- Returns the temporal blend factor for the current frame.
function SSAOClass.getAccumulationAlpha(self)
    local alpha = 1 / (self.frame + 1)

    if self.temporalPersistence > 0 and self.cameraMoved then
        alpha = min(alpha, 1 - self.temporalPersistence)
    end

    return alpha
end


--- Denoises AO and writes the final pass directly into the temporal history buffer.
function SSAOClass.renderBlur(self)
    local shader = self.blurShader
    local source = self.aoCanvas
    local target = self.blurCanvas
    local iterations = max(0, floor(self.denoiseIterations))

    if iterations == 0 then
        self.blurredCanvas = source
        self:renderAccumulation()
        return
    end

    lg.setDepthMode()
    lg.setColor(1, 1, 1, 1)
    local projectionScale = self.projectionScale
    projectionScale[1] = 1 / g3d.camera.projectionMatrix[1]
    projectionScale[2] = 1 / g3d.camera.projectionMatrix[6]

    local sampleScale = self.sampleScale
    sampleScale[1] = self.denoiseRadius / self.width
    sampleScale[2] = self.denoiseRadius / self.height

    lg.setShader(shader)
        shader:send("projectionScale", projectionScale)
        shader:send("sampleScale", sampleScale)
        shader:send("inverseDistance", 1 / max(
            self.aoRadius * self.distanceFalloff * .2, .00001))

        for i = 0, iterations - 1 do
            local finalPass = i == iterations - 1

            if finalPass then
                target = self.historyCanvas
                lg.setBlendMode("alpha", "alphamultiply")
                shader:send("accumulationAlpha", self:getAccumulationAlpha())
            else
                lg.setBlendMode("replace", "premultiplied")
                shader:send("accumulationAlpha", -1)
            end

            lg.setCanvas(target)
            if finalPass and not self.historyValid then
                lg.clear(1, 1, 1, 1)
            end

            shader:send("aoTex", source)
            shader:send("index", i % 4)
            lg.draw(self.quad, 0, 0, 0, self.width, self.height)

            source,target = target,source
        end
    lg.setShader()

    self.blurredCanvas = self.historyCanvas
    self.historyValid = true
end


--- Blends the current occlusion into the temporal history buffer without denoising.
function SSAOClass.renderAccumulation(self)
    lg.setBlendMode("alpha", "alphamultiply")
    lg.setDepthMode()
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas(self.historyCanvas)

    if not self.historyValid then
        lg.clear(1, 1, 1, 1)
    end

    lg.setShader(self.accumulateShader)
        self.accumulateShader:send("aoTex", self.blurredCanvas)
        self.accumulateShader:send("alpha", self:getAccumulationAlpha())
        lg.draw(self.quad, 0, 0, 0, self.width, self.height)
    lg.setShader()

    self.blurredCanvas = self.historyCanvas
    self.historyValid = true
end


--- Runs the full AO chain and restores the graphics state afterwards.
function SSAOClass.render(self)
    local previousCanvas = lg.getCanvas()
    local previousShader = lg.getShader()
    local previousBlendMode,previousAlphaMode = lg.getBlendMode()
    local previousDepthMode,previousDepthWrite = lg.getDepthMode()
    local previousCullMode = lg.getMeshCullMode()
    local r,g,b,a = lg.getColor()

    lg.push()
        lg.origin()

        if not self.positionValid then
            self:renderPosition()
            self.positionValid = true
        end

        self:renderAO()
        self:renderBlur()

        lg.setShader(previousShader)
        lg.setBlendMode(previousBlendMode, previousAlphaMode)
        lg.setDepthMode(previousDepthMode, previousDepthWrite)
        lg.setMeshCullMode(previousCullMode)
        lg.setColor(r, g, b, a)

        if previousCanvas then
            lg.setCanvas(previousCanvas)
        else
            lg.setCanvas()
        end

    lg.pop()
end


--- Tracks camera movement so the position buffer and the history can be reused.
function SSAOClass.trackCamera(self)
    local camera = g3d.camera
    self.cameraMoved = matrixChanged(camera.viewMatrix, self.lastViewMatrix)
        or matrixChanged(camera.projectionMatrix, self.lastProjectionMatrix)

    if self.cameraMoved then
        copyMatrix(camera.viewMatrix, self.lastViewMatrix)
        copyMatrix(camera.projectionMatrix, self.lastProjectionMatrix)
        self.positionValid = false
        self.frame = 0
    elseif self.accumulate then
        -- capped so the golden-ratio jitter stays precise in float math
        self.frame = min(self.frame + 1, 512)
    end
end


--- Per-frame AO update: runs at most once between presentation frames.
function SSAOClass.update_and_draw(self)
    if not SSAO_enabled or not self.enabled then return end
    if not (g3d and Screen and World and World.model) then return end

    local renderFrame = Tick.frame

    if self.levelName ~= World.levelName then
        self.levelName = World.levelName
        self:invalidate()
    end

    if self.lastRenderFrame == renderFrame then
        return
    end

    self:applyConfig()
    self:checkBuffers()
    self:trackCamera()

    -- a moving door/wall/props changes the occluder geometry, so the prepass has to run again
    if self:occludersMoved() then
        self.positionValid = false
        self.frame = 0
    end

    self:render()
    self.lastRenderFrame = renderFrame
end


--- Returns true when SSAO has a valid history buffer ready for compositing.
function SSAOClass.isCompositeActive(self)
    return SSAO_enabled and self.enabled and self.historyValid and self.blurredCanvas ~= nil
end


--- Composites screen-space ambient occlusion onto an image with the standalone SSAO shader.
function SSAOClass.drawComposite(self, source)
    if not self:isCompositeActive() or not source then
        return false
    end

    local previousShader = lg.getShader()
    local shader = self.compositeShader

    lg.setShader(shader)
        shader:send("aoTex", self.historyCanvas)
        shader:send("aoIntensity", self.intensity)
        shader:send("aoColor", self.color)
        shader:send("aoColorMultiply", self.colorMultiply and 1 or 0)
        lg.draw(source, 0,0)
    lg.setShader(previousShader)

    return true
end


--- Initializes the SSAO singleton and its GPU resources.
function file:init()
    SSAO = SSAOClass:new()
end


--- Runs the AO chain once per frame, before the scene is rendered.
function file:update()
    -- handled before the early-out below, so presets can be switched while AO is off
    if DEBUG then
        SSAO:handle_preset_input()
    end
    SSAO:update_and_draw()
end


return file
