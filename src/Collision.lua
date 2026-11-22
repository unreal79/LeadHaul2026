-- Ray-casting helpers for testing rays against world geometry and entity lists.
local file = {priority = 0}

Collision = {}


--- Creates a new Collision instance (used as a singleton).
function Collision:new()
    local inst = Class:init(Collision)
    return inst
end


--- Finds the first wall, floor, or ceiling crossed by a world segment.
function Collision.worldSurfaceHit(x1,y1,z1, x2,y2,z2)
    local dx,dy,dz = x2 - x1, y2 - y1, z2 - z1
    local hitTime = math.huge
    local hitNormalX,hitNormalY,hitNormalZ

    local function consider(time, nx,ny,nz)
        if time >= 0 and time <= 1 and time < hitTime then
            hitTime = time
            hitNormalX,hitNormalY,hitNormalZ = nx,ny,nz
        end
    end

    if y1 <= 0 and y2 > 0 and dy ~= 0 then
        consider((0 - y1) / dy, 0,-1,0)
    elseif y1 >= -1 and y2 < -1 and dy ~= 0 then
        consider((-1 - y1) / dy, 0,1,0)
    end

    if not World:isOccluded(x1,z1) and World:isOccluded(x2,z2) then
        local sampleOffset = .00001

        if floor(x1) ~= floor(x2) and dx ~= 0 then
            local boundary = dx > 0 and floor(x2) or floor(x2) + 1
            local time = (boundary - x1) / dx
            local sampleTime = min(1, time + sampleOffset)
            local sampleX = x1 + dx * sampleTime
            local sampleZ = z1 + dz * sampleTime

            if World:isOccluded(sampleX, sampleZ) then
                consider(time, dx > 0 and -1 or 1, 0,0)
            end
        end

        if floor(z1) ~= floor(z2) and dz ~= 0 then
            local boundary = dz > 0 and floor(z2) or floor(z2) + 1
            local time = (boundary - z1) / dz
            local sampleTime = min(1, time + sampleOffset)
            local sampleX = x1 + dx * sampleTime
            local sampleZ = z1 + dz * sampleTime

            if World:isOccluded(sampleX, sampleZ) then
                consider(time, 0,0, dz > 0 and -1 or 1)
            end
        end
    end

    if hitTime == math.huge then
        return nil
    end

    return x1 + dx * hitTime, y1 + dy * hitTime, z1 + dz * hitTime,
        hitNormalX,hitNormalY,hitNormalZ
end


--- Steps a ray through the world and returns the first hit position and surface normal.
function Collision.worldRay(x1,y1,z1, x2,y2,z2, step)
    local x,y,z = x1,y1,z1
    local dist = math.dist3D(x1,y1,z1, x2,y2,z2)
    local xStep = (x2 - x1) / dist * step
    local yStep = (y2 - y1) / dist * step
    local zStep = (z2 - z1) / dist * step

    for i = 0, dist, step do
        local previousX,previousY,previousZ = x,y,z

        x = x + xStep
        y = y + yStep
        z = z + zStep

        if World:isOccluded(x,z) or y < -1 or y > 0 then
            local hitX,hitY,hitZ, nx,ny,nz = Collision.worldSurfaceHit(
                previousX,previousY,previousZ,
                x,y,z
            )

            if hitX then
                return hitX,hitY,hitZ, nx,ny,nz
            end

            return x,y,z
        end
    end

    return x2, y2, z2
end


--- Steps a ray through an entity list and returns the first hit entity and position.
function Collision.entityRay(x1,y1,z1, x2,y2,z2, step, list)
    local x,y,z = x1,y1,z1
    local dist = math.dist3D(x1,y1,z1, x2,y2,z2)
    local xStep = (x2 - x1) / dist * step
    local yStep = (y2 - y1) / dist * step
    local zStep = (z2 - z1) / dist * step

    for i = 0, dist, step do
        x = x + xStep
        y = y + yStep
        z = z + zStep

        if y < -1 or y > 0 then
            return nil, x,y,z
        end

        for j, entity in pairs(list) do
            if entity.collisionBox:inBounds(x,y,z) and not entity.collisionBox.skipOnShotThisFrame then
                return entity, x,y,z
            end
        end
    end

    return nil, x2,y2,z2
end


--- Initializes the Collision singleton.
function file:init()
    Collision = Collision:new()
end


return file
