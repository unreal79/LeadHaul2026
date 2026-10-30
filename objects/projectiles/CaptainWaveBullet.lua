-- Captain wave bullet: projectile fired in a wide lateral wave.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 14,
    speed = 6,
    size = .25,
    scale = .5
}

local captainWaveAnim = Animation:new(lg.newImage("assets/projectiles/captainWave.png"), .25)


--- Initialises this projectile when spawned.
function projectile.init(self)
    self.anim = captainWaveAnim
end

projectile_captainwavebullet = projectile


return file
