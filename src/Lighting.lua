-- Dynamic point light manager: collects lights from Props, Projectiles, and Player each frame.
local file = {priority = 10}

local LightingClass = {}

local MAX_LIGHTS = 32

-- Ambient colour for the whole level (acts as scene-wide minimum brightness).
-- Adjust per level or per game state as desired.
AMBIENT_COLOR = {0.14, 0.13, 0.15}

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
    return inst
end


--- Returns a list of all candidate lights sorted closest-first to the player.
local function gatherLights()
    local lights = {}

    if not (Player and Player.x) then
        return lights
    end

    local cam          = Player.cam
    local player_x     = Player.x
    local player_y     = Player.y - (cam and cam.height or 0.5)
    local player_z     = Player.z

    -- Props: static warm decorative light
    for _, prop in pairs(Prop.list) do
        if prop.lightRadius and prop.lightRadius > 0 then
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
        local dx = proj.x - player_x
        local dz = proj.z - player_z
        lights[#lights + 1] = {
            x = proj.x, y = proj.y, z = proj.z,
            color  = proj.lightColor,
            radius = proj.lightRadius,
            dist2  = dx*dx + dz*dz,
        }
    end

    -- Player: weak carried light (lantern / muzzle glow)
    lights[#lights + 1] = {
        x = player_x, y = player_y, z = player_z,
        color  = Player.lightColor,
        radius = Player.lightRadius,
        dist2  = 0,
    }

    -- Keep only the MAX_LIGHTS closest lights (sorting is O(n log n), fast for <200 lights)
    table.sort(lights, function(a, b)
        return a.dist2 < b.dist2
    end)

    return lights
end


--- Gathers all active lights and uploads them to the g3d shader.
function LightingClass.update(self)
    local lights = gatherLights()
    local count  = math.min(#lights, MAX_LIGHTS)

    for i = 1, MAX_LIGHTS do
        if i <= count then
            local l = lights[i]
            _position[i] = {l.x, l.y, l.z}
            _color[i] = l.color
            _radii[i] = l.radius
        else
            _position[i] = {0, 0, 0}
            _color[i] = {0, 0, 0}
            _radii[i] = 0
        end
    end

    if self.shader:hasUniform("lightPositions") then
        self.shader:send("lightPositions", unpack(_position))
        self.shader:send("lightColors",    unpack(_color))
        self.shader:send("lightRadii",     unpack(_radii))
        self.shader:send("ambientLight",   self.ambientColor)
    end
end


--- Sends zeroed lighting data to the shader on startup.
function file:init()
    Lighting = LightingClass:new()

    Lighting.shader = g3d.shader
    if Lighting.shader:hasUniform("lightPositions") then
        Lighting.shader:send("lightPositions", unpack(_position))
        Lighting.shader:send("lightColors",    unpack(_color))
        Lighting.shader:send("lightRadii",     unpack(_radii))
        Lighting.shader:send("ambientLight",   Lighting.ambientColor)
    else
        error("Light shader does not have required light uniforms")
    end
end


--- Uploads current lights to the shader every frame.
function file:update()
    Lighting:update()
end


return file
