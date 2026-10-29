-- Green key pickup: unlocks green-keyed doors.
local file = {priority = 0}

local pickup = {
    img = lg.newImage("assets/pickups/greenKey.png")
}


--- Initialises this pickup when spawned.
function pickup.init(self)
    self.keyItem = true
    self.sound = sound_keypickup
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)
    local key = "green"

    if not Player:hasKey(key) then
        Player:pickupKey(key)
    end

    for i, d in pairs(Door.list) do
        d:checkPlayerKey()
        d:setTexture()
    end

    self:destroy()
end

pickup_greenkey = pickup


return file
