-- Barrel o rum pickup: provides a large health restore on pickup.
local file = {priority = 0}

local pickup = {
    img = lg.newImage("assets/pickups/barrelORum.png"),
}


--- Initialises this pickup when spawned.
function pickup.init(self)
    self.sound = sound_barreldrink
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)
    local amount = 50

    if Player.armor < Player.maxArmor then
        Player.armor = min(Player.maxArmor, Player.armor + amount)

        self:destroy()
    end
end


pickup_barrelorum = pickup


return file
