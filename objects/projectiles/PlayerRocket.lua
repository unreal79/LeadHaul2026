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

local img_playerRocket = lg.newImage("assets/projectiles/playerrocket.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_playerRocket, .25)
end

projectile_playerrocket = projectile


return file
