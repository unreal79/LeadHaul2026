-- Striker bullet: burst-fire enemy projectile.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 12,
    speed = 5,
    size = .25,
    scale = .5,
    homeSpeed = rad(180)
}

local img_striker = lg.newImage("assets/projectiles/striker.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_striker, .25)
end

projectile_striker = projectile


return file
