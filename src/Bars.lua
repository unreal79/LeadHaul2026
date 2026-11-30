-- Metal bar obstacles placed in the world with two-sided rendering and collision.
local file = {priority = 0}

Bars = {list = {}}


--- Creates a bars obstacle at the given tile, optionally rotated 90 degrees.
function Bars:new(x,z, rotated)
    local inst = Class:init(Bars, Entity, {x + .5, 0, z + .5})

    inst.rotated = rotated -- Whether the bars are rotated 90 degrees.
    inst.transparent = true -- Drawn after opaque entities, without depth writes.

    inst.model = mod_Bars:clone()
    inst.model:setTranslation(inst.x,inst.y,inst.z)
    inst:setAOOccluder(true) -- Solid surface: SSAO must see it, or the AO behind it shows through.

    inst.collisionBox = CollisionBox:new(inst.x,0,inst.z, 1,2,.25)
    inst.collisionBox:setCollisionFilter("world")
    inst.collisionBox.ignoreProjectiles = true -- Shots pass between the bars.

    if inst.rotated then
        inst.model:setRotation(0, math.rad(90), 0)

        local w = inst.collisionBox.w
        inst.collisionBox.w = inst.collisionBox.l
        inst.collisionBox.l = w
    end

    table.insert(Bars.list, inst)

    return inst
end


--- Removes the bars from the world and entity list.
function Bars.destroy(self)
    Entity.destroy(self)

    removeFromTable(Bars.list, self)
end


--- Draws the bars model with two-sided mesh culling.
function Bars.draw(self)
    lg.setMeshCullMode("none")
    self.model:draw()
    lg.setMeshCullMode("back")
end


--- Loads the bars mesh and texture asset.
function file:init()
    mod_Bars = g3d.newModel("assets/models/bars.obj",
        "assets/textures/bars.png",
        {2,0,2},
        nil,
        {.5,.5,.5}
    )
end


return file
