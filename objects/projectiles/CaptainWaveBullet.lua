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
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_captainWave, .25)
end

projectile_captainwavebullet = projectile


return file
