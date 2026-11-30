-- Draws low-cost flat ellipse shadows for grounded enemies and pickups.
local file = {priority = .05}

FlatShadow = {list = {}}

local shadowShader
local shadowMesh
local shadowCapacity = 0
local shadowVertices = {}
local SHADOW_Y = -.0025 -- Slightly below the ground to avoid z-fighting.
local DEFAULT_WIDTH = .8 -- Default shadow width in world units.
local DEFAULT_DEPTH = .4 -- Default shadow depth in world units.
local DEFAULT_OPACITY = .4 -- Default shadow opacity.

local shadowVertexFormat = {
    {"VertexPosition", "float", 3},
    {"VertexTexCoord", "float", 2},
    {"ShadowOpacity", "float", 1},
}

local verts = {
    {-.5,0,-.5, 0,0, 0,-1,0},
    {.5,0,-.5, 1,0, 0,-1,0},
    {.5,0,.5, 1,1, 0,-1,0},
    {-.5,0,.5, 0,1, 0,-1,0},
    {-.5,0,-.5, 0,0, 0,-1,0},
    {.5,0,.5, 1,1, 0,-1,0},
}


--- Creates a flat shadow attached to the given world entity.
function FlatShadow:new(owner, width,depth, opacity)
    local inst = Class:init(FlatShadow)

    inst.owner = owner
    inst.width = width or DEFAULT_WIDTH
    inst.depth = depth or DEFAULT_DEPTH
    inst.opacity = opacity or DEFAULT_OPACITY

    table.insert(FlatShadow.list, inst)

    return inst
end


--- Removes this shadow from the drawing list.
function FlatShadow.destroy(self)
    removeFromTable(FlatShadow.list, self)
end


--- Returns an opacity multiplier that avoids over-darkening AO contact shadows.
local function getAoOpacityMultiplier()
    if SSAO_enabled and SSAO and SSAO.enabled and SSAO.historyValid then
        return .75
    end

    return 1
end


--- Draws all visible shadows in one mesh without writing depth.
function FlatShadow.drawAll(self)
    if not shadowShader or #FlatShadow.list == 0 then
        return
    end

    local previousBlendMode,previousAlphaMode = lg.getBlendMode()
    local previousDepthMode,depthWrite = lg.getDepthMode()
    local previousShader = lg.getShader()
    local direction = Sprite and Sprite.dir or 0
    local directionCos,directionSin = cos(direction),sin(direction)
    local aoOpacity = getAoOpacityMultiplier()

    for i = #shadowVertices, 1, -1 do
        shadowVertices[i] = nil
    end

    for i = 1, #FlatShadow.list do
        local shadow = FlatShadow.list[i]
        local owner = shadow.owner
        local sprite = owner and owner.sprite

        if owner and not owner.destroyed and not (sprite and sprite.hidden) then
            local ownerX,ownerZ = owner.x,owner.z
            if sprite and sprite.model then
                ownerX,_,ownerZ = sprite.model:getRenderTranslation()
            end

            local radius = math.sqrt(
                shadow.width * shadow.width + shadow.depth * shadow.depth) * .5
            if g3d.camera.isSphereVisible(ownerX, SHADOW_Y, ownerZ, radius) then
                local opacity = shadow.opacity * aoOpacity

                for j = 1, #verts do
                    local vertex = verts[j]
                    local localX = vertex[1] * shadow.width
                    local localZ = vertex[3] * shadow.depth
                    local worldX = ownerX + directionCos * localX + directionSin * localZ
                    local worldZ = ownerZ - directionSin * localX + directionCos * localZ

                    shadowVertices[#shadowVertices + 1] = {
                        worldX,SHADOW_Y,worldZ,
                        vertex[4],vertex[5],
                        opacity,
                    }
                end
            end
        end
    end

    if #shadowVertices == 0 then
        return
    end

    if not shadowMesh or shadowCapacity < #shadowVertices then
        if shadowMesh then
            shadowMesh:release()
        end

        shadowMesh = lg.newMesh(shadowVertexFormat, #shadowVertices, "triangles", "dynamic")
        shadowCapacity = #shadowVertices
    end

    shadowMesh:setVertices(shadowVertices)
    shadowMesh:setDrawRange(1, #shadowVertices)

    lg.setBlendMode("alpha", "alphamultiply")
    lg.setDepthMode("lequal", false)
    lg.setShader(shadowShader)
        shadowShader:send("viewMatrix", g3d.camera.getRenderViewMatrix())
        shadowShader:send("projectionMatrix", g3d.camera.getRenderProjectionMatrix())
        shadowShader:send("isCanvasEnabled", lg.getCanvas() ~= nil)
        lg.draw(shadowMesh)
    lg.setShader(previousShader)

    lg.setDepthMode(previousDepthMode, depthWrite)
    lg.setBlendMode(previousBlendMode, previousAlphaMode)
end


--- Loads the flat-shadow shader.
function file:init()
    shadowShader = lg.newShader("assets/shaders/flat_shadow.glsl")
end


--- Draws shadows after the world and before billboard sprites.
function file:draw()
    FlatShadow:drawAll()
end


return file
