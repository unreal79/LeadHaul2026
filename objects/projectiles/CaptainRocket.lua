-- Captain rocket: homing explosive projectile fired by the Captain boss.
local file = {priority = 0}

local projectile = {
    friendly = false,
    damage = 5,
    speed = 7,
    size = .25,
    scale = .5,
    explosion = {
        radius = .8,
        damage = 20
    }
}

local img_captainRocket = lg.newImage("assets/projectiles/captainRocket.png")


--- Initialises this projectile when spawned.
function projectile.init(self)
    -- Playback state is per projectile while immutable frame geometry is shared.
    self.anim = Animation:new(img_captainRocket, .25)
end

projectile_captainrocket = projectile


return file
