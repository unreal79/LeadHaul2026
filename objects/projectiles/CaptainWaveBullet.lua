-- Captain wave bullet: projectile fired in a wide lateral wave.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 14,
    speed = 6,
    size = .25,
    scale = .5
}

local img_captainWave = lg.newImage("assets/projectiles/captainWave.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Playback state is per projectile while immutable frame geometry is shared.
    self.anim = Animation:new(img_captainWave, .25)
end

projectile_captainwavebullet = projectile


return file
