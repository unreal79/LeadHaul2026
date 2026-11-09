-- Moving projectiles (rockets, etc.) with homing, collision detection, and on-hit explosion.
local file = {priority = 0}

Projectile = {list = {}}


--- Creates a projectile from an object definition with direction vector and sprite.
function Projectile:new(object, x,y,z, xDir,yDir,zDir, owner)
    local inst = Class:init(Projectile, Entity, {x,y,z})

    inst.dir = {x = xDir, y = yDir, z = zDir}
    inst.object = object
    inst.owner = owner

    for key, value in pairs(object) do
        if type(value) ~= "function" then
            inst[key] = value
        end
    end

    inst.object.init(inst)

    inst.collisionBox = CollisionBox:new(x,y,z, inst.size,inst.size,inst.size)
    inst.collisionBox:setParent(inst)

    inst.scale = inst.scale or 1

    inst.sprite = Sprite:new(inst.anim.img, x,y,z, inst.scale, true)
    inst.sprite:setParent(inst)

    -- light color: object definition may override; friendly = player (yellow-white), enemy = orange-red
    if not inst.lightColor then
        inst.lightColor = inst.friendly and {0.80, 0.75, 0.40} or {0.8, 0.20, 0.10}
    end
    inst.lightRadius = inst.lightRadius or 3.5

    table.insert(Projectile.list, inst)

    return inst
end


--- Advances the projectile animation and applies the current frame to the sprite.
function Projectile.updateAnim(self)
    self.anim:play()
    self.sprite:applyAnimation(self.anim)
end


--- Moves the projectile along its direction vector each frame.
function Projectile.moveForward(self)
    self:move(
        self.dir.x * self.speed * hdt,
        self.dir.y * self.speed * hdt,
        self.dir.z * self.speed * hdt
    )
end


--- Steers the projectile horizontally toward the player if homing speed is set.
function Projectile.homeIn(self)
    if self.homeSpeed then
        local dir = math.angle(0,0, self.dir.x, self.dir.z)
        local playerDir = math.angle(self.x,self.z, Player.x,Player.z)

        local diffAng = dir - playerDir
        if diffAng > math.pi then diffAng = diffAng - math.pi * 2 end
        if diffAng < -math.pi then diffAng = diffAng + math.pi * 2 end

        local dirChange = -diffAng * self.homeSpeed

        dir = dir + dirChange * hdt

        self.dir.x = cos(dir)
        self.dir.z = sin(dir)
    end
end


--- Triggers a hit when the projectile enters an occluded world cell.
function Projectile.collideWithWorld(self)
    if World:isOccluded(self.x,self.z) then
        self:hit()
    end
end


--- Triggers a hit when the projectile leaves the playable vertical bounds.
function Projectile.collideWithFloorAndCeiling(self)
    if self.y + self.collisionBox.h > 0 or
    self.y - self.collisionBox.h < -1 then
        self:hit()
    end
end


--- Checks all collision boxes, deals damage to the appropriate faction.
function Projectile.collideWithBoxes(self)
    if self.isDestroyed then return end

    for i, box in pairs(CollisionBox.list) do
        if box ~= self.collisionBox and self.collisionBox:collides(box) then
            local parent = box.parent

            if parent and parent.isPlayer then
                if not self.friendly then
                    self:hit()
                    Player:damage(self.damage)
                end
            elseif parent and parent.isEnemy then
                if self.friendly or parent ~= self.owner then
                    self:hit()
                    parent:damage(self.damage)
                end
            elseif not parent and box.collisionFilter == "world" and not box.ignoreProjectiles then
                self:hit()
            end

            if self.isDestroyed then return end
        end
    end
end


--- Runs per-frame animation, movement, and collision checks.
function Projectile.update(self)
    self:updateAnim()
    self:moveForward()
    self:homeIn()

    self:collideWithWorld()
    self:collideWithFloorAndCeiling()
    self:collideWithBoxes()
end


--- Optionally creates an explosion then destroys the projectile; only the first hit counts.
function Projectile.hit(self)
    if self.isDestroyed then return end
    self.isDestroyed = true

    if self.explosion then
        Explosion:new(self.x,self.y,self.z, self.explosion.radius,self.explosion.damage)
    end

    self:destroy()
end


--- Removes the projectile and its sprite from the world.
function Projectile.destroy(self)
    Entity.destroy(self)

    self.sprite:destroy()

    removeFromTable(Projectile.list, self)
end


return file
