-- Player rocket: friendly explosive with area-of-effect damage.
local file = {priority = 0}

local projectile = {
    friendly = true,
    damage = 30,
    speed = 10,
    size = .25,
    scale = .5,
    explosion = {
        radius = 1.2,
        damage = 50
    }
}

local playerRocketAnim = Animation:new(lg.newImage("assets/projectiles/playerrocket.png"), .25)


--- Initialises this projectile when spawned.
function projectile.init(self)
    self.anim = playerRocketAnim
end

projectile_playerrocket = projectile


return file
