-- Generic particles with deferred reuse of particle-owned animation playback state.
local file = {priority = .1}

Particle = {list = {}}

local img_invis = lg.newImage("assets/invis.png")
local releasedAnimations = {}


--- Creates a particle from an object definition with velocity and optional animation.
function Particle:new(object, x,y,z, xv,yv,zv, anim)
    local inst = Class:init(Particle, Entity, {x,y,z})

    inst.velocity = {x = xv or 0, y = yv or 0, z = zv or 0}

    inst.object = object

    for key, value in pairs(object) do
        if type(value) ~= "function" then
            inst[key] = value
        end
    end

    inst.scale = inst.scale or 1

    inst.sprite = Sprite:new(inst.img or img_invis, x,y,z, inst.scale, true)
    inst.sprite:setParent(inst)

    inst.object.init(inst)

    inst.ownsAnimation = inst.anim ~= nil
    inst.anim = inst.anim or anim
    inst.destroyed = false

    if inst.anim then
        inst.anim:setLooping(false)
    end

    table.insert(Particle.list, inst)

    return inst
end


--- Hides the particle sprite when its internal timer exceeds 1.
function Particle.hideAtHighTimer(self)
    if self.timer > 1 then
        self.sprite:hide()
    else
        self.sprite:reveal()
    end
end


--- Runs per-frame particle visibility check and object-specific update.
function Particle.update(self)
    self:hideAtHighTimer()

    self.object.update(self)
end


--- Removes the particle and defers owned animation-state reuse until its update returns.
function Particle.destroy(self)
    if self.destroyed then return end
    self.destroyed = true

    Entity.destroy(self)
    self.sprite:destroy()
    removeFromTable(Particle.list, self)

    if self.ownsAnimation and self.anim then
        releasedAnimations[#releasedAnimations + 1] = self
        self.ownsAnimation = false
    end
end


function file:init()
end


--- Releases completed particle playback state after all entity updates finish.
function file:update()
    for i = #releasedAnimations, 1, -1 do
        local particle = releasedAnimations[i]
        local animation = particle.anim

        if animation then
            Animation.release(animation)
            particle.anim = nil
        end

        releasedAnimations[i] = nil
    end
end


return file
