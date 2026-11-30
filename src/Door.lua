-- Sliding doors with key-lock support, open/close timers, and an exit-door variant.
local file = {priority = .1}

Door = {list = {}}

local openSound = la.newSource("assets/audio/dooropen.wav", "static")
local closeSound = la.newSource("assets/audio/doorclose.wav", "static")
local lockedSound = la.newSource("assets/audio/locked.wav", "static")

local unlockedTexture = lg.newImage("assets/textures/doorUnlocked.png")
local lockedTexture = lg.newImage("assets/textures/doorLocked.png")
local hasKeyTexture = lg.newImage("assets/textures/doorHasKey.png")
local blueUnlockedTexture = lg.newImage("assets/textures/doorBlueUnlocked.png")
local blueLockedTexture = lg.newImage("assets/textures/doorBlueLocked.png")
local blueHasKeyTexture = lg.newImage("assets/textures/doorBlueHasKey.png")
local redUnlockedTexture = lg.newImage("assets/textures/doorRedUnlocked.png")
local redLockedTexture = lg.newImage("assets/textures/doorRedLocked.png")
local redHasKeyTexture = lg.newImage("assets/textures/doorRedHasKey.png")
local greenUnlockedTexture = lg.newImage("assets/textures/doorGreenUnlocked.png")
local greenLockedTexture = lg.newImage("assets/textures/doorGreenLocked.png")
local greenHasKeyTexture = lg.newImage("assets/textures/doorGreenHasKey.png")
local doorTexture = lg.newImage("assets/textures/door.png")
local exitUnlockedTexture = lg.newImage("assets/textures/doorExit.png")
local exitLockedTexture = lg.newImage("assets/textures/doorExit.png")
local exitHasKeyTexture = lg.newImage("assets/textures/doorExit.png")


--- Creates a door at the given tile, optionally locked and optionally an exit door.
function Door:new(lock, x,z, endDoor)
    local inst = Class:init(Door, Entity, {x + .5, 0, z + .5})

    inst.endDoor = endDoor -- Whether this door is an exit door.

    inst.model = mod_door:clone()
    if lock == "none" then
        inst.model = mod_doorNoLock:clone()
    end
    inst.model:setTranslation(inst.x, inst.y, inst.z)

    inst:lock(lock)

    inst.unlockedTexture = inst.model.texture
    inst.hasKeyTexture = inst.model.texture
    inst.lockedTexture = inst.model.texture

    inst.collisionBox = CollisionBox:new(inst.x, 0, inst.z, 1,2,.25)
    inst.collisionBox:setCollisionFilter("world")

    inst.openOffset = 0 -- Current open offset of the door.
    inst.openOffsetMax = 31 / 32 -- Maximum open offset of the door.
    inst.speed = 2 -- Speed at which the door opens and closes.
    inst.interactDist = 1 -- Distance at which the player can interact with the door.
    inst.holdOpenDist = .7 -- Distance at which the door remains open when the player is nearby.
    inst.openTimerMax = 3 -- Maximum time the door stays open.
    inst.openTimer = 0 -- Current open timer.
    inst.hasBeenOpened = false -- Whether the door has been opened at least once.

    inst:setAOOccluder(true) -- Solid surface: SSAO must see it, or the AO behind it shows through.

    inst.openSound = Sound:new(openSound, 1, inst.x,-.5,inst.z)
    inst.openSound:fitDuration(1 / inst.speed)
    inst.closeSound = Sound:new(closeSound, 1, inst.x,-.5,inst.z)
    inst.closeSound:fitDuration(1 / inst.speed)
    inst.lockedSound = Sound:new(lockedSound, 1, inst.x,-.5,inst.z)

    inst.rotated = World:isOccluded(x,z + 1)
    if inst.rotated then
        inst.model:setRotation(0, math.rad(90), 0)

        local w = inst.collisionBox.w
        inst.collisionBox.w = inst.collisionBox.l
        inst.collisionBox.l = w
    end

    if inst.endDoor then
        World:setTexture(x,z, 6,7)
    else
        World:setTexture(x,z, 7,7)
    end

    table.insert(Door.list, inst)

    return inst
end


--- Locks the door with a colour or tile ID.
function Door.lock(self, lock)
    self.lock = lock or World:getId(self.x, self.z)
    if lock ~= "none" then self.isLocked = true end
    self:setTextureSet()
    self:setTexture()
end


--- Unlocks the door if the player is carrying the matching key colour.
function Door.checkPlayerKey(self)
    if (Player:hasKey("blue") and self.lock == "blue") or
            (Player:hasKey("green") and self.lock == "green") or
            (Player:hasKey("red") and self.lock == "red") then
        self.isLocked = false
    end
end


--- Loads the locked, has-key, and unlocked textures for this door type.
function Door.setTextureSet(self)
    self.unlockedTexture = unlockedTexture
    self.lockedTexture = lockedTexture
    self.hasKeyTexture = hasKeyTexture

    if self.lock == "blue" then
        self.unlockedTexture = blueUnlockedTexture
        self.lockedTexture = blueLockedTexture
        self.hasKeyTexture = blueHasKeyTexture
    end
    if self.lock == "red" then
        self.unlockedTexture = redUnlockedTexture
        self.lockedTexture = redLockedTexture
        self.hasKeyTexture = redHasKeyTexture
    end
    if self.lock == "green" then
        self.unlockedTexture = greenUnlockedTexture
        self.lockedTexture = greenLockedTexture
        self.hasKeyTexture = greenHasKeyTexture
    end
    if self.lock == "none" then
        self.unlockedTexture = doorTexture
        self.lockedTexture = doorTexture
        self.hasKeyTexture = doorTexture
    end

    if self.endDoor then
        self.unlockedTexture = exitUnlockedTexture
        self.lockedTexture = exitLockedTexture
        self.hasKeyTexture = exitHasKeyTexture
    end
end


--- Applies the correct texture based on the current lock and open state.
function Door.setTexture(self)
    if  self.unlockedTexture == nil then
        self:setTextureSet()
    end

    if self.isLocked then
        self.model:setTexture(self.lockedTexture)
    elseif not self.hasBeenOpened then
        self.model:setTexture(self.hasKeyTexture)
    else
        self.model:setTexture(self.unlockedTexture)
    end
end


--- Handles player interaction, sliding animation, and auto-close timer.
function Door.open(self)
    local dist = self:dist(Player)

    self.openTimer = max(0, self.openTimer - hdt)
    if dist <= self.interactDist and Controller:isInteracting() then
        if not self.lock or not self.isLocked then
            self.openTimer = self.openTimerMax
            self.hasBeenOpened = true
            self:setTexture()

            if self.openOffset == 0 then
                self.openSound:play()
            end
        else
            local keyLabels = {
                blue = t.key_blue,
                green = t.key_green,
                red = t.key_red,
            }
            local keyLabel = keyLabels[self.lock]
            local str = get_localized(t.locked)
            if keyLabel then
                str = get_localized(t.locked_with_key, get_localized(keyLabel))
            end

            self.lockedSound:play()
            Message:new(str)
        end
    end

    if self.openTimer > 0 then
        self.openOffset = min(self.openOffsetMax, self.openOffset + self.speed * hdt)
    elseif dist > self.holdOpenDist then
        if self.openOffset == self.openOffsetMax then
            self.closeSound:play()
        end
        self.openOffset = max(0, self.openOffset - self.speed * hdt)
    end

    self.model:setTranslation(
        self.x - self.openOffset * boolToNumb(not self.rotated),
        self.y,
        self.z - self.openOffset * boolToNumb(self.rotated)
    )

    self.collisionBox:setPos(
        self.x - self.openOffset * boolToNumb(not self.rotated),
        self.y,
        self.z - self.openOffset * boolToNumb(self.rotated)
    )
end


--- Unlocks the door when the matching level flag is set.
function Door.checkFlags(self)
    if self.isLocked and Flag:isSet(self.lock) then
        self.isLocked = false
        self:setTexture()
    end
end


--- Removes the door and its collision box from the world.
function Door.destroy(self)
    Entity.destroy(self)

    self.collisionBox:destroy()

    removeFromTable(Door.list, self)
end


--- Runs per-frame door open/close and flag-check logic.
function Door.update(self)
    self:open()
    self:checkFlags()
end


--- Draws the door model.
function Door.draw(self)
    self.model:draw()
end


--- Loads locked and no-lock door mesh assets.
function file:init()
    mod_door = g3d.newModel("assets/models/door.obj", "assets/textures/doorUnlocked.png", {2,0,2}, nil,
        {.5,.5,.5})
    mod_doorNoLock = g3d.newModel("assets/models/doornolock.obj", "assets/textures/door.png", {2,0,2}, nil,
        {.5,.5,.5})
end


return file
