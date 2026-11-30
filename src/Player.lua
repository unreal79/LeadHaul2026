-- PlayerClass character: movement, camera, firing, melee, weapon switching, and damage.
local file = {priority = 0}

Player = {}

local footstepSound = la.newSource("assets/audio/footstep.wav", "static")
local playerDamageSounds = {
    la.newSource("assets/audio/playerdamage1.wav", "static"),
    la.newSource("assets/audio/playerdamage2.wav", "static"),
    la.newSource("assets/audio/playerdamage3.wav", "static"),
    la.newSource("assets/audio/playerdamage4.wav", "static"),
    la.newSource("assets/audio/playerdamage5.wav", "static"),
    la.newSource("assets/audio/playerdamage6.wav", "static"),
}
local meleeSound = la.newSource("assets/audio/melee.wav", "static")
local deathSound = la.newSource("assets/audio/playerdeath.wav", "static")
local visibilityPointOffsets = {{0,0}, {1,0}, {-1,0}, {0,1}, {0,-1}}


--- Creates the PlayerClass pawn with stats, weapons, ammo, camera, and audio settings.
function Player:new()
    local inst = Class:init(Player, Pawn, {3,0,3})

    -- 16-sided footprint: chamfered corners slide along walls instead of snagging on them
    inst.collisionBox:setPolygon(16)

    inst.cam = {
        eyeLevel = .495,
        height = .5,
        dir = 0,
        pitch = 0,
        tilt = 0,
        fov = rad(90)
    }
    inst.lightColor = {0.5, 0.4, 0.3}
    inst.lightRadius = 1.5

    inst.health = 100
    inst.maxHealth = 100
    inst.armor = 0
    inst.maxArmor = 100
    inst.armorMult = .33 -- Damage reduction multiplier for armor
    inst.weapon = weapon_pistol

    inst.isPlayer = true
    inst.friction = 10
    inst.acceleration = 15 + inst.friction
    inst.maxSpeed = 3.5
    inst.velocity = {x = 0, y = 0, z = 0}
    inst.gravity = 5

    inst.stepTimer = 0
    inst.stepTimerMax = .25
    inst.stepSound = Sound:new(footstepSound, .14)
    inst.stepSound:setRelative(true)

    inst.hitSounds = {}
    for i, snd in ipairs(playerDamageSounds) do
        inst.hitSounds[i] = Sound:new(snd, 1)
        inst.hitSounds[i]:setRelative(true)
    end

    inst.deathSound = Sound:new(deathSound, 1)
    inst.deathSound:setRelative(true)

    inst.attackTimer = 0
    inst.chargeTimer = 0
    inst.switchWeaponTimer = 0
    inst.switchWeaponTimerMax = .5
    inst.nextWeapon = inst.weapon
    inst.weaponIndex = 1

    inst.isDying = false
    inst.deathTimer = 0
    inst.deathDuration = .666
    inst.deathStartHeight = inst.cam.height
    inst.deathStartPitch = inst.cam.pitch
    inst.deathStartDir = inst.cam.dir
    inst.deathDriftAmplitude = 0
    inst.deathDriftPhase = 0
    inst.deathTiltAmplitude = 0
    inst.deathTiltPhase = 0
    inst.deathTiltSign = 1

    inst.meleeTimer = 0
    inst.meleeTimerMax = 1
    inst.meleeTime = .4
    inst.meleeDir = 0
    inst.meleeSpeed = 0
    inst.meleeSpeedMax = 3.5
    inst.meleeDeacceleration = 8
    inst.meleeRange = .5
    inst.meleeDamage = 10
    inst.meleeJump = -.7
    inst.meleeGolden = false
    inst.meleeGoldenDamage = 80
    inst.meleeGoldenTime = .55
    inst.meleeSound = Sound:new(meleeSound, 1)
    inst.meleeSound:setRelative(true)

    inst.ammo = {
        {name = "bullets", count = 300, maxCount = 300},
        {name = "shells", count = 50, maxCount = 50},
        {name = "energy", count = 300, maxCount = 300},
        {name = "explosives", count = 30, maxCount = 30}
    }

    inst.weapons = {
        "Pistol",
    }

    inst.keys = {}

    return inst
end


--- Returns the number of collision-body points used for visibility checks.
function Player.getVisibilityPointCount(self)
    return #visibilityPointOffsets
end


--- Returns the collision-body center or one of its four perimeter visibility points.
function Player.getVisibilityPoint(self, index)
    local offset = visibilityPointOffsets[index]
    local box = self.collisionBox

    return box.x + offset[1] * box.w,
        box.y,
        box.z + offset[2] * box.l
end


--- Returns the matching key string if the PlayerClass holds it, otherwise false.
function Player.hasKey(self, key)
    for i, k in pairs(self.keys) do
        if k == key then
            return k
        end
    end

    return false
end


--- Adds a key color to the PlayerClass's key ring.
function Player.pickupKey(self, key)
    table.insert(self.keys, key)
end


--- Enables or disables the golden melee upgrade and swaps the PlayerClass's ViewModel melee model.
function Player.setGoldenMelee(self, golden)
    self.meleeGolden = golden

    if golden then
        ViewModel.meleeModel = mod_goldenMelee
    else
        ViewModel.meleeModel = mod_melee
    end
end


--- Resets the camera and movement state after a death animation.
function Player.resetDeath(self)
    self.isDying = false
    self.deathTimer = 0
    self.cam.dir = self.deathStartDir or self.cam.dir
    self.cam.height = self.cam.eyeLevel
    self.cam.pitch = 0
    self.cam.tilt = 0
    self.velocity.x = 0
    self.velocity.y = 0
    self.velocity.z = 0
    g3d.camera.up = {0,-1,0}
end


--- Resets the PlayerClass's health, armor, weapons, ammo, and keys to their initial values.
function Player.setToStartState(self)
    self:resetDeath()
    self.health = self.maxHealth
    self.armor = 0
    self:setGoldenMelee(false)

    self.weapons = {"Pistol"}
    self.keys = {}

    self.ammo[1].count = 100
    self.ammo[2].count = 0
    self.ammo[3].count = 0
    self.ammo[4].count = 0

    self.weapon = weapon_pistol
    self.nextWeapon = self.weapon
    self.weaponIndex = self.weapon.index
    self.switchWeaponTimer = 0
    self.attackTimer = self.weapon.attackTimerMax
    self.chargeTimer = 0
end


--- Updates the g3d camera up vector from the current PlayerClass orientation and tilt.
function Player.updateCameraUp(self)
    local tilt = self.cam.tilt + Juice:getRotation() + .00001
    tilt = tilt * sin(self.cam.pitch + rad(90))

    g3d.camera.up = {cos(self.cam.dir) * tilt, -sin(self.cam.pitch + rad(90)) / abs(tilt),
        -sin(self.cam.dir) * tilt}
end


--- Applies mouse delta to camera yaw and pitch; updates the g3d camera up vector.
function Player.look(self)
    -- capture the mouse
    lm.setRelativeMode(true)

    local dx,dy = Controller:getCameraDirDelta()

    self.cam.dir = self.cam.dir + dx
    self.cam.pitch = max(min(self.cam.pitch - dy, math.pi * .499), math.pi * -.499)

    self:updateCameraUp()
end


--- Starts the timed camera collapse when the PlayerClass dies.
function Player.startDeath(self)
    self.isDying = true
    self.deathTimer = 0
    self.deathStartHeight = self.cam.height
    self.deathStartPitch = self.cam.pitch
    self.deathStartDir = self.cam.dir
    self.deathDriftAmplitude = rad(3 + random() * 5)
    self.deathDriftPhase = random() * pi * 2
    self.deathTiltAmplitude = rad(4 + random() * 5)
    self.deathTiltPhase = random() * pi * 2
    self.deathTiltSign = rsign()
    self.cam.tilt = 0
    self.velocity.x = 0
    self.velocity.y = 0
    self.velocity.z = 0

    self.deathSound:play()

    if self.weapon.chargeSound then
        self.weapon.chargeSound:stop()
    end
end


--- Lowers the camera to the floor and smoothly turns it toward the ceiling.
function Player.updateDeath(self)
    self.deathTimer = min(self.deathDuration, self.deathTimer + hdt)

    local progress = self.deathTimer / self.deathDuration
    local easedProgress = progress * progress * (3 - 2 * progress)

    self.cam.height = lerp(self.deathStartHeight, .15, easedProgress)
    self.cam.pitch = lerp(self.deathStartPitch, math.pi * .499, easedProgress)

    local driftEnvelope = sin(progress * pi)
    local drift = sin(progress * pi * 2 * 1.35 + self.deathDriftPhase) *
        self.deathDriftAmplitude * driftEnvelope
    self.cam.dir = self.deathStartDir + drift

    local tiltSway = sin(progress * pi * 2 * 1.15 + self.deathTiltPhase) *
        self.deathTiltAmplitude * (1 - progress * .25)
    local finalTilt = self.deathTiltSign * self.deathTiltAmplitude * .35
    self.cam.tilt = lerp(0, tiltSway + finalTilt, easedProgress)

    self:updateCameraUp()
    self:parentCamera()

    if self.deathTimer == self.deathDuration then
        Game.state = "gameover"
    end
end


--- Applies movement key input to PlayerClass velocity and plays footstep sounds.
function Player.walk(self)
    local dir = Controller:getMoveDir()

    if dir and self.meleeTimer == 1 then
        local x = cos(dir + self.cam.dir) * self.acceleration * hdt
        local z = sin(dir + self.cam.dir + math.pi) * self.acceleration * hdt

        self.velocity.x = self.velocity.x + x
        self.velocity.z = self.velocity.z + z
    end

    local speed = min(self.maxSpeed, max(0, math.dist(self.velocity.x,self.velocity.z, 0,0) -
        self.friction * hdt))
    local direction = math.angle(0,0, self.velocity.x,self.velocity.z)

    self.velocity.x = cos(direction) * speed
    self.velocity.z = sin(direction) * speed

    self:move(self.velocity.x * hdt, 0, self.velocity.z * hdt)

    self.collisionBox:setPos(self.x,self.y,self.z)

    self.stepTimer = self.stepTimer + speed / self.maxSpeed * hdt
    if self.stepTimer > self.stepTimerMax then
        self.stepTimer = self.stepTimer - self.stepTimerMax

        self.stepSound:setPitch(1 + random() * rsign() * .1)
        self.stepSound:play()
    end
end


--- Animates the camera height and tilt based on the PlayerClass's movement speed.
function Player.viewBob(self)
    -- TODO: add to settings
    local speed = math.dist(0,0, self.velocity.x,self.velocity.z) / self.maxSpeed
    local bobFrequency = 1 / self.stepTimerMax * 2
    local bobFactor = .025
    local tiltFactor = .07
    local bob = sin(time * bobFrequency) * speed

    self.cam.height = self.cam.eyeLevel + abs(bob) * bobFactor * speed
    self.cam.tilt = bob * tiltFactor
end


--- Applies gravity each frame and clamps the PlayerClass to the floor plane.
function Player.fall(self)
    self.velocity.y = self.velocity.y + self.gravity * hdt

    self:move(0, self.velocity.y * hdt, 0)

    if self.y > 0 then
        self:setPos(self.x,0,self.z)
        self.collisionBox:setPos(self.x, 0, self.z)
        self.velocity.y = 0
    end
end


--- Positions the g3d camera and Love2D audio listener at the PlayerClass's eye level.
function Player.parentCamera(self)
    local x,y,z = self.x,self.y - self.cam.height,self.z
    local jx,jy,jz = Juice:getOffset()
    x = x + jx
    y = y + jy
    z = z + jz

    g3d.camera.lookInDirection(x,y,z, self.cam.dir,self.cam.pitch)
    g3d.camera.fov = self.cam.fov * Juice:getScale()

    la.setPosition(x,y,z)

    local vx,vy,vz = g3d.camera.getLookVector()
    g3d.camera.lookInDirection(nil,nil,nil, self.cam.dir,self.cam.pitch + rad(90))
    local uvx,uvy,uvz = g3d.camera.getLookVector()
    g3d.camera.lookInDirection(nil,nil,nil, self.cam.dir,self.cam.pitch)

    la.setOrientation(vx,vy,vz, uvx,uvy,uvz)

    g3d.camera.updateProjectionMatrix()
end


--- Handles weapon charging, firing, hitscan/projectile logic, and hit particle effects.
function Player.fire(self)
    local particleOffset = .15

    self.attackTimer = min(self.weapon.attackTimerMax, self.attackTimer + hdt)

    if Controller:isFiring() and self.attackTimer == self.weapon.attackTimerMax and
            self.switchWeaponTimer == 0 and self.meleeTimer == self.meleeTimerMax and
            self.ammo[self.weapon.ammoIndex].count >= self.weapon.ammoCost then
        self.chargeTimer = min(self.weapon.chargeTime, self.chargeTimer + hdt)
    else
        self.chargeTimer = max(0, self.chargeTimer - hdt)
        if self.ammo[self.weapon.ammoIndex].count < self.weapon.ammoCost then -- not enough ammo
            self:switchWeapon(math.max(1, self.weapon.index - 1))
        end
    end

    if self.weapon.chargeSound then
        if self.chargeTimer > 0 then
            self.weapon.chargeSound.source:setRelative(true)
            self.weapon.chargeSound:setPos(0,0,1)
            self.weapon.chargeSound:start()
        else
            self.weapon.chargeSound:stop()
        end

        self.weapon.chargeSound:setVolume((self.chargeTimer / self.weapon.chargeTime) ^ .5)
        self.weapon.chargeSound:setPitch(1 + (self.chargeTimer / self.weapon.chargeTime * .4))
    end

    if Controller:isFiring() and    -- fire
        self.attackTimer == self.weapon.attackTimerMax and
        self.switchWeaponTimer == 0 and
        self.meleeTimer == self.meleeTimerMax and
        self.ammo[self.weapon.ammoIndex].count >= self.weapon.ammoCost and
        self.chargeTimer == self.weapon.chargeTime then

        self.ammo[self.weapon.ammoIndex].count = self.ammo[self.weapon.ammoIndex].count -
            self.weapon.ammoCost
        self.chargeTimer = 0

        self.weapon.sound.source:setRelative(true)
        self.weapon.sound:setPos(0,0,1)
        self.weapon.sound:setPitch(1 - random() * rsign() * .065)
        self.weapon.sound:play()

        local shotCount = self.weapon.shotCount
        local i = 0
        while i < shotCount do
            i = i + 1

            self.attackTimer = 0

            local step = .1
            local dist = 20

            -- get aim vectors with random offset
            local dirOffset = self.weapon.aimOffset
            local pitchOffset = self.weapon.aimOffset
            while math.dist(dirOffset,pitchOffset, 0,0) > self.weapon.aimOffset do
                dirOffset = self.weapon.aimOffset * random() * rsign()
                pitchOffset = self.weapon.aimOffset * random() * rsign()
            end
            g3d.camera.lookInDirection(nil,nil,nil, self.cam.dir + dirOffset, self.cam.pitch + pitchOffset)

            local vx,vy,vz = g3d.camera.getLookVector()
            g3d.camera.lookInDirection(nil,nil,nil, self.cam.dir, self.cam.pitch)


            local startX,startY,startZ = self.x,self.y - self.cam.height,self.z

            local endX = vx * dist + startX
            local endY = vy * dist + startY
            local endZ = vz * dist + startZ

            if i == 1 and self.weapon.onShot then
                self.weapon:onShot(startX,startY,startZ, vx,vy,vz, step)
            end

            if self.weapon.projectile then    -- projectile
                local projectileOffset = .3

                Projectile:new(self.weapon.projectile,
                    startX + vx * projectileOffset,
                    startY + vy * projectileOffset,
                    startZ + vz * projectileOffset,
                    vx,vy,vz
                )
            else    -- hit scan
                -- fire rays
                local wx,wy,wz, wnx,wny,wnz = Collision.worldRay(
                    startX,startY,startZ,
                    endX,endY,endZ,
                    step
                )
                local enemy, ex,ey,ez = Collision.entityRay(startX,startY,startZ, endX,endY,endZ,
                    step, Enemy.list)
                local door, dx,dy,dz = Collision.entityRay(startX,startY,startZ, endX,endY,endZ,
                    step, Door.list)
                local glass, gx,gy,gz = Collision.entityRay(startX,startY,startZ, endX,endY,endZ,
                    step, Glass.list)
                local pushWall, px,py,pz = Collision.entityRay(startX,startY,startZ, endX,endY,endZ,
                    step, PushWall.list)

                local glassDist = math.dist3D(gx,gy,gz, startX,startY,startZ)
                local doorDist = math.dist3D(dx,dy,dz, startX,startY,startZ)
                local worldDist = math.dist3D(wx,wy,wz, startX,startY,startZ)
                local enemyDist = math.dist3D(ex,ey,ez, startX,startY,startZ)
                local pushDist = math.dist3D(px,py,pz, startX,startY,startZ)
                local minDist = min(enemyDist, worldDist, doorDist, glassDist, pushDist)

                -- hit
                if minDist == enemyDist and enemy then
                    enemy:damage(self.weapon.damage)

                    Particle:new(particle_enemyHit,
                        ex - vx * particleOffset,
                        ey - vy * particleOffset,
                        ez - vz * particleOffset
                    )

                    if self.weapon.penetrating then
                        enemy.collisionBox.skipOnShotThisFrame = true
                        shotCount = shotCount + 1
                    end
                end
                if minDist == worldDist and wnx then
                    BulletHoleDecals:add(wx,wy,wz, wnx,wny,wnz, self.weapon.damage / 50, self)
                    Particle:new(particle_wallHit,
                        wx - vx * particleOffset,
                        wy - vy * particleOffset,
                        wz - vz * particleOffset
                    )
                end
                if minDist == doorDist and door then
                    Particle:new(particle_wallHit,
                        dx - vx * particleOffset,
                        dy - vy * particleOffset,
                        dz - vz * particleOffset
                    )
                end
                if minDist == glassDist and glass then
                    Particle:new(particle_wallHit,
                        gx - vx * particleOffset,
                        gy - vy * particleOffset,
                        gz - vz * particleOffset
                    )
                end
                if minDist == pushDist and pushWall then
                    Particle:new(particle_wallHit,
                        px - vx * particleOffset,
                        py - vy * particleOffset,
                        pz - vz * particleOffset
                    )
                end
            end

        end
    end

end


--- Returns true when the player has a clear sight line to the enemy and it is not behind glass.
function Player.canSeeEnemy(self, enemy)
    local step = .15
    local wx,wy,wz = Collision.worldRay(self.x,self.y,self.z, enemy.x,enemy.y,enemy.z, step)
    local door, dx,dy,dz = Collision.entityRay(self.x,self.y,self.z, enemy.x,enemy.y,enemy.z, step, Door.list)
    local glass, gx,gy,gz = Collision.entityRay(self.x,self.y,self.z, enemy.x,enemy.y,enemy.z, step, Glass.list)

    local enemyDist = self:dist(enemy)
    local worldDist = math.dist(wx,wz, self.x,self.z)
    local doorDist = door and math.dist(dx,dz, self.x,self.z) or 10^9
    local glassDist = glass and math.dist(gx,gz, self.x,self.z) or 10^9

    return enemyDist <= worldDist and enemyDist <= doorDist and enemyDist <= glassDist
end


--- Handles melee swing timer, enemy range check, and forward dash movement.
function Player.melee(self)
    local meleeTime = self.meleeGolden and self.meleeGoldenTime or self.meleeTime

    self.meleeTimer = min(self.meleeTimer + hdt / meleeTime, self.meleeTimerMax)

    if Controller:isMeleeing() and self.meleeTimer == self.meleeTimerMax then
        self.meleeDir = -self.cam.dir + rad(90)
        self.meleeTimer = 0
        self.meleeSpeed = self.meleeSpeedMax
        self.velocity.y = self.meleeJump

        self.meleeSound:play()

        for i, e in pairs(Enemy.list) do
            local vx,vy,vz = g3d.camera.getLookVector()
            vx = vx * self.meleeRange + self.x
            vy = vy * self.meleeRange - self.cam.height
            vz = vz * self.meleeRange + self.z

            if e.collisionBox:inBounds(vx,vy,vz) and self:canSeeEnemy(e) then
                e:damage(self.meleeGolden and self.meleeGoldenDamage or self.meleeDamage)
            end
        end
    end

    self.meleeSpeed = max(0, self.meleeSpeed - self.meleeDeacceleration * hdt)

    self:move(
        cos(self.meleeDir) * self.meleeSpeed * hdt,
        0,
        sin(self.meleeDir) * self.meleeSpeed * hdt
    )
end


--- Handles weapon switching by hotkey, scroll wheel, or direct index.
function Player.switchWeapon(self, index)
    local newWeapon = Controller:getSwappedWeapon(index)

    if newWeapon and newWeapon ~= self.weapon and self.switchWeaponTimer == 0 and
            self.attackTimer == self.weapon.attackTimerMax and contains(self.weapons, newWeapon.name) then
        self.switchWeaponTimer = 1
        self.nextWeapon = newWeapon
    end

    if self.switchWeaponTimer < .5 and self.nextWeapon ~= self.weapon then
        self.weapon = self.nextWeapon
        self.attackTimer = self.weapon.attackTimerMax
    end

    self.switchWeaponTimer = max(0, self.switchWeaponTimer - hdt / self.switchWeaponTimerMax)
end


--- Transitions the game to the paused state when the pause key is pressed.
function Player.pause(self)
    if Controller:toggledPause() then
        pauseMenuOpenedThisFrame = true
        Game.state = "paused"
        self:parentCamera()
        g3d.resetInterpolation()
    end
end


--- Runs all per-frame PlayerClass systems in order.
function Player.update(self)
    if self.isDying then
        self:updateDeath()
        return
    end

    self:walk()

    Pawn.update(self)

    self:fall()
    self:look()
    self:viewBob()
    self:parentCamera()
    self:fire()
    self:melee()
    self:switchWeapon()

    self:pause()
end


--- Applies damage (reduced by armor), triggers camera effects, and checks for death.
function Player.damage(self, damage)
    if self.isDying or self.health == 0 then
        return
    end

    if self.armor > 0 then
        self.armor = floor(max(0, self.armor - max(0, damage * self.armorMult)))

        damage = damage * (1 - self.armorMult)
    end

    self.health = max(0, self.health - max(0, damage))

    if self.health == 0 then
        self:startDeath()
    end

    local impactFactor = damage / 15
    Juice:shake(.03 * impactFactor)
    Juice:zoom(.95)
    Juice:tilt(.35 * impactFactor)
    Juice:freeze(1/60)

    local hitSound = self.hitSounds[math.random(#self.hitSounds)]
    hitSound:setPitch(1 + random() * .1)
    hitSound:play()
end


--- Initializes the PlayerClass singleton.
function file:init()
    Player = Player:new()
end


return file
