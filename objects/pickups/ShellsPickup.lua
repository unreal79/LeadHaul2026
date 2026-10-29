-- Shells pickup: replenishes shotgun ammunition.
local file = {priority = .1}

local pickup = {
    img = lg.newImage("assets/pickups/shells.png"),
}


--- Initialises this pickup when spawned.
function pickup.init(self)
    self.sound = sound_ammopickup
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)
    local amount = 6
    local index = 2

    if Player.ammo[index].count < Player.ammo[index].maxCount then
        Player.ammo[index].count = min(Player.ammo[index].maxCount, Player.ammo[index].count + amount)

        self:destroy()
    end
end


pickup_shells = pickup


return file
