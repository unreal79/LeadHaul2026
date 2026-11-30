-- Pickup items (weapons, health, keys) with proximity detection and hover animations.
local file = {priority = .1}

Pickup = {list = {}}


--- Creates a pickup from an object definition at the given tile position.
function Pickup:new(object, x,y,z)
    local inst = Class:init(Pickup, Entity, {x + .5,y,z + .5})

    inst.object = object

    inst.img = inst.object.img
    inst.pickupDist = .65

    for key, value in pairs(inst.object) do
        if type(value) ~= "function" then
            inst[key] = value
        end
    end

    inst.sprite = Sprite:new(inst.img, inst.x, inst.y, inst.z)
    inst.sprite:setParent(inst)
    inst.sprite.model.fillColor = {1,1,1, .05}
    inst.sprite:setAOOccluder(true) -- Solid surface: SSAO must see it, or the AO behind it shows through.
    inst.shadow = FlatShadow:new(
        inst,
        inst.shadowWidth or .8,
        inst.shadowDepth or .4,
        inst.shadowOpacity or .4
    )

    inst.object.init(inst)

    table.insert(Pickup.list, inst)

    return inst
end


--- Calls the object pickup handler when the player is close enough.
function Pickup.triggerPickup(self)
    local dist = math.dist(Player.x,Player.z, self.x,self.z)

    if dist < self.pickupDist then
        self.object.pickup(self)

        if self.sound and self.destroyed then
            self.sound:setRelative(true)
            self.sound:play()
        end
    end
end


--- Pulses the sprite fill-colour on key items to draw the player's attention.
function Pickup.keyItemFlash(self)
    if self.keyItem then
        local flashMult = .2

        local alpha = abs(sin(time * 1.5)) * flashMult

        self.sprite.model.fillColor = {1,1,1, alpha}
    end
end


--- Animates a vertical sinusoidal hover for magical items.
function Pickup.magicalHover(self)
    if self.magical then
        local height = .05
        self.y = sin(time * 1.75) * height - height
    end
end


--- Runs per-frame pickup logic: object update, proximity, flash, and hover.
function Pickup.update(self)
    if self.object.update then
        self.object.update(self)
    end

    self:triggerPickup()
    self:keyItemFlash()
    self:magicalHover()
end


--- Removes the pickup, its sprite, and its shadow from the world.
function Pickup.destroy(self)
    Entity.destroy(self)

    self.destroyed = true
    self.shadow:destroy()
    self.sprite:destroy()

    removeFromTable(Pickup.list, self)
end


return file
