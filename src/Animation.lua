-- Sprite-sheet animations mapped to g3d quad models (one model per frame).
local file = {priority = 0}

Animation = {list = {}}

-- Model cache: key = image userdata, value = {models, frames, frameWidth}
local modelCache = {}


--- Builds a g3d quad model for each animation frame using per-frame UV slices.
local function buildModels(img, frames, frameWidth)
    local models = {}

    for i = 1, frames do
        local u = (i - 1) * frameWidth
        local nu = i * frameWidth

        local verts = {
            {-.5, .5, 0, u,1},
            {.5, .5, 0, nu,1},
            {.5, -.5, 0, nu,0},
            {-.5, -.5, 0, u,0},
            {-.5, .5, 0, u,1},
            {.5, -.5, 0, nu,0}
        }

        models[i] = g3d.newModel(verts, img)
    end

    return models
end


--- Creates an animation from a horizontal sprite sheet; total frames = image width / height.
function Animation:new(img, playTime)
    local inst = Class:init(Animation)

    if type(img) == "string" then
        if DEBUG then print_log("Loading animation: " .. img) end
        inst.img = lg.newImage(img)
    else
        inst.img = img
    end

    inst.playTime = playTime or 1
    inst.timer = 0
    inst.looping = true

    inst.frames = inst.img:getWidth() / inst.img:getHeight()
    inst.frameWidth = 1 / inst.frames

    -- Reuse cached models for identical sprite sheets
    local cacheKey = inst.img
    if modelCache[cacheKey] then
        inst.models = modelCache[cacheKey].models
        inst.frames = modelCache[cacheKey].frames
        inst.frameWidth = modelCache[cacheKey].frameWidth
    else
        inst.models = buildModels(inst.img, inst.frames, inst.frameWidth)
        modelCache[cacheKey] = {
            models = inst.models,
            frames = inst.frames,
            frameWidth = inst.frameWidth
        }
    end

    inst.model = inst.models[1]

    return inst
end


--- Sets whether the animation restarts after reaching the last frame.
function Animation.setLooping(self, looping)
    self.looping = looping
end


--- Advances the timer and updates self.model to the correct frame.
function Animation.play(self)
    self.timer = (self.timer + hdt)

    if self.looping then
        self.timer = self.timer % self.playTime
    end

    self.timer = min(self.playTime - .000001, self.timer)

    local index = floor(self.timer / self.playTime * self.frames) + 1

    self.model = self.models[index]
end


return file
