-- Golden knife pickup: upgrades the player melee attack.
local file = {priority = 0}

local pickup = {
    img = lg.newImage("assets/pickups/goldenKnife.png")
}


--- Initialises this pickup when spawned.
function pickup.init(self)
    self.magical = true
    self.sound = sound_exoticpickup
end


--- Applies the pickup effect to the player and destroys this instance.
function pickup.pickup(self)

    Player:setGoldenMelee(true)
    self:destroy()
end


pickup_goldenMelee = pickup


return file
