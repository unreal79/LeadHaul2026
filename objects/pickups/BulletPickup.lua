-- Bullet pickup: replenishes pistol and machinegun ammunition.
local file = {priority = .1}

local pickup = {
    img = lg.newImage("assets/pickups/bullets.png"),
}


--- Initialises this pickup when spawned.
function pickup.init(self)
    self.sound = sound_ammopickup
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)
    local amount = 30
    local index = 1

    if Player.ammo[index].count < Player.ammo[index].maxCount then
        Player.ammo[index].count = min(Player.ammo[index].maxCount, Player.ammo[index].count + amount)

        self:destroy()
    end
end


pickup_bullets = pickup


return file
