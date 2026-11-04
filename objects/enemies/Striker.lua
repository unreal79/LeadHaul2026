-- Striker enemy: fires a rapid alternating burst of projectiles.
local file = {priority = 0}


local enemy = {
    -- filePath = "assets/enemies/striker/",
    runAnim = lg.newImage("assets/enemies/striker/run.png"),
    idleAnim = lg.newImage("assets/enemies/striker/idle.png"),
    fireAnim = lg.newImage("assets/enemies/striker/fire.png"),
    fireAnticipationAnim = lg.newImage("assets/enemies/striker/fireAnticipation.png"),
    corpse = lg.newImage("assets/enemies/striker/corpse.png"),
    gib1 = lg.newImage("assets/enemies/striker/gibs/1.png"),
    gib2 = lg.newImage("assets/enemies/striker/gibs/2.png"),
    gib3 = lg.newImage("assets/enemies/striker/gibs/3.png"),

    w = .6,
    h = .7 * 2,

    health = 120,
    speed = .9,

    state = "wander",
    timer = 0,
    shotCount = 0,

    wanderTime = 2.8,
    fireWindup = .16,
    fireTime = .16,
    burstCount = 2,
    fireCooldown = .2,

    projectileOffset = .27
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
                self.shotCount = 0
                self.state = "wander"
            else
                local ang = math.angle(self.projectileX,self.projectileZ, Player.x,Player.z)
                Projectile:new(projectile_striker,
                    self.projectileX,
                    -.30,
                    self.projectileZ,
                    cos(ang),
                    0,
                    sin(ang),
                    self
                )

                self.shotSound:play()

                self.timer = 0
                self.state = "fire"
            end
        end
    end

    if self.state == "fire" then
        if self.timer < self.fireTime then
            if self.projectileOffset < 0 then
                self.fireAnim.timer = 0
            else
                self.fireAnim.timer = self.fireAnim.playTime * .6 -- advances the animation to 60% of its play time?
            end

            self.sprite:applyAnimation(self.fireAnim)
        else
            if self.shotCount < self.burstCount - 1 then
                self.timer = 0
                self.state = "fireAnticipation"
                self.shotCount = self.shotCount + 1
                self.projectileOffset = -self.projectileOffset -- flips the projectile offset for left or right shot
            else
                self.timer = 0
                self.state = "fireCooldown"
                self.shotCount = 0
            end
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

enemy_striker = enemy


return file
