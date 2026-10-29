-- Loot chest pickup: replenishes a portion of all ammo types.
local file = {priority = 0}

local pickup = {
    img = lg.newImage("assets/pickups/lootChest.png"),
    sound = Sound:new("assets/audio/chestpickup.wav", 1),
}


--- Initialises this pickup when spawned.
function pickup.init(self)
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)
    local amount = 10

    local fullAmmo = true
    for i, a in pairs(Player.ammo) do
        if a.count < a.maxCount then
            fullAmmo = false
        end
    end

    if not fullAmmo then
        for i, a in pairs(Player.ammo) do
            a.count = min(floor (a.count + a.maxCount * .2), a.maxCount)
        end

        self:destroy()
    end
end


pickup_lootchest = pickup


return file
