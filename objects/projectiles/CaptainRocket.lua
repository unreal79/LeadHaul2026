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
    -- Per-instance animation: shared frame models would draw all same-type projectiles on one model.
    self.anim = Animation:new(img_captainRocket, .25)
end

projectile_captainrocket = projectile


return file
