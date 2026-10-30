-- Cooper bullet: rapid-fire enemy projectile.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 7,
    speed = 10,
    size = .25,
    scale = .5
}

local cooperAnim = Animation:new(lg.newImage("assets/projectiles/cooper.png"), .25)


--- Initialises this projectile when spawned.
function projectile.init(self)
    self.anim = cooperAnim
end

projectile_cooper = projectile


return file
