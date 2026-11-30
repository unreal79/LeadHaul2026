-- Captain bullet: fast aimed projectile fired by the Captain boss.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 8,
    speed = 13,
    size = .25,
    scale = .5
}

local img_captainBullet = lg.newImage("assets/projectiles/captainBullet.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Playback state is per projectile while immutable frame geometry is shared.
    self.anim = Animation:new(img_captainBullet, .25)
end

projectile_captainbullet = projectile


return file
