-- Static bullet-hole decals batched into one dynamic mesh for walls, floors, and ceilings.
local file = {priority = .05}

BulletHoleDecals = {} -- Decal manager for projectiles and player weapon hits.
-- TODO: add normal mapping for bullet-hole decals.

local BulletHoleDecalClass = {}

local MAX_DECALS = 255
local SPRITE_COUNT = 8 -- sprites in the horizontal texture atlas
local VERTICES_PER_DECAL = 6
local DECAL_SIZE = .12 -- default decal size
local SURFACE_OFFSET = .003
local img_bullet_hole = pic_webp("assets/particles/bullet_holes.webp") -- horizontal atlas

local placeholderVerts = {
    {0,0,0, 0,0, 0,0,0},
    {0,0,0, 0,0, 0,0,0},
    {0,0,0, 0,0, 0,0,0},
    {0,0,0, 0,0, 0,0,0},
    {0,0,0, 0,0, 0,0,0},
    {0,0,0, 0,0, 0,0,0},
}


--- Creates a world-space quad oriented to the supplied surface normal.
local function buildDecalVertices(x,y,z, nx,ny,nz, frame, angle, size)
    local basisX,basisY,basisZ
    local upX,upY,upZ

    if abs(ny) > .5 then
        basisX,basisY,basisZ = 1,0,0
        upX,upY,upZ = 0,0,1
    elseif abs(nx) > .5 then
        basisX,basisY,basisZ = 0,0,1
        upX,upY,upZ = 0,1,0
    else
        basisX,basisY,basisZ = 1,0,0
        upX,upY,upZ = 0,1,0
    end

    local angleCos = cos(angle)
    local angleSin = sin(angle)
    local rightX = basisX * angleCos - upX * angleSin
    local rightY = basisY * angleCos - upY * angleSin
    local rightZ = basisZ * angleCos - upZ * angleSin
    local verticalX = basisX * angleSin + upX * angleCos
    local verticalY = basisY * angleSin + upY * angleCos
    local verticalZ = basisZ * angleSin + upZ * angleCos
    local half = size * .5

    x = x + nx * SURFACE_OFFSET
    y = y + ny * SURFACE_OFFSET
    z = z + nz * SURFACE_OFFSET

    local x1 = x - rightX * half + verticalX * half
    local y1 = y - rightY * half + verticalY * half
    local z1 = z - rightZ * half + verticalZ * half
    local x2 = x + rightX * half + verticalX * half
    local y2 = y + rightY * half + verticalY * half
    local z2 = z + rightZ * half + verticalZ * half
    local x3 = x + rightX * half - verticalX * half
    local y3 = y + rightY * half - verticalY * half
    local z3 = z + rightZ * half - verticalZ * half
    local x4 = x - rightX * half - verticalX * half
    local y4 = y - rightY * half - verticalY * half
    local z4 = z - rightZ * half - verticalZ * half
    local u1 = frame / SPRITE_COUNT
    local u2 = (frame + 1) / SPRITE_COUNT

    return {
        {x1,y1,z1, u1,1, nx,ny,nz},
        {x2,y2,z2, u2,1, nx,ny,nz},
        {x3,y3,z3, u2,0, nx,ny,nz},

        {x1,y1,z1, u1,1, nx,ny,nz},
        {x3,y3,z3, u2,0, nx,ny,nz},
        {x4,y4,z4, u1,0, nx,ny,nz},
    }
end


--- Creates the singleton decal manager and its preallocated GPU buffer.
function BulletHoleDecalClass:new()
    local inst = Class:init(BulletHoleDecalClass)

    inst.texture = img_bullet_hole
    inst.texture:setFilter("nearest", "nearest")
    inst.model = g3d.newModel(placeholderVerts, inst.texture)
    inst.model.mesh:release()
    inst.model.mesh = lg.newMesh(
        inst.model.vertexFormat,
        MAX_DECALS * VERTICES_PER_DECAL,
        "triangles",
        "dynamic"
    )
    inst.model.mesh:setTexture(inst.texture)
    inst.count = 0
    inst.nextSlot = 0

    return inst
end


--- Adds a centered decal to the supplied surface, replacing the oldest at capacity.
function BulletHoleDecalClass.add(self, x,y,z, nx,ny,nz, size)
    local length = math.sqrt(nx * nx + ny * ny + nz * nz)
    if length == 0 then return end

    nx,ny,nz = nx / length, ny / length, nz / length

    local frame = random(SPRITE_COUNT) - 1
    local angle = random() * math.pi * 2
    local verts = buildDecalVertices(x,y,z, nx,ny,nz, frame, angle, size or DECAL_SIZE)
    local startVertex = self.nextSlot * VERTICES_PER_DECAL + 1

    self.model.mesh:setVertices(verts, startVertex)
    self.nextSlot = (self.nextSlot + 1) % MAX_DECALS
    self.count = min(self.count + 1, MAX_DECALS)
    self.model.mesh:setDrawRange(1, self.count * VERTICES_PER_DECAL)
end


--- Removes every decal without reallocating the shared GPU buffer.
function BulletHoleDecalClass.clear(self)
    self.count = 0
    self.nextSlot = 0
end


--- Draws every active decal in one transparent, depth-tested batch.
function BulletHoleDecalClass.draw(self)
    if self.count == 0 then return end

    local previousDepthMode,depthWrite = lg.getDepthMode()

    lg.setDepthMode("lequal", false)
    lg.setMeshCullMode("none")
    self.model:draw()
    lg.setMeshCullMode("back")
    lg.setDepthMode(previousDepthMode, depthWrite)
end


--- Initializes the shared decal manager and GPU resources.
function file:init()
    BulletHoleDecals = BulletHoleDecalClass:new()
end


--- Draws the decal batch after world geometry and entities.
function file:draw()
    BulletHoleDecals:draw()
end


return file
