-- Ray-casting helpers for testing rays against world geometry and entity lists.
local file = {priority = 0}

Collision = {}

local AI_RAY_STEP = .15


--- Returns true when one entity in the list contains the sampled point.
local function listContainsPoint(list, x,y,z)
    if not list then return false end

    for i = 1, #list do
        local entity = list[i]
        local box = entity and entity.collisionBox

        if box and not box.skipOnShotThisFrame and box:inBounds(x,y,z) then
            return true
        end
    end

    return false
end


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


--- Returns true when one sampled pass remains clear of world geometry and both lists.
function Collision.isSegmentClear(x1,y1,z1, x2,y2,z2, list1,list2, hitTolerance)
    local targetDistance = math.dist3D(x1,y1,z1, x2,y2,z2)
    if targetDistance <= .0001 then return true end

    local x,y,z = x1,y1,z1
    local xStep = (x2 - x1) / targetDistance * AI_RAY_STEP
    local yStep = (y2 - y1) / targetDistance * AI_RAY_STEP
    local zStep = (z2 - z1) / targetDistance * AI_RAY_STEP
    local worldDone = false
    local list1Done = not list1 or #list1 == 0
    local list2Done = not list2 or #list2 == 0
    hitTolerance = hitTolerance or 0

    for i = 0, targetDistance, AI_RAY_STEP do
        local previousX,previousY,previousZ = x,y,z

        x = x + xStep
        y = y + yStep
        z = z + zStep

        local outsideRoom = y < -1 or y > 0

        if not worldDone and (World:isOccluded(x,z) or outsideRoom) then
            local hitX,hitY,hitZ = Collision.worldSurfaceHit(
                previousX,previousY,previousZ,
                x,y,z
            )
            local hitDistance

            if hitX then
                hitDistance = math.dist3D(x1,y1,z1, hitX,hitY,hitZ)
            else
                hitDistance = math.dist3D(x1,y1,z1, x,y,z)
            end

            if targetDistance > hitDistance + hitTolerance then
                return false
            end
            worldDone = true
        end

        if not list1Done then
            if outsideRoom then
                list1Done = true
            elseif listContainsPoint(list1, x,y,z) then
                if targetDistance >
                        math.dist3D(x1,y1,z1, x,y,z) + hitTolerance then
                    return false
                end
                list1Done = true
            end
        end

        if not list2Done then
            if outsideRoom then
                list2Done = true
            elseif listContainsPoint(list2, x,y,z) then
                if targetDistance >
                        math.dist3D(x1,y1,z1, x,y,z) + hitTolerance then
                    return false
                end
                list2Done = true
            end
        end

        if worldDone and list1Done and list2Done then
            return true
        end
    end

    return true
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
            if entity.collisionBox:inBounds(x,y,z) and
                    not entity.collisionBox.skipOnShotThisFrame then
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
