-- Moving projectiles (rockets, etc.) with homing, collision detection, and on-hit explosion.
local file = {priority = 0}

Projectile = {list = {}}

local VERTICAL_SPREAD = -rad(4) -- Maximum vertical spread for enemy projectiles.
local PARTICLE_SCALE = 0.75


--- Creates a projectile from an object definition with direction vector and sprite.
function Projectile:new(object, x,y,z, xDir,yDir,zDir, owner)
    local inst = Class:init(Projectile, Entity, {x,y,z})

    if owner and owner.isEnemy then
        local pitch = random() * VERTICAL_SPREAD
        local horizontalLength = math.sqrt(xDir * xDir + zDir * zDir)

        if horizontalLength > 0 then
            local horizontalScale = cos(pitch)
            xDir = xDir / horizontalLength * horizontalScale
            yDir = sin(pitch)
            zDir = zDir / horizontalLength * horizontalScale
        end
    end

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


--- Moves the projectile and keeps its previous point for surface intersections.
function Projectile.moveForward(self)
    self.previousX,self.previousY,self.previousZ = self.x,self.y,self.z

    self:move(
        self.dir.x * self.speed * hdt,
        self.dir.y * self.speed * hdt,
        self.dir.z * self.speed * hdt
    )
end


--- Adds a permanent mark at the world surface crossed during the last movement step.
function Projectile.addWorldDecal(self, verticalNormalY)
    if verticalNormalY then
        local surfaceY = verticalNormalY < 0 and 0 or -1
        local centerY = surfaceY + verticalNormalY * self.collisionBox.h
        local deltaY = self.y - self.previousY
        local time = deltaY == 0 and 0 or (centerY - self.previousY) / deltaY
        time = max(0, min(1, time))

        local hitX = self.previousX + (self.x - self.previousX) * time
        local hitZ = self.previousZ + (self.z - self.previousZ) * time
        local source = self.owner or (self.friendly and Player or nil)
        BulletHoleDecals:add(
            hitX,surfaceY,hitZ,
            0,verticalNormalY,0,
            self.size * PARTICLE_SCALE,
            source
        )
        return
    end

    local hitX,hitY,hitZ, nx,ny,nz = Collision.worldSurfaceHit(
        self.previousX,self.previousY,self.previousZ,
        self.x,self.y,self.z
    )

    if hitX then
        local source = self.owner or (self.friendly and Player or nil)
        BulletHoleDecals:add(
            hitX,hitY,hitZ,
            nx,ny,nz,
            self.size * PARTICLE_SCALE,
            source
        )
    end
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


--- Triggers a hit and adds a decal when the projectile enters a wall cell.
function Projectile.collideWithWorld(self)
    if self.isDestroyed then return end

    if World:isOccluded(self.x,self.z) then
        self:addWorldDecal()
        self:hit()
    end
end


--- Triggers a hit and adds a decal when the projectile leaves the vertical room bounds.
function Projectile.collideWithFloorAndCeiling(self)
    if self.isDestroyed then return end

    if self.y + self.collisionBox.h > 0 then
        self:addWorldDecal(-1)
        self:hit()
    elseif self.y - self.collisionBox.h < -1 then
        self:addWorldDecal(1)
        self:hit()
    end
end


--- Checks nearby collision boxes, then deals damage to the appropriate faction.
function Projectile.collideWithBoxes(self)
    if self.isDestroyed then return end

    local potential = self.collisionBox:queryPotential()
    for i = 1, #potential do
        local box = potential[i]

        if self.collisionBox:collides(box) then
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
