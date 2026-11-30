-- Base class for all enemies: AI states, hit reactions, and death effects.
local file = {priority = 0}

Enemy = {list = {}, killed = 0, totalCount = 0, killedBossTimer = 0}

local hitSound = la.newSource("assets/audio/hit.wav", "static")
local enemyDeathSound = la.newSource("assets/audio/enemydeath.wav", "static")

local pathRecomputeTime = .5 -- Seconds between path recalculations while chasing
local pathGoalDist = .75 -- Distance the destination must move before the path is rebuilt
local pathWaypointDist = .3 -- Distance at which a path waypoint counts as reached
local pathDirs = {{1,0}, {-1,0}, {0,1}, {0,-1}} -- 4-directional BFS neighbours
local pathBlockedCache = {level = nil, count = -1, tiles = {}} -- Tiles blocked by bars or glass
local enemyCrowdAvoidDist = 1.1 -- Minimum distance to maintain from other enemies to avoid crowding
local enemyCrowdStopScale = 1.35 -- Scale factor for the stopping distance when avoiding other enemies
local enemyCrowdLateralScale = .55 -- Scale factor for lateral movement when avoiding other enemies
local enemyCrowdYieldTime = .7 -- Time an enemy yields before retrying to move past another enemy
local enemyCrowdRetryTime = 1.2 -- Time to wait before retrying movement after yielding
local enemyActivityViewDistance = 12 -- Maximum distance at which enemies notice new activity
local enemySearchArrivalDistance = .6 -- Distance at which an activity location has been reached
local activityPlayerVisibilityTicks = setmetatable({}, {__mode = "k"})
local activityPlayerVisibilityValues = setmetatable({}, {__mode = "k"})


--- Returns player visibility for an activity event, caching it for one simulation tick.
local function getCachedActivityPlayerVisibility(enemy)
    local tick = g3d.interpolationTick

    if activityPlayerVisibilityTicks[enemy] == tick then
        return activityPlayerVisibilityValues[enemy]
    end

    local visible = enemy:canSeePlayer()
    activityPlayerVisibilityTicks[enemy] = tick
    activityPlayerVisibilityValues[enemy] = visible

    return visible
end


--- Replaces a direct enemy move with lane steering and timed yielding near crowded enemies.
local function crowdAvoidEnemyMove(enemy, dx,dz)
    local desiredLength = math.sqrt(dx * dx + dz * dz)

    if desiredLength < .0001 then
        enemy.crowdMoveDirX,enemy.crowdMoveDirZ = 0,0
        return dx,dz
    end

    local desiredX,desiredZ = dx / desiredLength,dz / desiredLength
    local lateralX,lateralZ = -desiredZ,desiredX

    enemy.crowdMoveDirX,enemy.crowdMoveDirZ = desiredX,desiredZ

    local previousYieldTimer = enemy.crowdYieldTimer or 0
    enemy.crowdYieldTimer = max(0, previousYieldTimer - hdt)

    if previousYieldTimer > 0 and enemy.crowdYieldTimer == 0 then
        enemy.crowdRetryTimer = enemyCrowdRetryTime
        enemy.pathTimer = 0
        enemy.path = nil
        enemy.pathIndex = 1
    else
        enemy.crowdRetryTimer = max(0, (enemy.crowdRetryTimer or 0) - hdt)
    end

    if (enemy.crowdRetryTimer or 0) > 0 then
        return dx,dz
    end

    if enemy.crowdYieldTimer > 0 then
        local moveLength = enemy.speed * hdt
        local retreatSide = enemy.crowdSide or 1
        local retreatX = -desiredX * .75 + lateralX * retreatSide * .35
        local retreatZ = -desiredZ * .75 + lateralZ * retreatSide * .35
        local retreatLength = math.sqrt(retreatX * retreatX + retreatZ * retreatZ)

        if retreatLength > .0001 then
            retreatX,retreatZ = retreatX / retreatLength,retreatZ / retreatLength
        end

        return retreatX * moveLength * .8,retreatZ * moveLength * .8
    end

    local enemyIndex = 0
    for i, other in ipairs(Enemy.list) do
        if other == enemy then
            enemyIndex = i
            break
        end
    end

    local steerX,steerZ = 0,0

    for i, other in ipairs(Enemy.list) do
        if other ~= enemy and other.collisionBox then
            local offsetX,offsetZ = other.x - enemy.x,other.z - enemy.z
            local distance = math.sqrt(offsetX * offsetX + offsetZ * offsetZ)

            if distance > .0001 and distance < enemyCrowdAvoidDist then
                local forward = offsetX * desiredX + offsetZ * desiredZ
                local side = offsetX * lateralX + offsetZ * lateralZ
                local stopDistance = (enemy.collisionBox.w + other.collisionBox.w) * enemyCrowdStopScale

                if forward > .05 and distance <= stopDistance then
                    local yield = true

                    if other.crowdMoveDirX then
                        local directionDot = desiredX * other.crowdMoveDirX + desiredZ * other.crowdMoveDirZ

                        if directionDot < -.25 then
                            yield = enemyIndex > i
                        end
                    end

                    if yield then
                        enemy.crowdYieldTimer = enemyCrowdYieldTime
                        enemy.crowdRetryTimer = 0
                        enemy.crowdSide = side > .05 and -1 or (side < -.05 and 1 or (enemyIndex % 2 == 0 and -1 or 1))
                        enemy.pathTimer = 0
                        enemy.path = nil
                        enemy.pathIndex = 1

                        local moveLength = enemy.speed * hdt
                        local retreatSide = enemy.crowdSide
                        local retreatX = -desiredX * .75 + lateralX * retreatSide * .35
                        local retreatZ = -desiredZ * .75 + lateralZ * retreatSide * .35
                        local retreatLength = math.sqrt(retreatX * retreatX + retreatZ * retreatZ)

                        if retreatLength > .0001 then
                            retreatX,retreatZ = retreatX / retreatLength,retreatZ / retreatLength
                        end

                        return retreatX * moveLength * .8,retreatZ * moveLength * .8
                    end
                end

                if forward > -.15 then
                    local lane = side > .05 and -1 or (side < -.05 and 1 or (enemyIndex % 2 == 0 and -1 or 1))
                    local strength = (1 - distance / enemyCrowdAvoidDist) * enemyCrowdLateralScale
                    steerX = steerX + lateralX * lane * strength
                    steerZ = steerZ + lateralZ * lane * strength
                end
            end
        end
    end

    local steerLength = math.sqrt(steerX * steerX + steerZ * steerZ)
    if steerLength > 1 then
        steerX,steerZ = steerX / steerLength,steerZ / steerLength
    end

    local moveLength = enemy.speed * hdt
    return dx + steerX * moveLength,dz + steerZ * moveLength
end


--- Rebuilds and returns the tiles that block movement but not line of sight (bars, glass).
local function getBlockedTiles(h)
    local count = #Bars.list + #Glass.list

    if pathBlockedCache.level ~= World.levelName or pathBlockedCache.count ~= count then
        local tiles = {}

        for i, entity in pairs(Bars.list) do
            tiles[floor(entity.x) * h + floor(entity.z)] = true
        end

        for i, entity in pairs(Glass.list) do
            tiles[floor(entity.x) * h + floor(entity.z)] = true
        end

        pathBlockedCache.level = World.levelName
        pathBlockedCache.count = count
        pathBlockedCache.tiles = tiles
    end

    return pathBlockedCache.tiles
end


--- Returns true when the given world tile can be walked through.
local function isWalkableTile(occ, blocked, x,z, w,h)
    return x >= 0 and z >= 0 and x < w and z < h and not occ[x][z] and not blocked[x * h + z]
end


--- Returns the closest walkable tile to (x, z), searching a few tiles outwards.
local function nearestWalkableTile(occ, blocked, x,z, w,h)
    for r = 0, 3 do
        for dx = -r, r do
            for dz = -r, r do
                if isWalkableTile(occ, blocked, x + dx,z + dz, w,h) then
                    return x + dx,z + dz
                end
            end
        end
    end
end


--- Creates an enemy from an object definition, loading sprites, sounds, and gib animations.
function Enemy:new(object, x,y,z)
    local inst = Class:init(Enemy, Pawn, {x,y,z, object.w,object.h})

    inst.object = object
    inst.isEnemy = true

    for key, value in pairs(object) do
        if type(value) ~= "function" then
            inst[key] = value
        end
    end

    inst.wakeState = inst.state -- The state the enemy will return to when waking up from idle.
    inst.state = "idle" -- Initial state of the enemy.

    inst.sprite = Sprite:new(nil, x,y,z)
    inst.sprite:setParent(inst)
    inst.sprite.model.fillColor = {1,1,1, 0}
    inst.sprite.model.outlineColor = {1,1,1, .05}
    inst.sprite.aoOccluder = true -- the geometry lives on its sprite (for SSAO occlusion)
    inst.shadow = FlatShadow:new(
        inst,
        inst.shadowWidth or max(inst.w * 1.35, .8),
        inst.shadowDepth or max(inst.w * .6, .4),
        inst.shadowOpacity or .4
    )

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
    inst.corpse = inst.object.corpse
    inst.gibs = {
        Animation:new(inst.object.gib1, .1),
        Animation:new(inst.object.gib2, .1),
        Animation:new(inst.object.gib3, .1)
    }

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
    inst.hasAlerted = false -- Whether this enemy was alerted
    inst.destroyed = false

    inst.lastKnownX = nil -- Last known player X position
    inst.lastKnownZ = nil -- Last known player Z position
    inst.path = nil -- Cached list of tile waypoints around walls
    inst.pathIndex = 1 -- Current waypoint index in the cached path
    inst.pathTimer = 0 -- Seconds until the cached path is rebuilt
    inst.pathGoalX = nil -- Destination X the cached path was built for
    inst.pathGoalZ = nil -- Destination Z the cached path was built for
    inst.searchX = nil -- X position of activity the enemy is investigating
    inst.searchZ = nil -- Z position of activity the enemy is investigating
    inst.searchReason = nil -- Type of activity the enemy is investigating
    inst.activityViewDistance = inst.activityViewDistance or enemyActivityViewDistance
    inst.crowdYieldTimer = 0 -- Timer for how long the enemy has been yielding to avoid crowding
    inst.crowdRetryTimer = 0 -- Timer for how long the enemy waits before retrying movement after yielding
    inst.crowdSide = random() < .5 and -1 or 1 -- Side to which the enemy will move when avoiding crowding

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


--- Plays this enemy's single lifetime alert sound and exclamation effect after a short delay.
function Enemy.alert(self)
    if self.hasAlerted or self.destroyed or self.health <= 0 then return false end

    self.hasAlerted = true

    KnifeTimer.after(0.1 + random() * 0.1, function()
        if self.destroyed or self.health <= 0 then return end

        self.spottedSound:play()
        Particle:new(
            particle_playerSpotted,
            self.x,
            self.y - self.collisionBox.h - .1,
            self.z
        )
    end)
    :group(Game.GameTimers)

    return true
end


--- Transitions the enemy from idle to react when any part of the player is in line-of-sight.
function Enemy.wakeUp(self)
    if self.state == "idle" and random() < .1 and self:dist(Player) < self.wakeDist and
            self:canSeePlayer() then
        self.state = "react"
        self:alert()
    end
end


--- Returns true when one player visibility point is unobstructed, even through glass and bars.
function Enemy.canSeePlayerPoint(self, x,y,z)
    local pointDist = math.dist3D(self.x,self.y,self.z, x,y,z)
    if pointDist <= .0001 then return true end

    local step = .15
    local wx,wy,wz = Collision.worldRay(self.x,self.y,self.z, x,y,z, step)
    local door, dx,dy,dz = Collision.entityRay(self.x,self.y,self.z, x,y,z, step, Door.list)
    local worldDist = math.dist3D(self.x,self.y,self.z, wx,wy,wz)
    local doorDist = door and math.dist3D(self.x,self.y,self.z, dx,dy,dz) or 10^9

    return pointDist <= worldDist and pointDist <= doorDist
end


--- Returns true when the center or any perimeter point of the player is visible.
function Enemy.canSeePlayer(self)
    for i = 1, Player:getVisibilityPointCount() do
        local x,y,z = Player:getVisibilityPoint(i)
        if self:canSeePlayerPoint(x,y,z) then
            return true
        end
    end

    return false
end


--- Returns true when the enemy has a clear firing lane to the player; glass blocks shots, bars do not.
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


--- Returns true when a world-space activity point is in range and line-of-sight.
function Enemy.canSeeActivity(self, x,y,z)
    local distance = math.dist3D(self.x,self.y,self.z, x,y,z)

    if distance > self.activityViewDistance then return false end
    if distance <= .0001 then return true end

    local step = .15
    local wx,wy,wz = Collision.worldRay(self.x,self.y,self.z, x,y,z, step)
    local door, dx,dy,dz = Collision.entityRay(self.x,self.y,self.z, x,y,z, step, Door.list)
    local worldDistance = math.dist3D(self.x,self.y,self.z, wx,wy,wz)
    local doorDistance = door and math.dist3D(self.x,self.y,self.z, dx,dy,dz) or 10^9

    return distance <= worldDistance + .01 and distance <= doorDistance + .01
end


--- Sets a search target and resets cached movement state.
function Enemy.setSearchTarget(self, x,z, reason)
    self.searchX,self.searchZ = x,z
    self.searchReason = reason
    self.state = "search"
    self.timer = 0
    self.reactTimer = nil
    self.path = nil
    self.pathIndex = 1
    self.pathTimer = 0
    self.pathGoalX,self.pathGoalZ = nil,nil

    self:alert()
end


--- Directs the enemy to inspect activity at the supplied world position.
function Enemy.beginSearch(self, x,y,z, reason, source)
    if source == self or not self:canSeeActivity(x,y,z) then return false end

    local canSeePlayer
    if source == Player then
        canSeePlayer = getCachedActivityPlayerVisibility(self)
    else
        canSeePlayer = self:canSeePlayer()
    end

    if canSeePlayer then return false end

    self:setSearchTarget(x,z, reason)
    return true
end


--- Notifies every enemy that can currently see newly created world activity.
function Enemy.noticeActivity(x,y,z, reason, source)
    for i, enemy in ipairs(Enemy.list) do
        enemy:beginSearch(x,y,z, reason, source)
    end
end


--- Advances the explicit search state until the activity location is reached.
function Enemy.updateSearch(self)
    if self.state ~= "search" then return false end

    if not self.searchX or not self.searchZ then
        self.state = self.wakeState
        return false
    end

    if math.dist(self.x,self.z, self.searchX,self.searchZ) <= enemySearchArrivalDistance then
        self.searchX,self.searchZ = nil,nil
        self.searchReason = nil
        self.state = self.wakeState
        self.timer = 0
        self.path = nil
        self.pathIndex = 1
        return false
    end

    self.sprite:applyAnimation(self.runAnim)
    self:followPath(self.searchX,self.searchZ)
    return true
end


--- Plays a footstep sound at the correct interval during wander, chase, and search states.
function Enemy.playStepSound(self)
    if self.state == "wander" or self.state == "chase" or self.state == "search" then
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
    if self:dist(Player) < self.updateDist or self.state == "search" then
        self:wakeUp()
        self:react()
        self:updateAnimations()
        self:updateHit()
        self:updateLastKnown()
        self:openDoors()
        self:playStepSound()
        self:die()

        if not self:updateSearch() then
            self.object.update(self)
        end
        Pawn.update(self)
    end
end


--- Applies damage, triggers hit effects, and starts a player search when the enemy survives.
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

    if self.health > 0 then
        self.lastKnownX,self.lastKnownZ = Player.x,Player.z
        self:setSearchTarget(Player.x,Player.z, "damage")
    end
end


--- Moves the enemy, sliding along walls when the direct destination is blocked.
function Enemy.move(self, dx,dy,dz)
    dx,dz = crowdAvoidEnemyMove(self, dx,dz)
    if dx == 0 and dz == 0 then return end

    local nx,ny,nz = self.x + dx, self.y + dy, self.z + dz

    if not World:isOccluded(nx,nz) then
        Pawn.move(self, dx,dy,dz)
    elseif dx ~= 0 and not World:isOccluded(nx,self.z) then
        Pawn.move(self, dx,0,0)
    elseif dz ~= 0 and not World:isOccluded(self.x,nz) then
        Pawn.move(self, 0,0,dz)
    end
end


--- Removes the enemy, its sprite, shadow, and collision box from the world.
function Enemy.destroy(self)
    self.destroyed = true
    Pawn.destroy(self)
    removeFromTable(Enemy.list, self)
    self.shadow:destroy()
    self.sprite:destroy()
end


--- Records the player's position whenever the enemy has line-of-sight.
function Enemy.updateLastKnown(self)
    if self.state ~= "idle" and self:canSeePlayer() then
        self.lastKnownX = Player.x
        self.lastKnownZ = Player.z

        if self.state == "search" then
            self.searchX,self.searchZ = nil,nil
            self.searchReason = nil
            self.state = "react"
            self.reactTimer = nil
            self:alert()
        end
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


--- Finds a tile path to the destination with breadth-first search over the occlusion map.
function Enemy.findPath(self, destX,destZ)
    local occ = World.occlusionArray
    local w,h = World.occlusionMap:getWidth(), World.occlusionMap:getHeight()
    local blocked = getBlockedTiles(h)

    local startX,startZ = nearestWalkableTile(occ, blocked, floor(self.x),floor(self.z), w,h)
    local goalX,goalZ = nearestWalkableTile(occ, blocked, floor(destX),floor(destZ), w,h)

    if not startX or not goalX then return nil end
    if startX == goalX and startZ == goalZ then return nil end

    local startKey = startX * h + startZ
    local goalKey = goalX * h + goalZ
    local cameFrom = {[startKey] = -1}
    local queue = {startKey}
    local head, tail = 1, 1

    while head <= tail do
        local key = queue[head]
        head = head + 1

        if key == goalKey then
            local path = {}

            while key ~= -1 do
                local x = floor(key / h)
                local z = key - x * h
                table.insert(path, 1, {x + .5,z + .5})
                key = cameFrom[key]
            end

            table.remove(path, 1) -- skip the tile the enemy already stands on
            return path
        end

        local x = floor(key / h)
        local z = key - x * h

        for i = 1, 4 do
            local nx,nz = x + pathDirs[i][1],z + pathDirs[i][2]

            if isWalkableTile(occ, blocked, nx,nz, w,h) then
                local nkey = nx * h + nz

                if cameFrom[nkey] == nil then
                    cameFrom[nkey] = key
                    tail = tail + 1
                    queue[tail] = nkey
                end
            end
        end
    end

    return nil
end


--- Moves the enemy along a cached tile path, rebuilding it periodically.
function Enemy.followPath(self, destX,destZ)
    self.pathTimer = (self.pathTimer or 0) - hdt

    local tileX,tileZ = floor(self.x),floor(self.z)
    local goalMoved = not self.pathGoalX or math.dist(destX,destZ, self.pathGoalX,self.pathGoalZ) > pathGoalDist
    local startMoved = self.pathStartX ~= tileX or self.pathStartZ ~= tileZ

    if self.pathTimer <= 0 or goalMoved or startMoved or not self.path then
        self.path = Enemy.findPath(self, destX,destZ) or {}
        self.pathIndex = 1
        self.pathGoalX,self.pathGoalZ = destX,destZ
        self.pathStartX,self.pathStartZ = tileX,tileZ
        self.pathTimer = pathRecomputeTime
    end

    local waypoint = self.path and self.path[self.pathIndex]

    while waypoint and math.dist(self.x,self.z, waypoint[1],waypoint[2]) < pathWaypointDist do
        self.pathIndex = self.pathIndex + 1
        waypoint = self.path[self.pathIndex]
    end

    local moveX,moveZ = destX,destZ -- fall back to walking straight when there is no path

    if waypoint then
        moveX,moveZ = waypoint[1],waypoint[2]
    end

    local ang = math.angle(self.x,self.z, moveX,moveZ)
    self:move(cos(ang) * self.speed * hdt, 0, sin(ang) * self.speed * hdt)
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
            self:followPath(self.lastKnownX,self.lastKnownZ)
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


--- Returns true when glass or bars stand on the straight line to the destination.
function Enemy.isStraightBlocked(self, destX,destZ)
    local h = World.occlusionMap:getHeight()
    local blocked = getBlockedTiles(h)
    local dist = math.dist(self.x,self.z, destX,destZ)
    local steps = max(1, ceil(dist * 2))

    for i = 1, steps do
        local t = i / steps
        local x = lerp(self.x, destX, t)
        local z = lerp(self.z, destZ, t)

        if blocked[floor(x) * h + floor(z)] then
            return true
        end
    end

    return false
end


--- Moves toward the target, pathing around walls while the target is out of sight.
function Enemy.chase(self, target)
    target = target or Player
    local destX, destZ = target.x, target.z
    local canSee = target == Player and self:canSeePlayer()

    if target == Player and self.lastKnownX and not canSee then
        destX, destZ = self.lastKnownX, self.lastKnownZ
    end

    if canSee and not self:isStraightBlocked(destX,destZ) then
        local ang = math.angle(self.x,self.z, destX,destZ)
        self:move(cos(ang) * self.speed * hdt, 0, sin(ang) * self.speed * hdt)
    else
        self:followPath(destX,destZ)
    end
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
