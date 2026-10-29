-- Dynamic point light manager: collects lights from Props, Projectiles, and Player each frame.
local file = {priority = 10}

local LightingClass = {}

local MAX_LIGHTS = 64

-- Ambient colour for the whole level (acts as scene-wide minimum brightness).
-- Adjust per level or per game state as desired.
LightingClass.ambientColor = {0.145, 0.140, 0.152}

-- Pre-allocated arrays; always sent to the shader padded to MAX_LIGHTS.
local _pos   = {}
local _col   = {}
local _radii = {}

for i = 1, MAX_LIGHTS do
    _pos[i]   = {0, 0, 0}
    _col[i]   = {0, 0, 0}
    _radii[i] = 0
end


--- Creates the Lighting singleton.
function LightingClass:new()
    local inst = Class:init(LightingClass)
    inst.ambientColor = LightingClass.ambientColor
    return inst
end


--- Returns a list of all candidate lights sorted closest-first to the player.
local function gatherLights()
    local lights = {}

    if not (Player and Player.x) then return lights end

    local cam    = Player.cam
    local px     = Player.x
    local py     = Player.y - (cam and cam.height or 0.5)
    local pz     = Player.z

    -- Props: static warm decorative light
    for _, prop in pairs(Prop.list) do
        if prop.lightRadius and prop.lightRadius > 0 then
            local dx = prop.x - px
            local dz = prop.z - pz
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
        local dx = proj.x - px
        local dz = proj.z - pz
        lights[#lights + 1] = {
            x = proj.x, y = proj.y, z = proj.z,
            color  = proj.lightColor,
            radius = proj.lightRadius,
            dist2  = dx*dx + dz*dz,
        }
    end

    -- Player: weak carried light (lantern / muzzle glow)
    lights[#lights + 1] = {
        x = px, y = py, z = pz,
        color  = {0.65, 0.62, 0.75},
        radius = 2.5,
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
            _pos[i]   = {l.x, l.y, l.z}
            _col[i]   = l.color
            _radii[i] = l.radius
        else
            _pos[i]   = {0, 0, 0}
            _col[i]   = {0, 0, 0}
            _radii[i] = 0
        end
    end

    local shader = g3d.shader
    if shader:hasUniform("lightPositions") then
        shader:send("lightPositions", unpack(_pos))
        shader:send("lightColors",    unpack(_col))
        shader:send("lightRadii",     unpack(_radii))
        shader:send("ambientLight",   LightingClass.ambientColor)
    end
end


--- Sends zeroed lighting data to the shader on startup.
function file:init()
    Lighting = LightingClass:new()

    local shader = g3d.shader
    if shader:hasUniform("lightPositions") then
        shader:send("lightPositions", unpack(_pos))
        shader:send("lightColors",    unpack(_col))
        shader:send("lightRadii",     unpack(_radii))
        print(tostring(LightingClass.ambientColor))
        shader:send("ambientLight",   LightingClass.ambientColor)
    end
end


--- Uploads current lights to the shader every frame.
function file:update()
    LightingClass:update()
end


return file
