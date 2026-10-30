-- Explosion smoke particle: slower fading smoke sprite at the blast origin.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 1.3,
    scale = .5,
    riseSpeed = .5
}

local img_smoke = lg.newImage("assets/particles/explosionSmoke.png")


--- Initialises this particle when spawned.
function particle.init(self)
    self.anim = Animation:new(img_smoke, 1 / self.timerDecrease)
end


--- Per-frame particle AI and behaviour update.
function particle.update(self)
    self.timer = max(0, self.timer - self.timerDecrease * hdt)

    if self.timer < 1 then
        self.anim:play()
        self.sprite:applyAnimation(self.anim)
    end

    self:move(0, - self.riseSpeed * hdt, 0)

    if self.timer == 0 then
        self:destroy()
    end
end


particle_explosionSmoke = particle


return file
