-- Draws low-cost flat ellipse shadows for grounded enemies and pickups.
local file = {priority = .05}

FlatShadow = {list = {}}

local shadowShader
local shadowModel
local SHADOW_Y = -.0025 -- Slightly below the ground to avoid z-fighting.
local DEFAULT_WIDTH = .8 -- Default shadow width in world units.
local DEFAULT_DEPTH = .4 -- Default shadow depth in world units.
local DEFAULT_OPACITY = .4 -- Default shadow opacity.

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


--- Draws all visible shadows without writing depth or affecting the world normal map.
function FlatShadow.drawAll(self)
    if not shadowModel or not shadowShader or #FlatShadow.list == 0 then
        return
    end

    local previousBlendMode,previousAlphaMode = lg.getBlendMode()
    local previousDepthMode,depthWrite = lg.getDepthMode()
    local direction = Sprite and Sprite.dir or 0
    local aoOpacity = getAoOpacityMultiplier()

    lg.setBlendMode("alpha", "alphamultiply")
    lg.setDepthMode("lequal", false)

    for _, shadow in pairs(FlatShadow.list) do
        local owner = shadow.owner
        local sprite = owner and owner.sprite

        if owner and not owner.destroyed and not (sprite and sprite.hidden) then
            local ownerX,ownerZ = owner.x,owner.z
            if sprite and sprite.model then
                ownerX,_,ownerZ = sprite.model:getRenderTranslation()
            end

            shadowModel:setTransform(
                {ownerX, SHADOW_Y, ownerZ},
                {0, direction, 0},
                {shadow.width, 1, shadow.depth}
            )
            shadowShader:send("shadowOpacity", shadow.opacity * aoOpacity)
            shadowModel:draw(shadowShader, false)
        end
    end

    lg.setDepthMode(previousDepthMode, depthWrite)
    lg.setBlendMode(previousBlendMode, previousAlphaMode)
end


--- Loads the flat-shadow shader and reusable floor quad.
function file:init()
    shadowShader = lg.newShader("assets/shaders/flat_shadow.glsl")
    shadowModel = g3d.newModel(verts, nil)
end


--- Draws shadows after the world and before billboard sprites.
function file:draw()
    FlatShadow:drawAll()
end


return file
