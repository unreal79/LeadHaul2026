-- Cooper bullet: rapid-fire enemy projectile.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 7,
    speed = 10,
    size = .25,
    scale = .5
}

local img_cooper = lg.newImage("assets/projectiles/cooper.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_cooper, .25)
end

projectile_cooper = projectile


return file
