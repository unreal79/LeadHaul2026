-- Decorative billboard sprites sourced from the shared prop atlas texture.
local file = {priority = 0}

Prop = {
    list = {},
    atlas = pic_webp("assets/props/props.webp")
}


--- Builds a g3d quad using the prop atlas UV coordinates for the given grid cell.
local function buildModel(atlas, u,v)
    local img = Prop.atlas
    local uUnit = 1 / 8 -- 8 columns in the props.webp atlas
    local vUnit = 1 / 2 -- 2 rows in the props.webp atlas

    u = u * uUnit
    v = v * vUnit
    local nu = u + uUnit
    local nv = v + vUnit

    local verts = {
        {-.5, .5, 0, u,nv},
        {.5, .5, 0, nu,nv},
        {.5, -.5, 0, nu,v},
        {-.5, -.5, 0, u,v},
        {-.5, .5, 0, u,nv},
        {.5, -.5, 0, nu,v}
    }

    return g3d.newModel(verts, img)
end


--- Creates a prop sprite at the given tile; adds collision for ground-row entries.
function Prop:new(x,z, u,v)
    local inst = Class:init(Prop, Entity, {x + .5, 0, z + .5})

    inst.atlas = Prop.atlas

    inst.u = u
    inst.v = v

    inst.drawDist = 5

    inst.model = buildModel(inst.atlas, inst.u,inst.v)

    inst.sprite = Sprite:new(inst.atlas, inst.x,inst.y,inst.z)
    inst.sprite:setParent(inst)
    inst.sprite:applySpriteSheet({img = inst.atlas, model = inst.model})
    inst.model = inst.sprite.model

    if v == 0 then
        inst.collisionBox = CollisionBox:new(inst.x,inst.y,inst.z, .25,1,.25)
        inst.collisionBox:setParent(inst, 0,0,0)
        inst.collisionBox:setCollisionFilter("world")
    end

    inst.lightColor  = {0.4, 0.25, 0.0}
    inst.lightRadius = 2.0

    inst:setAOOccluder(true) -- Solid surface: SSAO must see it, or the AO behind it shows through.

    table.insert(Prop.list, inst)

    return inst
end


--- Removes the prop, its sprite, and optional collision box from the world.
function Prop.destroy(self)
    Entity.destroy(self)
    self.sprite:destroy()

    if self.collisionBox then
        self.collisionBox:destroy()
    end

    removeFromTable(Prop.list, self)
end


--- Stub for distance-based visibility culling.
function Prop.handleVis(self)
    --self.sprite.hidden = self:dist(Player) > self.drawDist
end


--- Runs per-frame prop updates.
function Prop.update(self)
    self:handleVis()
end


return file
