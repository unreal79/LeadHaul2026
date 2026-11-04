-- Muzzle flash particle: brief sprite shown at the weapon muzzle when firing.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 4,
    scale = .5
}
local img_error = lg.newImage("assets/error.png") -- replaced for every gun muzzle flash sprite


--- Initialises this particle when spawned.
function particle.init(self)
    self.anim = Animation:new(img_error, 1 / self.timerDecrease)
end


--- Per-frame particle AI and behaviour update.
function particle.update(self)
    self.timer = max(0, self.timer - self.timerDecrease * hdt)

    self.anim:play()
    self.sprite:applyAnimation(self.anim)
end


particle_muzzleflash = particle


return file
