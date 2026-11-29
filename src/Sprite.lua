-- Billboard sprites that always face the camera, with animation and hit-flash support.
local file = {priority = .1}

Sprite = {list = {}, dir = 0, pitch = 0}

local verts = {
    {-.5, .5, 0, 0,1},
    {.5, .5, 0, 1,1},
    {.5, -.5, 0, 1,0},
    {-.5, -.5, 0, 0,0},
    {-.5, .5, 0, 0,1},
    {.5, -.5, 0, 1,0}
}

local img_error = lg.newImage("assets/error.png")


--- Creates a billboard sprite at the given position.
function Sprite:new(img, x,y,z, scale, center)
    local inst = Class:init(Sprite, Entity, {x, y, z})

    inst.img = img or img_error
    inst.hitTimer = 0

    inst.hidden = false

    inst.center = center or false
    inst.scaleX = scale or 1
    inst.scaleY = scale or 1
    inst.scaleZ = scale or 1

    if not inst.center then
        inst.y = inst.y - .5 * inst.scaleY
        inst.parentOffset.y = inst.parentOffset.y - .5 * inst.scaleY
    end

    local vx,vy,vz = g3d.camera.getLookVector()
    Sprite.dir = math.pi/2 - math.atan2(vz, vx)
    Sprite.pitch = tan(-vy)
    local pitch = inst.center and Sprite.pitch or 0

    inst.model = g3d.newModel(verts, inst.img, {inst.x, inst.y, inst.z},
            {0, Sprite.dir, pitch}, {inst.scaleX, inst.scaleY, inst.scaleZ})

    table.insert(Sprite.list, inst)

    return inst
end


--- Applies an animation's current-frame model to this sprite.
function Sprite.applyAnimation(self, anim)
    Sprite.applySpriteSheet(self, anim)
end


--- Swaps the underlying g3d model to the given sprite-sheet model.
function Sprite.applySpriteSheet(self, sheet)
    local previousModel = self.model
    local fillColor = previousModel.fillColor
    local outlineColor = previousModel.outlineColor

    self.img = sheet.img
    self.model = sheet.model
    if self.model ~= previousModel then
        self.model:copyInterpolationState(previousModel)
    end
    self.model:setTranslation(self.x, self.y, self.z)
    self.model:setScale(self.scaleX, self.scaleY, self.scaleZ)
    self:setDirection()

    self:setHit(self.hitTimer)

    self.model.fillColor = fillColor
    self.model.outlineColor = outlineColor
end


--- Sets the sprite scale on each axis independently.
function Sprite.setScale(self, sx, sy, sz)
    self.scaleX = sx
    self.scaleY = sy or sx
    self.scaleZ = sz or sx

    self.model:setScale(self.scaleX, self.scaleY, self.scaleZ)
end


--- Moves the sprite entity and updates the g3d model translation.
function Sprite.setPos(self, x, y, z)
    Entity.setPos(self, x, y, z)

    self.model:setTranslation(self.x, self.y, self.z)
end


--- Sets the hit-flash timer to the given value.
function Sprite.setHit(self, timer)
    self.hitTimer = timer
end


--- Marks this sprite as hidden so it is skipped during drawing.
function Sprite.hide(self)
    self.hidden = true
end


--- Marks this sprite as visible.
function Sprite.reveal(self)
    self.hidden = false
end


--- Rotates the sprite model to face the current camera direction.
function Sprite.setDirection(self)
    local dir = Sprite.dir
    local pitch = 0
    if self.center then
        pitch = Sprite.pitch
    end

    self.model:setRotation(0, dir, pitch)
end


--- Decays the hit-flash timer each frame.
function Sprite.updateHit(self)
    self.hitTimer = max(0, self.hitTimer - hdt)
end


--- Runs per-frame direction tracking and hit-flash decay.
function Sprite.update(self)
    self:setDirection()
    self:updateHit()
end


--- Removes the sprite from the global list.
function Sprite.destroy(self)
    Entity.destroy(self)

    removeFromTable(Sprite.list, self)
end


--- Loads the error placeholder texture.
function file:init()
end


function file:update()
    local vx,vy,vz = g3d.camera.getLookVector()
    Sprite.dir = math.pi/2 - math.atan2(vz, vx)
    Sprite.pitch = tan(-vy)

    for i, s in pairs(Sprite.list) do
        s:update()
    end
end


function file:draw()
    for i, s in pairs(Sprite.list) do
        if not s.hidden then
            s.model:draw()
        end
    end
end


return file
