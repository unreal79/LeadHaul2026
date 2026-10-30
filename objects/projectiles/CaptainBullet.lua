-- Captain bullet: fast aimed projectile fired by the Captain boss.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 8,
    speed = 13,
    size = .25,
    scale = .5
}

local captainBulletAnim = Animation:new(lg.newImage("assets/projectiles/captainBullet.png"), .25)


--- Initialises this projectile when spawned.
function projectile.init(self)
    self.anim = captainBulletAnim
end

projectile_captainbullet = projectile


return file
