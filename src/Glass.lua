-- Transparent glass pane obstacle with two-sided rendering and world collision.
local file = {priority = 0}

Glass = {list = {}}


--- Creates a glass pane at the given tile, optionally rotated 90 degrees.
function Glass:new(x,z, rotated)
    local inst = Class:init(Glass, Entity, {x + .5, 0, z + .5})

    inst.rotated = rotated
    inst.transparent = true -- Drawn after opaque entities, without depth writes.

    inst.model = mod_glass:clone()
    inst.model:setTranslation(inst.x, inst.y, inst.z)

    inst.collisionBox = CollisionBox:new(inst.x,0,inst.z, 1,2,.25)
    inst.collisionBox:setCollisionFilter("world")

    if inst.rotated then
        inst.model:setRotation(0, math.rad(90), 0)

        local w = inst.collisionBox.w
        inst.collisionBox.w = inst.collisionBox.l
        inst.collisionBox.l = w
    end

    table.insert(Glass.list, inst)

    return inst
end


--- Removes the glass from the world and entity list.
function Glass.destroy(self)
    Entity.destroy(self)

    removeFromTable(Glass.list, self)
end


--- Draws the glass model with two-sided culling and without writing depth.
function Glass.draw(self)
    lg.setMeshCullMode("none")
    lg.setDepthMode("lequal", false) -- Transparent surface must not occlude what is behind it.
    self.model:draw()
    lg.setDepthMode("lequal", true)
    lg.setMeshCullMode("back")
end


--- Loads the glass mesh and texture asset, stretching the texture over the whole pane.
function file:init()
    local verts = g3d.loadObj("assets/models/glass.obj", false, false, true)

    mod_glass = g3d.newModel(
        verts,
        "assets/textures/glass.png",
        {2,0,2},
        nil,
        {.5,.5,.5}
    )
end


return file
