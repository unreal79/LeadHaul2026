-- Sprite-sheet playback state with cached immutable g3d frame models and pooled particle state.
local file = {priority = 0}

Animation = {list = {}}

local imageCache = {}
local resourceCache = setmetatable({}, {__mode = "k"})
local playbackPools = setmetatable({}, {__mode = "k"})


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


--- Returns immutable frame-model resources shared by animations using the same image.
local function getResources(img)
    local resources = resourceCache[img]

    if not resources then
        local frames = img:getWidth() / img:getHeight()
        local frameWidth = 1 / frames

        resources = {
            frames = frames,
            frameWidth = frameWidth,
            models = buildModels(img, frames, frameWidth),
        }
        resourceCache[img] = resources
    end

    return resources
end


--- Creates an animation, reusing pooled playback state for an existing image when available.
function Animation:new(img, playTime)
    if type(img) == "string" then
        local path = img
        img = imageCache[path]

        if not img then
            if DEBUG then print_log("Loading animation: " .. path) end
            img = lg.newImage(path)
            imageCache[path] = img
        end
    end

    local pool = playbackPools[img]
    local inst = pool and table.remove(pool)
    inst = inst or Class:init(Animation)

    inst.img = img
    inst.playTime = playTime or 1 -- Total duration of the animation cycle.
    inst.timer = 0 -- Animation timer for tracking current frame.
    inst.looping = true
    inst.released = false

    local resources = getResources(inst.img)
    inst.frames = resources.frames
    inst.frameWidth = resources.frameWidth
    inst.models = resources.models
    inst.model = inst.models[1]

    return inst
end


--- Returns animation playback state to the image-specific pool.
function Animation.release(self)
    if self.released then
        return false
    end

    local pool = playbackPools[self.img]
    if not pool then
        pool = {}
        playbackPools[self.img] = pool
    end

    self.timer = 0
    self.model = self.models[1]
    self.released = true
    pool[#pool + 1] = self

    return true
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
