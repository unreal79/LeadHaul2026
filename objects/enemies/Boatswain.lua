-- Boatswain enemy: wanders and fires a spread of projectiles.
local file = {priority = 0}


local enemy = {
    -- filePath = "assets/enemies/boatswain/",
    runAnim = lg.newImage("assets/enemies/boatswain/run.png"),
    idleAnim = lg.newImage("assets/enemies/boatswain/idle.png"),
    fireAnim = lg.newImage("assets/enemies/boatswain/fire.png"),
    fireAnticipationAnim = lg.newImage("assets/enemies/boatswain/fireAnticipation.png"),
    corpseAnim = lg.newImage("assets/enemies/boatswain/corpse.png"),
    gib1Anim = lg.newImage("assets/enemies/boatswain/gibs/1.png"),
    gib2Anim = lg.newImage("assets/enemies/boatswain/gibs/2.png"),
    gib3Anim = lg.newImage("assets/enemies/boatswain/gibs/3.png"),

    w = .55,
    h = .65 * 2,

    health = 50,
    speed = .8,
    shotCount = 3,
    shotCone = rad(12),

    state = "wander",
    timer = 0,

    wanderTime = 1.7,
    fireWindup = .3,
    fireTime = .2,
    fireCooldown = .2,

    projectileOffset = .15
}


--- Per-frame enemy AI and behaviour update.
function enemy.update(self)
    self.timer = self.timer + hdt

    self.projectileX = self.x + cos(-Sprite.dir + rad(180)) * self.projectileOffset
    self.projectileZ = self.z + sin(-Sprite.dir + rad(180)) * self.projectileOffset

    if self.state == "idle" then
        self.sprite:applyAnimation(self.idleAnim)
    end

    if self.state == "wander" then
        if self.timer < self.wanderTime then
            self.sprite:applyAnimation(self.runAnim)
            self:wander()
        else
            self.timer = 0
            self.state = "fireAnticipation"
        end
    end

    if self.state == "fireAnticipation" then
        if self.timer < self.fireWindup then
            self.sprite:applyAnimation(self.fireAnticipationAnim)
        else
            if not self:canShootPlayer() then
                self.timer = 0
                self.state = "wander"
            else
                local ang = math.angle(self.projectileX,self.projectileZ, Player.x,Player.z)

                for a = self.shotCone * -.5, self.shotCone * .5, self.shotCone / (self.shotCount - 1) do
                    Projectile:new(projectile_boatswain,
                        self.projectileX,
                        -.22,
                        self.projectileZ,

                        cos(a + ang),
                        0,
                        sin(a + ang),
                        self
                    )
                end

                self.shotSound:play()

                self.timer = 0
                self.state = "fire"
            end
        end
    end

    if self.state == "fire" then
        if self.timer < self.fireTime then
            self.sprite:applyAnimation(self.fireAnim)
        else
            self.timer = 0
            self.state = "fireCooldown"
        end
    end

    if self.state == "fireCooldown" then
        if self.timer < self.fireCooldown then
            self.sprite:applyAnimation(self.fireAnticipationAnim)
        else
            self.timer = 0
            self.state = "wander"
        end
    end
end

enemy_boatswain = enemy


return file
