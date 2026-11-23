-- Secret area triggers that detect player proximity and update the secrets counter.
local file = {priority = 0}

SecretArea = {list = {}, totalSecrets = 0, secretsFound = 0}

local secretRevealedSound = la.newSource("assets/audio/secretrevealed.wav", "static")


--- Creates a secret area trigger at the given tile.
function SecretArea:new(x,z)
    local inst = Class:init(SecretArea, Entity, {x,0,z})

    inst.radius = 1.2
    inst.triggered = false

    inst.sound = sound_secretRevealed
    inst.sound:setRelative(true)

    SecretArea.totalSecrets = SecretArea.totalSecrets + 1

    table.insert(SecretArea.list, inst)

    return inst
end


--- Fires the secret-found event when the player enters the trigger radius.
function SecretArea.checkForPlayer(self)
    if self:dist(Player) < self.radius and not self.triggered then
        self.triggered = true

        SecretArea.secretsFound = SecretArea.secretsFound + 1

        Message:new(get_localized(t.secret_revealed))
        self.sound:play()
    end
end


--- Runs per-frame proximity check.
function SecretArea.update(self)
    self:checkForPlayer()
end


--- Removes the secret area and its sound from the world.
function SecretArea.destroy(self)
    Entity.destroy(self)

    self.sound:destroy()

    removeFromTable(SecretArea.list, self)
end


--- Loads the secret-revealed sound asset.
function file:init()
    sound_secretRevealed = Sound:new(secretRevealedSound, 1)
end


return file
