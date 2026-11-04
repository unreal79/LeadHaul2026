-- Deckhand enemy: wanders and fires a single projectile at the player.
local file = {priority = 0}


local enemy = {
    -- filePath = "assets/enemies/deckhand/",
    runAnim = lg.newImage("assets/enemies/deckhand/run.png"),
    idleAnim = lg.newImage("assets/enemies/deckhand/idle.png"),
    fireAnim = lg.newImage("assets/enemies/deckhand/fire.png"),
    fireAnticipationAnim = lg.newImage("assets/enemies/deckhand/fireAnticipation.png"),
    corpse = lg.newImage("assets/enemies/deckhand/corpse.png"),
    gib1 = lg.newImage("assets/enemies/deckhand/gibs/1.png"),
    gib2 = lg.newImage("assets/enemies/deckhand/gibs/2.png"),
    gib3 = lg.newImage("assets/enemies/deckhand/gibs/3.png"),

    w = .55,
    h = .65 * 2,

    health = 30,
    speed = .8,

    state = "wander",
    timer = 0,

    wanderTime = 1.5,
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

-- self.sprite:applyAnimation(self.runAnim)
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
                Projectile:new(projectile_deckhand,
                    self.projectileX,
                    -.22,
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

enemy_deckhand = enemy


return file
