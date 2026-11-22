-- Blood splat particle: animated sprite that appears where blood is spilled.
local file = {priority = 0}

local particle = {
    timer = 1,
    timerDecrease = 1.8, -- rate at which the timer decreases per frame (for particles to finish)
    anim_play_time = 0.6, -- delay between animation frames
    scale = .75,
    -- blood_color = {1, 230/255, 90/255, 1}, -- OLD yellow blood
    blood_color = {136/255, 8/255, 8/255, 1},
}

local img_bloodSplat = lg.newImage("assets/particles/bloodSplat.png")
-- The texture must stay a BLACK mask on a transparent background: g3d.glsl adds
-- fillColor on top of it, so black renders exactly blood_color, while a white
-- mask would clamp the sum to white and never show the fill color.


--- Initialises this particle when spawned.
function particle.init(self)
    -- Per-instance animation: each splat swaps in the animation's frame model,
    -- so a shared animation would render every splat on one model.
    self.anim = Animation:new(img_bloodSplat, self.anim_play_time)
    self.sprite.model.fillColor = self.blood_color
    self.sprite.aoOccluder = true -- the geometry lives on its sprite (for SSAO occlusion)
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
