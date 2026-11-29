-- Charge rifle weapon: penetrating fire with a fading, collision-free visual beam.
local file = {priority = .06}

local BEAM_SIDES = 8
local DEFAULT_BEAM_LIFETIME = 2
local DEFAULT_BEAM_WIDTH = .008
local DEFAULT_BEAM_START_COLOR = {1,.18,.015}
local DEFAULT_BEAM_END_COLOR = {.08,1,.12}

local beamShader
local beamModel
local beams = {}

mod_chargerifle = g3d.newModel(
    "assets/models/chargerifle.obj",
    "assets/textures/chargerifle.png",
    {2,0,2},
    nil,
    {.00075,.00075,.00075}
)

local weapon = {
    name = "Chargerifle",
    model = mod_chargerifle,
    index = 4,
    ammoIndex = 3, -- energy
    ammoCost = 10,
    damage = 50,
    attackTimerMax = .65,
    kick = 2.2,
    aimOffset = 0,
    shotCount = 1,
    chargeTime = .45,
    penetrating = true,
    beam = {
        lifetime = 2, -- seconds the beam remains visible, slowly fading over time
        width = .006,
        glowWidth = .018,
        verticalOffset = .03, -- vertical offset applied to the beam's start position relative to the muzzle
        startColor = {1, .18, .015}, -- color of the beam at its beginning time
        endColor = {.08, 1, .12}, -- color of the beam at its final time
    },
    muzzleFlash = Animation:new("assets/muzzleFlashes/chargerifle.png", .2),
    muzzleOffset = .004,
    muzzleFlashTime = 1.25,
    sound = Sound:new("assets/audio/chargerifle.wav", 1, 0,0,0),
    chargeSound = Sound:new("assets/audio/charge.wav", 1, 0,0,0),
    crosshair = {
        img = lg.newImage("assets/hud/crosshairChargerifle.png"),
        count = 4,
        angPosOffset = rad(45),
        angRotOffset = math.pi,
        posOffset = 3
    },
}


--- Builds a unit-length, eight-sided beam mesh around the local X axis.
local function createBeamVertices()
    local vertices = {}

    for i = 0, BEAM_SIDES - 1 do
        local startAngle = i / BEAM_SIDES * math.pi * 2
        local endAngle = (i + 1) / BEAM_SIDES * math.pi * 2
        local startY,startZ = cos(startAngle),sin(startAngle)
        local endY,endZ = cos(endAngle),sin(endAngle)

        table.insert(vertices, {0,startY,startZ, 0,0, 0,startY,startZ})
        table.insert(vertices, {1,startY,startZ, 1,0, 0,startY,startZ})
        table.insert(vertices, {1,endY,endZ, 1,1, 0,endY,endZ})
        table.insert(vertices, {0,startY,startZ, 0,0, 0,startY,startZ})
        table.insert(vertices, {1,endY,endZ, 1,1, 0,endY,endZ})
        table.insert(vertices, {0,endY,endZ, 0,1, 0,endY,endZ})
    end

    return vertices
end


--- Returns a quaternion that rotates the local X axis onto a normalised direction.
local function getBeamRotation(dx,dy,dz)
    local dot = max(-1, min(1, dx))

    if dot > .99999 then
        return {0,0,0,1}
    end

    if dot < -.99999 then
        return {0,0,1,0}
    end

    local axisLength = math.sqrt(dy * dy + dz * dz)
    local halfAngle = math.acos(dot) * .5
    local halfSin = sin(halfAngle) / axisLength

    return {0,-dz * halfSin,dy * halfSin,cos(halfAngle)}
end


--- Creates a fixed, collision-free beam between two world positions.
local function createBeam(startX,startY,startZ, endX,endY,endZ)
    local dx,dy,dz = endX - startX,endY - startY,endZ - startZ
    local length = math.sqrt(dx * dx + dy * dy + dz * dz)
    if length <= .0001 then
        return
    end

    local config = weapon.beam
    local beam = {
        start = {startX,startY,startZ},
        length = length,
        rotation = getBeamRotation(dx / length,dy / length,dz / length),
        width = config.width or DEFAULT_BEAM_WIDTH,
        glowWidth = config.glowWidth or (config.width or DEFAULT_BEAM_WIDTH) * 3,
        lifetime = config.lifetime or DEFAULT_BEAM_LIFETIME,
        age = 0,
        startColor = config.startColor or DEFAULT_BEAM_START_COLOR,
        endColor = config.endColor or DEFAULT_BEAM_END_COLOR,
    }

    table.insert(beams, beam)
end


--- Converts the view-model muzzle offset into a world-space position below the camera.
function weapon.getMuzzlePosition(self, vx,vy,vz)
    local camera = g3d.camera
    local eyeX,eyeY,eyeZ = camera.position[1],camera.position[2],camera.position[3]
    local offset = ViewModel and ViewModel.offset or {x = 0,y = 0,z = 0}
    local forwardOffset = offset.x + (self.muzzleOffset or 0)
    local upX,upY,upZ = camera.up[1],camera.up[2],camera.up[3]
    local upLength = math.sqrt(upX * upX + upY * upY + upZ * upZ)

    if upLength == 0 then
        return eyeX + vx * forwardOffset,eyeY + vy * forwardOffset,eyeZ + vz * forwardOffset
    end

    local downX,downY,downZ = -upX / upLength,-upY / upLength,-upZ / upLength
    local rightX,rightY,rightZ = vy * upZ - vz * upY,vz * upX - vx * upZ,vx * upY - vy * upX
    local rightLength = math.sqrt(rightX * rightX + rightY * rightY + rightZ * rightZ)

    if rightLength == 0 then
        return eyeX + vx * forwardOffset,eyeY + vy * forwardOffset,eyeZ + vz * forwardOffset
    end

    local downOffset = offset.y + (self.beam.verticalOffset or 0)
    local rightOffset = -offset.z
    rightX,rightY,rightZ = rightX / rightLength,rightY / rightLength,rightZ / rightLength

    return
        eyeX + vx * forwardOffset + downX * downOffset + rightX * rightOffset,
        eyeY + vy * forwardOffset + downY * downOffset + rightY * rightOffset,
        eyeZ + vz * forwardOffset + downZ * downOffset + rightZ * rightOffset
end


--- Spawns this shot's visual beam up to the nearest wall, floor, or ceiling.
function weapon.onShot(self, startX,startY,startZ, vx,vy,vz, step)
    local range = self.beam.range or
        max(World.occlusionMap:getWidth(), World.occlusionMap:getHeight()) * 1.5
    local hitX,hitY,hitZ = Collision.worldRay(
        startX,startY,startZ,
        startX + vx * range,startY + vy * range,startZ + vz * range,
        step
    )
    local muzzleX,muzzleY,muzzleZ = self:getMuzzlePosition(vx,vy,vz)
    local surfaceX,surfaceY,surfaceZ = Collision.worldRay(
        muzzleX,muzzleY,muzzleZ,
        hitX,hitY,hitZ,
        step
    )

    createBeam(muzzleX,muzzleY,muzzleZ, surfaceX,surfaceY,surfaceZ)
end


--- Removes active charge-rifle beams during level transitions.
function weapon.clearBeams(self)
    for i = #beams, 1, -1 do
        table.remove(beams, i)
    end
end


--- Loads the beam shader and reusable unit-length mesh.
function file:init()
    beamShader = lg.newShader("assets/shaders/beam.glsl")
    beamModel = g3d.newModel(createBeamVertices(), nil)
end


--- Advances active beam lifetimes while gameplay is running.
function file:update()
    if Game.state ~= "playing" then
        return
    end

    for i = #beams, 1, -1 do
        local beam = beams[i]
        beam.age = min(beam.lifetime, beam.age + hdt)

        if beam.age >= beam.lifetime then
            table.remove(beams, i)
        end
    end
end


--- Draws every active beam as an emissive core with a wider transparent glow.
function file:draw()
    if not beamShader or not beamModel or #beams == 0 then
        return
    end

    local previousBlendMode,previousAlphaMode = lg.getBlendMode()
    local previousDepthMode,depthWrite = lg.getDepthMode()
    local previousCullMode = lg.getMeshCullMode()

    lg.setBlendMode("add", "alphamultiply")
    lg.setDepthMode("lequal", false)
    lg.setMeshCullMode("none")

    for _, beam in ipairs(beams) do
        local progress = min(1, beam.age / beam.lifetime)
        local easedProgress = progress * progress * (3 - 2 * progress)
        local opacity = 1 - easedProgress
        local color = {
            beam.startColor[1] + (beam.endColor[1] - beam.startColor[1]) * easedProgress,
            beam.startColor[2] + (beam.endColor[2] - beam.startColor[2]) * easedProgress,
            beam.startColor[3] + (beam.endColor[3] - beam.startColor[3]) * easedProgress,
        }

        beamShader:send("beamColor", color)
        beamShader:send("beamOpacity", opacity * .22)
        beamModel:setTransform(beam.start, beam.rotation,
            {beam.length,beam.glowWidth,beam.glowWidth})
        beamModel:draw(beamShader, false)

        beamShader:send("beamOpacity", opacity)
        beamModel:setTransform(beam.start, beam.rotation,
            {beam.length,beam.width,beam.width})
        beamModel:draw(beamShader, false)
    end

    lg.setMeshCullMode(previousCullMode)
    lg.setDepthMode(previousDepthMode, depthWrite)
    lg.setBlendMode(previousBlendMode, previousAlphaMode)
end


weapon_chargerifle = weapon


return file
