-- Deckhand bullet: standard single enemy projectile.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 10,
    speed = 9.5,
    size = .25,
    scale = .5
}

local deckhandAnim = Animation:new(lg.newImage("assets/projectiles/deckhand.png"), .25)


--- Initialises this projectile when spawned.
function projectile.init(self)
    self.anim = deckhandAnim
end

projectile_deckhand = projectile


return file
