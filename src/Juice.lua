-- Camera juice effects: screen shake, tilt rotation, and zoom scale.
local file = {priority = 0}

Juice = {list = {}}


--- Creates the Juice singleton with all camera effect values zeroed.
function Juice:new()
    local juice = Class:init(Juice)

    juice.offset = {x = 0, y = 0, z = 0}
    juice.rot = 0
    juice.scale = 1

    juice.shakeAmount = 0
    juice.shakeDecrease = .4

    juice.rotAmount = 0
    juice.rotChange = 1

    juice.scaleChange = 1

    return juice
end


--- Returns the current shake offset as x, y, z.
function Juice.getOffset(self)
    return self.offset.x, self.offset.y, self.offset.z
end


--- Returns the current tilt rotation amount.
function Juice.getRotation(self)
    return self.rot
end


--- Returns the current zoom scale factor.
function Juice.getScale(self)
    return self.scale
end


--- Pauses execution for t seconds to create a freeze-frame effect.
function Juice.freeze(self, t)
    t = t or (1 / 30)
    love.timer.sleep(t)
end


--- Sets the magnitude of the next frame's positional screen shake.
function Juice.shake(self, amount)
    self.shakeAmount = amount or 0
end


--- Sets the camera tilt rotation amount.
function Juice.tilt(self, tilt)
    self.rotAmount = tilt or 0
end


--- Sets the camera zoom scale.
function Juice.zoom(self, zoom)
    self.scale = zoom or 1
end


--- Interpolates the zoom scale back toward 1 each frame.
function Juice.updateScale(self)
    if self.scale > 1 then
        self.scale = max(self.scale - self.scaleChange * hdt, 1)
    end
    if self.scale < 1 then
        self.scale = min(self.scale + self.scaleChange * hdt, 1)
    end
end


--- Decays the tilt amount and randomises its sign each frame.
function Juice.updateRotation(self)
    self.rotAmount = max(self.rotAmount - self.rotChange * hdt, 0)
    self.rot = math.random() * self.rotAmount * rsign()
end


--- Decays the shake magnitude and computes a new random offset direction.
function Juice.updateShake(self)
    self.shakeAmount = max(self.shakeAmount - self.shakeDecrease * hdt, 0)

    local dir = random() * pi * 2

    self.offset.x = cos(dir) * self.shakeAmount
    self.offset.y = random() * self.shakeAmount
    self.offset.z = sin(dir) * self.shakeAmount
end


--- Runs all per-frame juice effect updates.
function Juice.update(self)
    self:updateScale()
    self:updateRotation()
    self:updateShake()
end


--- Initializes the Juice singleton.
function file:init()
    Juice = Juice:new()
end


--- Calls Juice:update every frame.
function file:update()
    Juice:update()
end


return file
