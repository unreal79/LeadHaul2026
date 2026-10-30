-- Enemy hit particle: brief spark flash shown when an enemy is damaged.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 4,
    scale = .5
}

local img_enemyHit = lg.newImage("assets/particles/enemyHit.png")


--- Initialises this particle when spawned.
function particle.init(self)
    self.anim = Animation:new(img_enemyHit, 1 / self.timerDecrease)
end


--- Per-frame particle AI and behaviour update.
function particle.update(self)
    self.timer = max(0, self.timer - self.timerDecrease * hdt)

    self.anim:play()
    self.sprite:applyAnimation(self.anim)

    if self.timer == 0 then
        self:destroy()
    end
end


particle_enemyHit = particle


return file
