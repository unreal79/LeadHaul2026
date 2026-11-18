-- Boatswain bullet: slow enemy projectile fired in a spread cone.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 10,
    speed = 7,
    size = .25,
    scale = .5
}

local img_boatswain = lg.newImage("assets/projectiles/boatswain.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_boatswain, .25)
end

projectile_boatswain = projectile


return file
