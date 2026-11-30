-- Static enemy corpse sprites with a squash-and-stretch spawn animation.
local file = {priority = 0}

Corpse = {list = {}}


--- Creates a corpse sprite at the given position with initial squash morph.
function Corpse:new(img, x,y,z, restoring)
    local inst = Class:init(Corpse, Entity, {x,y,z})

    inst.img = img

    inst.sprite = Sprite:new(inst.img, x,y,z)
    inst.sprite:setAOOccluder(true) -- the geometry lives on its sprite (for SSAO occlusion)

    inst.morph = .3 -- Initial squash morph value.
    inst.morphChange = 1 -- Rate at which the morph value changes each frame.

    table.insert(Corpse.list, inst)

    if not restoring and Enemy and Enemy.noticeActivity then
        Enemy.noticeActivity(x,y - .5,z, "corpse")
    end

    return inst
end


--- Animates the squash-and-stretch morph effect each frame.
function Corpse.updateHit(self)
    self.morph = math.max(0, self.morph - self.morphChange * hdt)

    self.sprite:setScale(
        1 + self.morph,
        1 - self.morph,
        1
    )

    self.sprite:setPos(
        self.x,
        self.y - .5 + self.morph * .5,
        self.z
    )
end


--- Runs per-frame corpse updates.
function Corpse.update(self)
    self:updateHit()
end


--- Removes the corpse and its sprite from the world.
function Corpse.destroy(self)
    Entity.destroy(self)

    self.sprite:destroy()

    removeFromTable(Corpse.list, self)
end


return file
