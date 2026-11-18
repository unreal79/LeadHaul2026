-- Deckhand bullet: standard single enemy projectile.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 10,
    speed = 9.5,
    size = .25,
    scale = .5
}

local img_deckhand = lg.newImage("assets/projectiles/deckhand.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_deckhand, .25)
end

projectile_deckhand = projectile


return file
