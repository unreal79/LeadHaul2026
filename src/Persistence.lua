-- Saves and loads complete game state as JSON.
local file = {priority = .1}

Persistence = {}

local SAVE_FORMAT = "LeadHaul2026"
local SAVE_VERSION = 1
local QUICK_SAVE_NAME = "quicksave"
local PLAYER_ENTITY_ID = 0

local STATE_SKIP_KEYS = {
    atlas = true,
    collisionBox = true,
    corpse = true,
    frames = true,
    hasKeyTexture = true,
    hitSound = true,
    hitSounds = true,
    img = true,
    interactSound = true,
    lockedSound = true,
    lockedTexture = true,
    meleeSound = true,
    model = true,
    modelOff = true,
    modelOn = true,
    moveSound = true,
    new = true,
    openSound = true,
    parent = true,
    shadow = true,
    source = true,
    sound = true,
    spottedSound = true,
    sprite = true,
    stepSound = true,
    super = true,
    swingSound = true,
    unlockedTexture = true,
    closeSound = true,
    deathSound = true,
    shotSound = true,
}


--- Returns entity descriptors after every runtime class has been initialised.
local function getEntityDescriptors()
    return {
        {name = "enemy", class = Enemy},
        {name = "pickup", class = Pickup},
        {name = "projectile", class = Projectile},
        {name = "particle", class = Particle},
        {name = "corpse", class = Corpse},
        {name = "explosion", class = Explosion},
        {name = "door", class = Door},
        {name = "bars", class = Bars},
        {name = "glass", class = Glass},
        {name = "pushWall", class = PushWall},
        {name = "interactable", class = Interactable},
        {name = "secretArea", class = SecretArea},
        {name = "fan", class = Fan},
        {name = "prop", class = Prop},
        {name = "proximityMessage", class = ProximityMessage},
    }
end


--- Returns true when a global name identifies a serialisable object definition.
local function isDefinitionGlobal(name)
    return type(name) == "string" and (
        name:match("^enemy_") ~= nil or
        name:match("^particle_") ~= nil or
        name:match("^pickup_") ~= nil or
        name:match("^projectile_") ~= nil or
        name:match("^weapon_") ~= nil
    )
end


--- Builds reverse references to global definitions and their asset fields.
local function buildGlobalRegistry()
    local registry = {}

    for name, value in pairs(_G) do
        if isDefinitionGlobal(name) and type(value) == "table" then
            registry[value] = {name = name, path = {}}

            for fieldName, fieldValue in pairs(value) do
                if type(fieldValue) == "table" or type(fieldValue) == "userdata" then
                    registry[fieldValue] = {name = name, path = {fieldName}}
                end

                if type(fieldValue) == "table" and fieldValue.img ~= nil then
                    registry[fieldValue.img] = {name = name, path = {fieldName, "img"}}
                end
            end
        end
    end

    return registry
end


--- Resolves a saved global reference to the currently loaded definition or asset.
local function resolveGlobalReference(reference)
    if type(reference) ~= "table" or not isDefinitionGlobal(reference.name) then
        error("Invalid global reference in save file")
    end

    local value = _G[reference.name]
    for _, pathPart in ipairs(reference.path or {}) do
        if type(value) ~= "table" then
            error("Invalid global reference path in save file")
        end
        value = value[pathPart]
    end

    return value
end


--- Returns a shallow copy of an array reference path.
local function copyReference(reference)
    if not reference then return nil end

    local path = {}
    for pathIndex, pathPart in ipairs(reference.path or {}) do
        path[pathIndex] = pathPart
    end

    return {name = reference.name, path = path}
end


--- Returns true for an Animation instance.
local function isAnimation(value)
    return type(value) == "table" and Animation and value.play == Animation.play
end


--- Returns true for a Sound instance.
local function isSound(value)
    return type(value) == "table" and Sound and value.play == Sound.play and value.source ~= nil
end


--- Returns the active kind for every persistent entity currently in the level.
local function getEntityKindMap()
    local active = {}
    local kinds = {}

    for _, entity in pairs(Entity.list) do
        active[entity] = true
    end

    for _, descriptor in ipairs(getEntityDescriptors()) do
        for _, entity in pairs(descriptor.class.list) do
            if active[entity] then
                kinds[entity] = descriptor.name
            end
        end
    end

    return kinds
end


--- Encodes an animation's resource reference and playback state.
local function encodeAnimation(animation, registry)
    return {
        image = copyReference(registry[animation.img]),
        looping = animation.looping,
        playTime = animation.playTime,
        timer = animation.timer,
    }
end


--- Encodes values without serialising functions, cycles, or Love2D resources.
local function encodeValue(value, context, stack)
    local valueType = type(value)

    if valueType == "function" or valueType == "thread" or valueType == "userdata" then
        return nil
    end

    if valueType ~= "table" then
        return value
    end

    local entityId = context.entityIds[value]
    if entityId ~= nil then
        return {kind = "entity", id = entityId}
    end

    if isAnimation(value) then
        return {
            kind = "animation",
            animation = encodeAnimation(value, context.registry),
        }
    end

    local globalReference = context.registry[value]
    if globalReference then
        return {
            kind = "global",
            reference = copyReference(globalReference),
        }
    end

    if isSound(value) or value.super ~= nil then
        return nil
    end

    stack = stack or {}
    if stack[value] then
        return nil
    end
    stack[value] = true

    local entries = {}
    for entryKey, entryValue in pairs(value) do
        local encodedKey = encodeValue(entryKey, context, stack)
        local encodedValue = encodeValue(entryValue, context, stack)

        if encodedKey ~= nil and encodedValue ~= nil then
            table.insert(entries, {key = encodedKey, value = encodedValue})
        end
    end

    stack[value] = nil
    return {kind = "table", entries = entries}
end


--- Encodes all serialisable direct fields from an object instance.
local function encodeObjectState(object, context)
    local entries = {}

    for fieldName, fieldValue in pairs(object) do
        if not STATE_SKIP_KEYS[fieldName] then
            local encodedValue = encodeValue(fieldValue, context)
            if encodedValue ~= nil then
                table.insert(entries, {
                    key = fieldName,
                    value = encodedValue,
                })
            end
        end
    end

    return {kind = "table", entries = entries}
end


--- Returns an entity definition name or fails before an incomplete save is written.
local function getDefinitionName(object, registry)
    local reference = registry[object]
    if not reference or #reference.path ~= 0 then
        error("Cannot serialise an entity definition")
    end
    return reference.name
end


--- Returns an image reference or fails before an incomplete save is written.
local function getAssetReference(image, registry)
    local reference = registry[image]
    if not reference then
        error("Cannot serialise an entity image")
    end
    return copyReference(reference)
end


--- Describes the constructor inputs needed to recreate one persistent entity.
local function getEntitySpawn(entity, entityKind, registry)
    if entityKind == "enemy" or entityKind == "pickup" or
            entityKind == "projectile" or entityKind == "particle" then
        local spawn = {
            definition = getDefinitionName(entity.object, registry),
            x = entity.x,
            y = entity.y,
            z = entity.z,
        }

        if entityKind == "projectile" then
            spawn.xDir = entity.dir.x
            spawn.yDir = entity.dir.y
            spawn.zDir = entity.dir.z
        end

        if entityKind == "particle" and isAnimation(entity.anim) then
            spawn.animation = encodeAnimation(entity.anim, registry)
        end

        return spawn
    end

    if entityKind == "corpse" then
        return {
            image = getAssetReference(entity.img, registry),
            x = entity.x,
            y = entity.y,
            z = entity.z,
        }
    end

    if entityKind == "explosion" then
        return {
            damage = entity.damage,
            radius = entity.radius,
            x = entity.x,
            y = entity.y,
            z = entity.z,
        }
    end

    if entityKind == "door" then
        return {
            endDoor = entity.endDoor,
            lock = entity.lock,
            x = entity.x - .5,
            z = entity.z - .5,
        }
    end

    if entityKind == "bars" or entityKind == "glass" then
        return {
            rotated = entity.rotated,
            x = entity.x - .5,
            z = entity.z - .5,
        }
    end

    if entityKind == "pushWall" then
        return {
            fillColor = {
                entity.fillColor[1],
                entity.fillColor[2],
                entity.fillColor[3],
                entity.fillColor[4],
            },
            flashMult = entity.flashMult,
            x = entity.x - .5,
            z = entity.z - .5,
        }
    end

    if entityKind == "interactable" or entityKind == "prop" then
        local spawn = {
            x = entity.x - .5,
            z = entity.z - .5,
        }

        if entityKind == "interactable" then
            spawn.endLevel = entity.endLevel
        else
            spawn.u = entity.u
            spawn.v = entity.v
        end

        return spawn
    end

    if entityKind == "secretArea" then
        return {x = entity.x, z = entity.z}
    end

    if entityKind == "fan" then
        return {force = entity.force, x = entity.x, z = entity.z}
    end

    if entityKind == "proximityMessage" then
        return {
            message = entity.messageString,
            radius = entity.radius,
            x = entity.x,
            z = entity.z,
        }
    end

    error("Unknown persistent entity kind: " .. tostring(entityKind))
end


--- Creates the serialised game snapshot without retaining runtime resource handles.
local function createSnapshot()
    if not World.levelName or World.levelName == "menu" then
        error("There is no gameplay level to save")
    end

    local registry = buildGlobalRegistry()
    local kindMap = getEntityKindMap()
    local entityIds = {[Player] = PLAYER_ENTITY_ID}
    local entities = {}

    for _, entity in pairs(Entity.list) do
        if kindMap[entity] then
            table.insert(entities, {
                entity = entity,
                id = #entities + 1,
                kind = kindMap[entity],
            })
            entityIds[entity] = #entities
        end
    end

    local context = {entityIds = entityIds, registry = registry}
    local savedEntities = {}
    for entityIndex, record in ipairs(entities) do
        savedEntities[entityIndex] = {
            id = record.id,
            kind = record.kind,
            spawn = getEntitySpawn(record.entity, record.kind, registry),
            state = encodeObjectState(record.entity, context),
        }
    end

    local flags = {}
    for _, flag in ipairs(Flag.list) do
        table.insert(flags, flag.id)
    end

    local bulletHoles = {}
    if BulletHoleDecals and BulletHoleDecals.getState then
        bulletHoles = BulletHoleDecals:getState()
    end

    return {
        format = SAVE_FORMAT,
        version = SAVE_VERSION,
        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        level = World.levelName,
        gameState = Game.state,
        time = time,
        player = encodeObjectState(Player, context),
        entities = savedEntities,
        flags = flags,
        globals = {
            enemies = {
                bossIsDead = Enemy.bossIsDead,
                killed = Enemy.killed,
                killedBossTimer = Enemy.killedBossTimer,
                totalCount = Enemy.totalCount,
            },
            secrets = {
                secretsFound = SecretArea.secretsFound,
                totalSecrets = SecretArea.totalSecrets,
            },
        },
        juice = encodeObjectState(Juice, context),
        bulletHoles = bulletHoles,
        settings = {
            bloom = bloom_enabled,
            fog = fog_enabled,
            fxaa = FXAA_enabled,
            lighting = lighting_enabled,
            normalMapping = normal_mapping_enabled,
            ssao = SSAO_enabled,
        },
    }
end


--- Decodes a saved animation, reusing a constructor-created animation when possible.
local function decodeAnimation(animationState, target)
    local animation = target

    if not isAnimation(animation) and animationState.image then
        animation = Animation:new(resolveGlobalReference(animationState.image), animationState.playTime)
    end
    if not isAnimation(animation) then
        return nil
    end

    animation.playTime = animationState.playTime or animation.playTime
    animation.timer = animationState.timer or 0
    animation.looping = animationState.looping ~= false

    local frameIndex = floor(animation.timer / animation.playTime * animation.frames) + 1
    animation.model = animation.models[min(animation.frames, max(1, frameIndex))]

    return animation
end


--- Decodes a tagged save value and reconnects global and entity references.
local function decodeValue(value, context, target)
    if type(value) ~= "table" then
        return value
    end

    if value.kind == "global" then
        return resolveGlobalReference(value.reference)
    end

    if value.kind == "entity" then
        return context.entities[value.id]
    end

    if value.kind == "animation" then
        return decodeAnimation(value.animation or {}, target)
    end

    if value.kind ~= "table" then
        error("Unknown save value kind")
    end

    local decoded = {}
    for _, entry in ipairs(value.entries or {}) do
        local decodedKey = decodeValue(entry.key, context)
        local decodedTarget = decodedKey ~= nil and target and target[decodedKey] or nil
        local decodedValue = decodeValue(entry.value, context, decodedTarget)

        if decodedKey ~= nil and decodedValue ~= nil then
            decoded[decodedKey] = decodedValue
        end
    end

    return decoded
end


--- Applies decoded state fields to an existing runtime object.
local function applyObjectState(target, savedState, context)
    local decodedState = decodeValue(savedState, context, target)
    if type(decodedState) ~= "table" then
        return
    end

    for fieldName, fieldValue in pairs(decodedState) do
        target[fieldName] = fieldValue
    end
end


--- Recreates an animation supplied as a particle constructor argument.
local function createAnimation(animationState)
    if not animationState or not animationState.image then
        return nil
    end
    return decodeAnimation(animationState)
end


--- Creates one level entity from its saved constructor inputs.
local function createEntity(record)
    local spawn = record.spawn

    if record.kind == "enemy" then
        return Enemy:new(_G[spawn.definition], spawn.x,spawn.y,spawn.z)
    end
    if record.kind == "pickup" then
        return Pickup:new(_G[spawn.definition], spawn.x - .5,spawn.y,spawn.z - .5)
    end
    if record.kind == "projectile" then
        return Projectile:new(
            _G[spawn.definition],
            spawn.x,spawn.y,spawn.z,
            spawn.xDir,spawn.yDir,spawn.zDir
        )
    end
    if record.kind == "particle" then
        return Particle:new(
            _G[spawn.definition],
            spawn.x,spawn.y,spawn.z,
            0,0,0,
            createAnimation(spawn.animation)
        )
    end
    if record.kind == "corpse" then
        return Corpse:new(resolveGlobalReference(spawn.image), spawn.x,spawn.y,spawn.z)
    end
    if record.kind == "explosion" then
        return Explosion:new(spawn.x,spawn.y,spawn.z, spawn.radius,spawn.damage, true)
    end
    if record.kind == "door" then
        return Door:new(spawn.lock, spawn.x,spawn.z, spawn.endDoor)
    end
    if record.kind == "bars" then
        return Bars:new(spawn.x,spawn.z, spawn.rotated)
    end
    if record.kind == "glass" then
        return Glass:new(spawn.x,spawn.z, spawn.rotated)
    end
    if record.kind == "pushWall" then
        return PushWall:new(spawn.fillColor, spawn.x,spawn.z, spawn.flashMult)
    end
    if record.kind == "interactable" then
        return Interactable:new(spawn.x,spawn.z, spawn.endLevel)
    end
    if record.kind == "secretArea" then
        return SecretArea:new(spawn.x,spawn.z)
    end
    if record.kind == "fan" then
        return Fan:new(spawn.force, spawn.x,spawn.z)
    end
    if record.kind == "prop" then
        return Prop:new(spawn.x,spawn.z, spawn.u,spawn.v)
    end
    if record.kind == "proximityMessage" then
        return ProximityMessage:new(spawn.message, spawn.x,spawn.z, spawn.radius)
    end

    error("Unknown persistent entity kind in save file")
end


--- Returns a set of shared sounds that must survive clearing a level.
local function getProtectedSounds(registry)
    local sounds = {}

    for _, globalValue in pairs(_G) do
        if isSound(globalValue) then
            sounds[globalValue] = true
        end
    end

    for globalValue in pairs(registry) do
        if isSound(globalValue) then
            sounds[globalValue] = true
        end
    end

    if Player then
        sounds[Player.stepSound] = true
        sounds[Player.deathSound] = true
        sounds[Player.meleeSound] = true
        for _, hitSound in pairs(Player.hitSounds or {}) do
            sounds[hitSound] = true
        end
    end

    return sounds
end


--- Removes every level entity while preserving the Player and shared audio resources.
local function clearLevelEntities(registry)
    local kindMap = getEntityKindMap()
    local levelEntities = {}

    for _, entity in pairs(Entity.list) do
        if kindMap[entity] then
            table.insert(levelEntities, entity)
        end
    end

    for _, entity in pairs(levelEntities) do
        Entity.destroy(entity)
    end

    for collisionIndex = #CollisionBox.list, 1, -1 do
        local collisionBox = CollisionBox.list[collisionIndex]
        if collisionBox ~= Player.collisionBox then
            collisionBox:destroy()
        end
    end

    for shadowIndex = #FlatShadow.list, 1, -1 do
        FlatShadow.list[shadowIndex]:destroy()
    end

    for spriteIndex = #Sprite.list, 1, -1 do
        Sprite.list[spriteIndex]:destroy()
    end

    local protectedSounds = getProtectedSounds(registry)
    for soundIndex = #Sound.list, 1, -1 do
        local sound = Sound.list[soundIndex]
        if not protectedSounds[sound] then
            sound:destroy()
        end
    end

    for _, descriptor in ipairs(getEntityDescriptors()) do
        descriptor.class.list = {}
    end

    CollisionBox.list = {Player.collisionBox}
    FlatShadow.list = {}
    Pawn.list = {Player}
    Sprite.list = {}
    Flag.list = {}
end


--- Reconnects derived transforms and resources after applying entity state.
local function finalizeEntity(entity, entityKind)
    if entityKind == "door" then
        local openX = entity.x - entity.openOffset * boolToNumb(not entity.rotated)
        local openZ = entity.z - entity.openOffset * boolToNumb(entity.rotated)
        entity.model:setTranslation(openX,entity.y,openZ)
        entity.collisionBox:setPos(openX,entity.y,openZ)
        entity:setTexture()
        return
    end

    if entityKind == "interactable" then
        entity.model = entity.isOn and entity.modelOn or entity.modelOff
        entity:setModelPos()
        return
    end

    if entityKind == "fan" then
        entity.model:setTranslation(entity.x + .5,entity.y - .5,entity.z + .5)
        entity.model:setTexture(entity.frames[entity.frameIndex + 1])
        return
    end

    if entityKind == "pushWall" then
        entity.collisionBox:setPos(entity.x,entity.y,entity.z)
        entity.model:setTranslation(entity.x,entity.y,entity.z)
        entity:updateFlash()
        if entity.moving then
            entity.moveSound:start()
        else
            entity.moveSound:stop()
        end
        return
    end

    if entity.collisionBox then
        entity.collisionBox:setPos(entity.x,entity.y,entity.z)
    end

    if entity.sprite then
        entity.sprite:updateToParent()
        entity.sprite:setPos(entity.sprite.x,entity.sprite.y,entity.sprite.z)

        if entity.anim and isAnimation(entity.anim) then
            entity.sprite:applyAnimation(entity.anim)
        end
    end

    if entityKind == "corpse" then
        entity.sprite:setScale(1 + entity.morph,1 - entity.morph,1)
        entity.sprite:setPos(entity.x,entity.y - .5 + entity.morph * .5,entity.z)
    end

    if entityKind == "enemy" then
        local animation = entity.runAnim

        if entity.state == "idle" then
            animation = entity.idleAnim
        elseif entity.state == "fire" then
            animation = entity.fireAnim
        elseif entity.state == "fireAnticipation" or entity.state == "fireWave" or
                entity.state == "fireCooldown" or entity.state == "react" then
            animation = entity.fireAnticipationAnim
        end

        if animation then
            entity.sprite:applyAnimation(animation)
        end
    end
end


--- Restores a decoded snapshot into the requested level and runtime objects.
local function restoreSnapshot(snapshot)
    if snapshot.format ~= SAVE_FORMAT or snapshot.version ~= SAVE_VERSION then
        error("Unsupported save file version")
    end
    if type(snapshot.level) ~= "string" or not lf.getInfo("levels/" .. snapshot.level) then
        error("Save file refers to an unknown level")
    end

    World:loadLevel(snapshot.level)

    local registry = buildGlobalRegistry()
    clearLevelEntities(registry)

    local entitiesById = {[PLAYER_ENTITY_ID] = Player}
    local createdEntities = {}

    for _, record in ipairs(snapshot.entities or {}) do
        local entity = createEntity(record)
        entitiesById[record.id] = entity
        table.insert(createdEntities, {entity = entity, record = record})
    end

    local context = {entities = entitiesById}
    applyObjectState(Player, snapshot.player, context)

    for _, created in ipairs(createdEntities) do
        applyObjectState(created.entity, created.record.state, context)
    end

    Player:setPos(Player.x,Player.y,Player.z)
    Player:setGoldenMelee(Player.meleeGolden)
    Player:updateCameraUp()
    Player:parentCamera()

    for _, created in ipairs(createdEntities) do
        finalizeEntity(created.entity, created.record.kind)
    end

    for _, flagId in ipairs(snapshot.flags or {}) do
        Flag:new(flagId)
    end

    Enemy.bossIsDead = snapshot.globals.enemies.bossIsDead
    Enemy.killed = snapshot.globals.enemies.killed
    Enemy.killedBossTimer = snapshot.globals.enemies.killedBossTimer
    Enemy.totalCount = snapshot.globals.enemies.totalCount
    SecretArea.secretsFound = snapshot.globals.secrets.secretsFound
    SecretArea.totalSecrets = snapshot.globals.secrets.totalSecrets

    for _, created in ipairs(createdEntities) do
        local entity = created.entity
        if created.record.kind == "enemy" and entity.isBoss and entity.musicStarted and
                entity.music then
            MusicPlayer:stop()
            MusicPlayer:setSong(entity.music)
            MusicPlayer:play()
        end
    end

    Wind.map = lg.newCanvas(300,300):newImageData()
    for _, fan in pairs(Fan.list) do
        fan:addWind()
    end

    if BulletHoleDecals and BulletHoleDecals.restoreState then
        BulletHoleDecals:restoreState(snapshot.bulletHoles or {})
    end

    applyObjectState(Juice, snapshot.juice, context)
    time = snapshot.time or time
    Game.state = snapshot.gameState or "playing"

    bloom_enabled = snapshot.settings.bloom
    fog_enabled = snapshot.settings.fog
    FXAA_enabled = snapshot.settings.fxaa
    lighting_enabled = snapshot.settings.lighting
    normal_mapping_enabled = snapshot.settings.normalMapping
    SSAO_enabled = snapshot.settings.ssao

    if Lighting.shader:hasUniform("fogDensity") then
        Lighting.shader:send("fogDensity", fog_enabled and FOG_DENSITY or 0)
    end

    if SSAO then
        SSAO:invalidate()
    end
end


--- Returns a canonical JSON save path and creates its directory when needed.
function Persistence.getPath(self, name, location)
    name = name or QUICK_SAVE_NAME
    location = location or self.location

    if name:sub(-5) ~= ".json" then
        name = name .. ".json"
    end

    lf.createDirectory(location)
    return location .. "/" .. name
end


--- Creates the Persistence singleton and ensures the save directory exists.
function Persistence:new()
    local inst = Class:init(Persistence)

    inst.location = "savegames"
    lf.createDirectory(inst.location)

    return inst
end


--- Saves the current level, player, entities, and global state as JSON.
function Persistence.save(self, name, location)
    local path = self:getPath(name, location)
    local ok, snapshot = pcall(createSnapshot)

    if not ok then
        print_log("Cannot save game: " .. tostring(snapshot))
        Message:new(get_localized(t.save_failed), 4)
        return false
    end

    local encodedOk, encoded = pcall(JsonLib.encode, snapshot)
    if not encodedOk then
        print_log("Cannot encode save file: " .. tostring(encoded))
        Message:new(get_localized(t.save_failed), 4)
        return false
    end

    if not lf.write(path, encoded) then
        print_log("Cannot write save file: " .. path)
        Message:new(get_localized(t.save_failed), 4)
        return false
    end

    print_log("Game saved: " .. path)
    Message:new(get_localized(t.game_saved), 4)
    return true
end


--- Loads a JSON save, changing levels and rebuilding every saved object when necessary.
function Persistence.load(self, name, location)
    local path = self:getPath(name, location)
    local contents = lf.read(path)

    if not contents then
        print_log("Save file `" .. path .. "` does not exist")
        Message:new(get_localized(t.save_not_found), 4)
        if not World.levelName or World.levelName == "menu" then
            Game.state = "playing"
            Player:setToStartState()
            World:loadLevel("e1m1")
            self:save(name, location)
            return true
        end
        return false
    end

    local decodedOk, snapshot = pcall(JsonLib.decode, contents)
    if not decodedOk then
        print_log("Cannot decode save file `" .. path .. "`: " .. tostring(snapshot))
        Message:new(get_localized(t.load_failed), 4)
        return false
    end

    local restoredOk, restoredError = pcall(restoreSnapshot, snapshot)
    if not restoredOk then
        print_log("Cannot load save file `" .. path .. "`: " .. tostring(restoredError))
        Message:new(get_localized(t.load_failed), 4)
        return false
    end

    print_log("Game loaded: " .. path)
    Message:new(get_localized(t.game_loaded), 4)
    return true
end


--- Initializes the Persistence singleton.
function file:init()
    Persistence = Persistence:new()
end


return file
