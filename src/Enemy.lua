-- Base class for all enemies: AI states, hit reactions, and death effects.
local file = {priority = 0}

Enemy = {list = {}, killed = 0, totalCount = 0, killedBossTimer = 0}

local hitSound = la.newSource("assets/audio/hit.wav", "static")
local enemyDeathSound = la.newSource("assets/audio/enemydeath.wav", "static")


--- Creates an enemy from an object definition, loading sprites, sounds, and gib animations.
function Enemy:new(object, x,y,z)
    local inst = Class:init(Enemy, Pawn, {x,y,z, object.w,object.h})

    inst.object = object

    for key, value in pairs(object) do
        if type(value) ~= "function" then
            inst[key] = value
        end
    end

    inst.wakeState = inst.state -- The state the enemy will return to when waking up from idle.
    inst.state = "idle" -- Initial state of the enemy.

    inst.isEnemy = true
    inst.lastKnownX = nil -- Last known player X position
    inst.lastKnownZ = nil -- Last known player Z position
    inst.sprite = Sprite:new(nil, x,y,z)
    inst.sprite:setParent(inst)
    inst.sprite.model.fillColor = {1,1,1, 0}
    inst.sprite.model.outlineColor = {1,1,1, .05}

    inst.maxHealth = inst.health

    inst.hit = 0 -- Current hit effect intensity
    inst.hitDecrease = 1 -- Rate at which the hit effect diminishes
    inst.hitMax = .16 -- Maximum hit effect intensity
    inst.flashTime = .06 -- Duration of the flash effect after being hit
    inst.wakeDist = 12 -- Distance at which the enemy wakes up from idle
    inst.updateDist = 14 -- Distance at which the enemy updates its AI

    inst.runAnim = Animation:new(inst.object.runAnim, .75)
    inst.idleAnim = Animation:new(inst.object.idleAnim, 1)
    inst.fireAnim = Animation:new(inst.object.fireAnim, .35)
    inst.fireAnticipationAnim = Animation:new(inst.object.fireAnticipationAnim, 1)
    inst.corpse = Animation:new(inst.object.corpseAnim)

    inst.stepTimer = 0 -- Timer for tracking step sound intervals
    inst.stepTimerMax = inst.runAnim.playTime * .5 -- Maximum interval between step sounds
    inst.stepSound = sound_enemyStep:clone()
    inst.stepSound:setParent(inst)
    inst.stepSound:setPitch(.85)
    inst.stepSound:setAttenuationDistances(0, 10)

    inst.shotSound = sound_enemyShot:clone()
    inst.shotSound:setParent(inst)
    inst.shotSound:setAttenuationDistances(0, 10)

    inst.hitSound = sound_enemyHit:clone()
    inst.hitSound:setRelative(true)
    inst.deathSound = sound_enemyDeath

    inst.spottedSound = sound_enemySpot:clone()
    inst.spottedSound:setParent(inst)

    inst.gibs = {
        Animation:new(inst.object.gib1Anim, .1),
        Animation:new(inst.object.gib2Anim, .1),
        Animation:new(inst.object.gib3Anim, .1)
    }
    -- local gibNames = lf.getDirectoryItems(inst.object.filePath.."/gibs")
    -- for i, gn in pairs(gibNames) do
    --     inst.gibs[#inst.gibs + 1] = Animation:new(inst.object.filePath.."/gibs/"..gn, .1)
    -- end

    Enemy.totalCount = Enemy.totalCount + 1

    table.insert(Enemy.list, inst)

    return inst
end


--- Advances all four animation timers each frame.
function Enemy.updateAnimations(self)
    self.runAnim:play()
    self.idleAnim:play()
    self.fireAnim:play()
    self.fireAnticipationAnim:play()
end


--- Applies squash-flash visual effect after the enemy takes damage.
function Enemy.updateHit(self)
    self.hit = max(0, self.hit - self.hitDecrease * hdt)
    self.sprite:setScale(1 + self.hit * 1.25, 1 - self.hit, 1)
    self.sprite.parentOffset.y = -.5 + self.hit * .5

    if self.hit > self.hitMax - self.flashTime then
        self.sprite.model.fillColor[4] = .275
    else
        self.sprite.model.fillColor[4] = 0
    end
end


--- Spawns gibs, blood splats, and blood particles at the death position.
function Enemy.spawnDeathEffects(self)
    local gibCount = 12
    for i = 1, gibCount do
        Particle:new(particle_gib, self.x,-.5,self.z, 0,0,0, self.gibs[random(1, #self.gibs)])
    end

    local splatCount = 5
    local splatOffset = .24
    for i = 1, splatCount do
        Particle:new(
            particle_bloodsplat,
            self.x + random() * rsign() * splatOffset,
            -.5 + random() * rsign() * splatOffset,
            self.z + random() * rsign() * splatOffset
        )
    end
end


--- Kills the enemy when health reaches zero; triggers effects, boss logic, and kill count.
function Enemy.die(self)
    if self.health <= 0 then
        self:destroy()

        self:spawnDeathEffects()

        self.deathSound:setPos(self.x,self.y,self.z)
        self.deathSound:play()

        Juice:freeze(1 / 30)
        Juice:shake(.06)
        Juice:zoom(1.24)

        for i = 1, min(self.maxHealth, 300) * .5 do
            Particle:new(
                particle_bloodGib,
                self.x,
                self.y - random() * self.collisionBox.h * .9,
                self.z
            )
        end

        Enemy.killed = Enemy.killed + 1

        if self.isBoss then
            MusicPlayer:stop()
            Enemy.killedBossTimer = 5
            Enemy.bossIsDead = true
        end

        Corpse:new(self.corpse, self.x,self.y,self.z)
    end
end


--- Transitions the enemy from idle to react when the player is in line-of-sight.
function Enemy.wakeUp(self)
    if self.state == "idle" and random() < .1 and self:dist(Player) < self.wakeDist then
        local startX,startY,startZ = Player.x,Player.y,Player.z
        local endX,endY,endZ = self.x,self.y,self.z
        local step = .15

        local wx,wy,wz = Collision.worldRay(startX,startY,startZ, endX,endY,endZ, step)
        local door, dx,dy,dz = Collision.entityRay(startX,startY,startZ, endX,endY,endZ, step, Door.list)

        local selfDist = self:dist(Player)
        local worldDist = math.dist(wx,wz, Player.x,Player.z)
        local doorDist = door and math.dist(dx,dz, Player.x,Player.z) or 10^9
        local minDist = min(selfDist,doorDist,worldDist)

        if minDist == selfDist then
            self.state = "react"

            self.spottedSound:play()

            Particle:new(
                particle_playerSpotted,
                self.x,
                self.y - self.collisionBox.h - .1,
                self.z
            )
        end
    end
end


--- Returns true when this enemy can visually detect the player, even through glass.
function Enemy.canSeePlayer(self)
    local step = .15
    local wx,wy,wz = Collision.worldRay(self.x,self.y,self.z, Player.x,Player.y,Player.z, step)
    local door, dx,dy,dz = Collision.entityRay(self.x,self.y,self.z, Player.x,Player.y,Player.z, step, Door.list)

    local playerDist = self:dist(Player)
    local worldDist = math.dist(wx,wz, self.x,self.z)
    local doorDist = door and math.dist(dx,dz, self.x,self.z) or 10^9

    return playerDist <= worldDist and playerDist <= doorDist
end


--- Returns true when the enemy has a clear firing lane to the player.
function Enemy.canShootPlayer(self)
    local step = .15
    local wx,wy,wz = Collision.worldRay(self.x,self.y,self.z, Player.x,Player.y,Player.z, step)
    local door, dx,dy,dz = Collision.entityRay(self.x,self.y,self.z, Player.x,Player.y,Player.z, step, Door.list)
    local glass, gx,gy,gz = Collision.entityRay(self.x,self.y,self.z, Player.x,Player.y,Player.z, step, Glass.list)

    local playerDist = self:dist(Player)
    local worldDist = math.dist(wx,wz, self.x,self.z)
    local doorDist = door and math.dist(dx,dz, self.x,self.z) or 10^9
    local glassDist = glass and math.dist(gx,gz, self.x,self.z) or 10^9

    return playerDist <= worldDist and playerDist <= doorDist and playerDist <= glassDist
end


--- Plays a footstep sound at the correct interval during wander/chase states.
function Enemy.playStepSound(self)
    if self.state == "wander" or self.state == "chase" then
        self.stepTimer = self.stepTimer + hdt
        if self.stepTimer > self.stepTimerMax then
            self.stepTimer = self.stepTimer - self.stepTimerMax
            self.stepSound:play()
        end
    end
end


--- Holds the enemy in the react state for a short random delay before acting.
function Enemy.react(self)
    if self.state == "react" then
        self.reactTimer = self.reactTimer or random() * .3 + .3

        self.reactTimer = self.reactTimer - hdt

        if self.reactTimer <= 0 then
            self.state = self.wakeState
        end
    end
end


--- Runs all per-frame enemy AI and combat logic when close enough to the player.
function Enemy.update(self)
    if self:dist(Player) < self.updateDist then
        self:wakeUp()
        self:react()
        self:updateAnimations()
        self:updateHit()
        self:updateLastKnown()
        self:openDoors()
        self:playStepSound()
        self:die()

        self.object.update(self)
        Pawn.update(self)
    end
end


--- Applies damage, triggers hit effects, and spawns blood particles.
function Enemy.damage(self, damage)
    self.health = self.health - damage

    self.sprite:setHit(self.hitMax)

    self.hitSound:setPitch(1 + (1 - (self.health / self.maxHealth)) * .8)
    self.hitSound:play()

    for i = 1, damage * .6 do
        Particle:new(
            particle_bloodGib,
            self.x,
            self.y - random() * self.collisionBox.h * .9,
            self.z
        )
    end

    Juice:shake(.025)
    Juice:zoom(1.01)

    self.hit = self.hitMax
end


--- Moves the enemy, skipping the move if the destination cell is occluded.
function Enemy.move(self, dx,dy,dz)
    local nx,ny,nz = self.x + dx, self.y + dy, self.z + dz

    if not World:isOccluded(nx,nz) then
        Pawn.move(self, dx,dy,dz)
    end
end


--- Removes the enemy, its sprite, and collision box from the world.
function Enemy.destroy(self)
    Pawn.destroy(self)
    removeFromTable(Enemy.list, self)
    self.sprite:destroy()
end


--- Records the player's position whenever the enemy has line-of-sight.
function Enemy.updateLastKnown(self)
    if self.state ~= "idle" and self:canSeePlayer() then
        self.lastKnownX = Player.x
        self.lastKnownZ = Player.z
    end
end


--- Opens any nearby unlocked door that blocks the enemy's path.
function Enemy.openDoors(self)
    if self.state == "idle" then return end

    for i, door in pairs(Door.list) do
        if not door.isLocked and math.dist(self.x,self.z, door.x,door.z) < door.interactDist then
            if door.openOffset == 0 then
                door.openSound:play()
            end
            door.openTimer = door.openTimerMax
            door.hasBeenOpened = true
            door:setTexture()
        end
    end
end


--- Moves toward the last known player position, then wanders randomly when reached.
function Enemy.wander(self, changeDirInterval)
    changeDirInterval = changeDirInterval or .8

    if self:canSeePlayer() and not self:canShootPlayer() then
        self:chase()
        return
    end

    if self.lastKnownX then
        local distToKnown = math.dist(self.x,self.z, self.lastKnownX,self.lastKnownZ)
        if distToKnown > .5 then
            local ang = math.angle(self.x,self.z, self.lastKnownX,self.lastKnownZ)
            self:move(cos(ang) * self.speed * hdt, 0, sin(ang) * self.speed * hdt)
            return
        else
            self.lastKnownX = nil
            self.lastKnownZ = nil
        end
    end

    self.wanderDir = self.wanderDir or random() * math.pi * 2
    self.wanderTimer = (self.wanderTimer or 0) + hdt

    if self.wanderTimer >= changeDirInterval then
        self.wanderTimer = self.wanderTimer - changeDirInterval
        self.wanderDir = random() * math.pi * 2
    end

    self:move(cos(self.wanderDir) * self.speed * hdt, 0, sin(self.wanderDir) * self.speed * hdt)
end


--- Moves toward the target, falling back to last known player position when out of sight.
function Enemy.chase(self, target)
    target = target or Player
    local destX, destZ = target.x, target.z
    if target == Player and self.lastKnownX and not self:canSeePlayer() then
        destX, destZ = self.lastKnownX, self.lastKnownZ
    end
    local ang = math.angle(self.x,self.z, destX,destZ)
    self:move(cos(ang) * self.speed * hdt, 0, sin(ang) * self.speed * hdt)
end


--- Loads the shared enemy hit and death sound assets.
function file:init()
    sound_enemyHit = Sound:new(hitSound, 1, 0,0,0)
    sound_enemyDeath = Sound:new(enemyDeathSound, 1, 0,0,0)
    sound_enemyDeath:setAttenuationDistances(3, 25)
end


--- Counts down after boss death and transitions to the end screen.
function _endLevelAfterBoss()
    if Enemy.killedBossTimer > 0 then
        Enemy.killedBossTimer = max(0, Enemy.killedBossTimer - hdt)

        if Enemy.killedBossTimer == 0 then
            MusicPlayer:setSong(Interactable.endSong)
            MusicPlayer:play()
            Game.state = "endscreen"
        end
    end
end


function file:update()
    _endLevelAfterBoss()
end


return file
