-- Manages the off-screen render canvas that the 3-D scene is drawn into each frame.
local file = {priority = -1}

Screen = {}


--- Creates the Screen singleton with the off-screen render canvas.
function Screen:new()
    local inst = Class:init(Screen)

    inst.baseWidth = base_res_x
    inst.baseHeight = base_res_y
    inst.width = base_res_x
    inst.height = base_res_y

    inst.canvas = lg.newCanvas(inst.width, inst.height)

    return inst
end


--- Resizes the canvas to the given fraction of 1920x1080.
function Screen.setResolutionScale(self, scale)
    local baseW,baseH = base_res_x, base_res_y
    self.width = baseW * scale
    self.height = baseH * scale

    self.canvas = lg.newCanvas(self.width, self.height)
end


--- Sets the off-screen canvas as the active Love2D render target.
function Screen.applySettings(self)
    -- Respect an already active render target (used by the full-screen post-process pipeline).
    -- If main.lua has already set begotten_canvas, we must not swap the draw target here.
    if lg.getCanvas() ~= nil then
        return
    end

    lg.setCanvas({self.canvas, depth = true})
    lg.clear(0,0,0,0)
end


--- Per-frame screen update hook.
function Screen.update(self)

end


--- Called each draw frame to activate the off-screen render canvas.
function Screen.draw(self)
    self:applySettings()
end


--- Initializes the Screen singleton.
function file:init()
    Screen = Screen:new()
end


--- Calls Screen:update every frame.
function file:update()
    Screen:update()
end


--- Calls Screen:draw every frame.
function file:draw()
    Screen:draw()
end


return file
