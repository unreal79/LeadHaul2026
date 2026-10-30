-- Blood splat particle: static decal that appears where blood is spilled.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 3,
    scale = .75
}

-- Shared animation (created once, reused by all instances)
local bloodSplatAnim = Animation:new(lg.newImage("assets/particles/bloodSplat.png"), 1 / 3)


--- Initialises this particle when spawned.
function particle.init(self)
    self.anim = bloodSplatAnim
    self.sprite.model.fillColor = {1, 230/255, 90/255, 1} -- blood color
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


particle_bloodsplat = particle


return file
