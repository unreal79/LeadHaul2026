-- Spot particle: exclamation mark shown above an enemy that has spotted the player.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 3,
    scale = .5
}


--- Initialises this particle when spawned.
function particle.init(self)
    self.anim = Animation:new(lg.newImage("assets/particles/playerSpotted.png"), 1 / self.timerDecrease)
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


particle_playerSpotted = particle


return file
