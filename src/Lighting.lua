-- Dynamic point light manager: collects lights from Props, Projectiles, and Player each frame.
local file = {priority = 10}

local LightingClass = {}

-- Pre-allocated arrays; always sent to the shader padded to MAX_LIGHTS.
local _position = {} -- Pre-allocated array for light positions.
local _color = {} -- Pre-allocated array for light colors.
local _radii = {} -- Pre-allocated array for light radii.

for i = 1, MAX_LIGHTS do
    _position[i] = {0, 0, 0}
    _color[i] = {0, 0, 0}
    _radii[i] = 0
end


--- Creates the Lighting singleton.
function LightingClass:new(ambient_color)
    local inst = Class:init(LightingClass)
    inst.ambientColor = ambient_color or AMBIENT_COLOR
    inst.disabledAmbientColor = {
        inst.ambientColor[1] * 4,
        inst.ambientColor[2] * 4,
        inst.ambientColor[3] * 4,
    }
    return inst
end


--- Returns a list of all candidate lights sorted closest-first to the player.
local function gatherLights()
    local lights = {}

    if not (Player and Player.x) then
        return lights
    end

    local player_x,player_y,player_z = g3d.camera.getRenderPosition()

    -- Props emit static warm decorative light
    for _, prop in pairs(Prop.list) do
        if prop.lightRadius and prop.lightRadius > 0 and
                g3d.camera.isSphereVisible(prop.x,prop.y,prop.z, prop.lightRadius) then
            local dx = prop.x - player_x
            local dz = prop.z - player_z
            lights[#lights + 1] = {
                x = prop.x, y = prop.y, z = prop.z,
                color  = prop.lightColor,
                radius = prop.lightRadius,
                dist2  = dx*dx + dz*dz,
            }
        end
    end

    -- Projectiles: moving glowing light (color set per-projectile in Projectile:new)
    for _, proj in pairs(Projectile.list) do
        local x,y,z = proj.x,proj.y,proj.z
        if proj.sprite and proj.sprite.model then
            x,y,z = proj.sprite.model:getRenderTranslation()
        end
        if proj.lightRadius and proj.lightRadius > 0 and
                g3d.camera.isSphereVisible(x,y,z, proj.lightRadius) then
            local dx = x - player_x
            local dz = z - player_z
            lights[#lights + 1] = {
                x = x, y = y, z = z,
                color  = proj.lightColor,
                radius = proj.lightRadius,
                dist2  = dx*dx + dz*dz,
            }
        end
    end

    -- Player: weak carried light (lantern / muzzle glow)
    if Player.lightRadius and Player.lightRadius > 0 then
        lights[#lights + 1] = {
            x = player_x, y = player_y, z = player_z,
            color  = Player.lightColor,
            radius = Player.lightRadius,
            dist2  = 0,
        }
    end

    -- Keep only the MAX_LIGHTS closest lights (sorting is O(n log n), fast for <200 lights)
    table.sort(lights, function(a, b)
        return a.dist2 < b.dist2
    end)

    return lights
end


--- Gathers all active lights and uploads them to the g3d shader.
function LightingClass.update(self)
    local lights = {}
    local count = 0
    if lighting_enabled then
        lights = gatherLights()
        count = math.min(#lights, MAX_LIGHTS)
    else
        lights = {}
        count = 0
    end
    for i = 1, count do
        local light = lights[i]
        local position = _position[i]
        local color = _color[i]

        position[1],position[2],position[3] = light.x,light.y,light.z
        color[1],color[2],color[3] = light.color[1],light.color[2],light.color[3]
        _radii[i] = light.radius
    end

    if self.shader:hasUniform("lightPositions") then
        g3d.sendUniform("lightPositions", unpack(_position))
        g3d.sendUniform("lightColors", unpack(_color))
        g3d.sendUniform("lightRadii", unpack(_radii))
        g3d.sendUniform("activeLightCount", count)
        g3d.sendUniform("ambientLight",
            lighting_enabled and self.ambientColor or self.disabledAmbientColor)
        g3d.sendUniform("fogDensity", fog_enabled and FOG_DENSITY or 0)
    end
end


--- Sends zeroed lighting data to the g3d shader on startup.
function file:init()
    Lighting = LightingClass:new()
    Lighting.shader = g3d.shader

    if Lighting.shader:hasUniform("lightPositions") then
        g3d.sendUniform("lightPositions", unpack(_position))
        g3d.sendUniform("lightColors", unpack(_color))
        g3d.sendUniform("lightRadii", unpack(_radii))
        g3d.sendUniform("activeLightCount", 0)
        g3d.sendUniform("ambientLight", Lighting.ambientColor)
        g3d.sendUniform("fogColor", FOG_COLOR)
        g3d.sendUniform("fogNear", FOG_NEAR)
        g3d.sendUniform("fogFar", FOG_FAR)
        g3d.sendUniform("fogDensity", FOG_DENSITY)
    else
        error("Light shader does not have required light uniforms")
    end
end


return file
