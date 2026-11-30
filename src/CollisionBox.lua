-- Axis-aligned bounding boxes with an optional regular-polygon footprint for physics and hit detection.
local file = {priority = 10}

CollisionBox = {list = {}, transformVersion = 0}

local BROAD_PHASE_CELL_SIZE = 1
local broadPhaseGrid = {}
local broadPhaseDirty = true
local broadPhaseList
local potentialBoxes = {}
local potentialQueryId = 0


local function getBroadPhaseBucket(grid, x,z, create)
    local row = grid[x]

    if not row and create then
        row = {}
        grid[x] = row
    end

    if row and not row[z] and create then
        row[z] = {}
    end

    return row and row[z]
end


--- Removes a box from every spatial-hash cell it currently occupies.
local function removeBroadPhaseEntry(box)
    local buckets = box.broadPhaseBuckets
    if not buckets then return end

    for i = 1, #buckets do
        local bucket = buckets[i]

        for j = #bucket, 1, -1 do
            if bucket[j] == box then
                table.remove(bucket, j)
                break
            end
        end
    end

    box.broadPhaseBuckets = nil
end


--- Inserts a box into every spatial-hash cell covered by its 2-D footprint.
local function insertBroadPhaseEntry(box)
    local minX = floor((box.x - box.w) / BROAD_PHASE_CELL_SIZE)
    local maxX = floor((box.x + box.w) / BROAD_PHASE_CELL_SIZE)
    local minZ = floor((box.z - box.l) / BROAD_PHASE_CELL_SIZE)
    local maxZ = floor((box.z + box.l) / BROAD_PHASE_CELL_SIZE)
    local buckets = {}

    for cellX = minX, maxX do
        for cellZ = minZ, maxZ do
            local bucket = getBroadPhaseBucket(broadPhaseGrid, cellX,cellZ, true)
            bucket[#bucket + 1] = box
            buckets[#buckets + 1] = bucket
        end
    end

    box.broadPhaseBuckets = buckets
    box.broadPhaseMinX,box.broadPhaseMaxX = minX,maxX
    box.broadPhaseMinZ,box.broadPhaseMaxZ = minZ,maxZ
    box.broadPhaseW,box.broadPhaseL = box.w,box.l
end


--- Updates a box's spatial-hash entry when its footprint crossed into new cells.
local function updateBroadPhaseEntry(box)
    if broadPhaseDirty or broadPhaseList ~= CollisionBox.list then
        return
    end

    local minX = floor((box.x - box.w) / BROAD_PHASE_CELL_SIZE)
    local maxX = floor((box.x + box.w) / BROAD_PHASE_CELL_SIZE)
    local minZ = floor((box.z - box.l) / BROAD_PHASE_CELL_SIZE)
    local maxZ = floor((box.z + box.l) / BROAD_PHASE_CELL_SIZE)

    if box.broadPhaseMinX == minX and box.broadPhaseMaxX == maxX and
            box.broadPhaseMinZ == minZ and box.broadPhaseMaxZ == maxZ then
        return
    end

    removeBroadPhaseEntry(box)
    insertBroadPhaseEntry(box)
end


--- Rebuilds the spatial hash after creation, destruction, or list replacement.
local function ensureBroadPhase()
    if not broadPhaseDirty and broadPhaseList == CollisionBox.list then
        return
    end

    broadPhaseGrid = {}
    broadPhaseList = CollisionBox.list

    for i = 1, #CollisionBox.list do
        local box = CollisionBox.list[i]
        box.broadPhaseOrder = i
        insertBroadPhaseEntry(box)
    end

    broadPhaseDirty = false
end


local function sortPotentialByListOrder(box1, box2)
    return box1.broadPhaseOrder < box2.broadPhaseOrder
end


--- Adds a 2-D SAT axis together with the polygon's support radius along it.
local function addPolygonAxis(axes, verts, ax, az)
    for i = 1, #axes do
        if axes[i].x * ax + axes[i].z * az > .9999 then
            return
        end
    end

    local r = 0

    for i = 1, #verts do
        r = max(r, verts[i].x * ax + verts[i].z * az)
    end

    table.insert(axes, {x = ax, z = az, r = r})
end


--- Creates an AABB centered at (x,y,z) with the given half-dimensions.
function CollisionBox:new(x,y,z, w,h,l)
    local inst = Class:init(CollisionBox, Entity, {x,y,z})

    inst.w = w * .5 -- Half-width of the box
    inst.h = h or .5 -- Half-height of the box
    inst.l = l or inst.w -- Half-length of the box
    if inst.l == l then inst.l = l * .5 end
    if inst.h == h then inst.h = h * .5 end

    inst.collisionFilter = nil
    inst.polygon = nil -- Optional regular-polygon cross-section used instead of the full square

    table.insert(CollisionBox.list, inst)
    broadPhaseDirty = true
    CollisionBox.transformVersion = CollisionBox.transformVersion + 1

    return inst
end


--- Sets the box position and updates its spatial-hash cells.
function CollisionBox.setPos(self, x,y,z)
    local oldX,oldY,oldZ = self.x,self.y,self.z

    Entity.setPos(self, x,y,z)
    if self.x ~= oldX or self.y ~= oldY or self.z ~= oldZ then
        CollisionBox.transformVersion = CollisionBox.transformVersion + 1
    end

    updateBroadPhaseEntry(self)
end


--- Moves the box and updates its spatial-hash cells.
function CollisionBox.move(self, dx,dy,dz)
    if (dx or 0) ~= 0 or (dy or 0) ~= 0 or (dz or 0) ~= 0 then
        CollisionBox.transformVersion = CollisionBox.transformVersion + 1
    end

    Entity.move(self, dx,dy,dz)
    updateBroadPhaseEntry(self)
end


--- Returns nearby boxes in the original CollisionBox list order for narrow-phase tests.
function CollisionBox.queryPotential(self)
    ensureBroadPhase()
    updateBroadPhaseEntry(self)

    for i = #potentialBoxes, 1, -1 do
        potentialBoxes[i] = nil
    end

    potentialQueryId = potentialQueryId + 1
    local minX = floor((self.x - self.w) / BROAD_PHASE_CELL_SIZE)
    local maxX = floor((self.x + self.w) / BROAD_PHASE_CELL_SIZE)
    local minZ = floor((self.z - self.l) / BROAD_PHASE_CELL_SIZE)
    local maxZ = floor((self.z + self.l) / BROAD_PHASE_CELL_SIZE)

    for cellX = minX, maxX do
        for cellZ = minZ, maxZ do
            local bucket = getBroadPhaseBucket(broadPhaseGrid, cellX,cellZ, false)

            if bucket then
                for i = 1, #bucket do
                    local other = bucket[i]

                    if other ~= self and other.broadPhaseQueryId ~= potentialQueryId then
                        other.broadPhaseQueryId = potentialQueryId
                        potentialBoxes[#potentialBoxes + 1] = other
                    end
                end
            end
        end
    end

    table.sort(potentialBoxes, sortPotentialByListOrder)
    return potentialBoxes
end


--- Returns true if the 3-D point lies inside this box.
function CollisionBox.inBounds(self, x,y,z)
    x = x or 0
    y = y or 0
    z = z or 0

    local w = self.w
    local h = self.h
    local l = self.l

    return self.x - w < x and
    self.x + w > x and
    self.y - h < y and
    self.y + h > y and
    self.z - l < z and
    self.z + l > z
end


--- Returns true if two collision boxes overlap on all three axes.
function CollisionBox.collides(box1, box2)
    return abs(box1.x - box2.x) < box1.w + box2.w and
    abs(box1.y - box2.y) < box1.h + box2.h and
    abs(box1.z - box2.z) < box1.l + box2.l
end


--- Pushes box1 out of box2 along the axis of least overlap; returns resolved position.
function CollisionBox.separate(box1, box2) -- box1 is assumed to be moveable unlike box2
    local x1, z1, w1, l1 = box1.x, box1.z, box1.w, box1.l
    local x2, z2, w2, l2 = box2.x, box2.z, box2.w, box2.l
    local rx, rz = x1, z1
    local diff = w2

    if CollisionBox.collides(box1, box2) then
        if (x1 + w1) - (x2 - w2) < diff then
            diff = (x1 + w1) - (x2 - w2)
            rx,rz = x2 - w1 - w2, z1
        end
        if (z1 + l1) - (z2 - l2) < diff then
            diff = (z1 + l1) - (z2 - l2)
            rx,rz = x1, z2 - l1 - l2
        end
        if (x2 + w2) - (x1 - w1) < diff then
            diff = (x2 + w2) - (x1 - w1)
            rx,rz = x2 + w1 + w2, z1
        end
        if (z2 + l2) - (z1 - l1) < diff then
            rx,rz = x1, z2 + l1 + l2
        end
    end

    return rx, box1.y, rz
end


--- Replaces the square footprint with a regular polygon inscribed in it for smoother sliding.
function CollisionBox.setPolygon(self, sides)
    sides = max(3, floor(sides or 12))

    local verts = {}
    local axes = {}
    local step = math.pi * 2 / sides

    for i = 1, sides do
        local ang = step * (i - 1)

        verts[i] = {x = cos(ang) * self.w, z = sin(ang) * self.l}
    end

    for i = 1, sides do
        local v1 = verts[i]
        local v2 = verts[i % sides + 1]
        local ex, ez = v2.x - v1.x, v2.z - v1.z
        local len = math.sqrt(ex * ex + ez * ez)

        addPolygonAxis(axes, verts, ez / len, -ex / len)
    end

    addPolygonAxis(axes, verts, 1, 0)
    addPolygonAxis(axes, verts, 0, 1)

    self.polygon = {sides = sides, w = self.w, l = self.l, verts = verts, axes = axes}
end


--- Returns the shortest push that moves this polygon out of an axis-aligned box, or nil.
function CollisionBox.pushPolygonOutOfBox(self, x,z, w,l)
    if self.polygon.w ~= self.w or self.polygon.l ~= self.l then
        self:setPolygon(self.polygon.sides)
    end

    local dx, dz = self.x - x, self.z - z
    local minOverlap = math.huge
    local pushX, pushZ = 0, 0

    for i = 1, #self.polygon.axes do
        local axis = self.polygon.axes[i]
        local dist = dx * axis.x + dz * axis.z
        local overlap = axis.r + w * abs(axis.x) + l * abs(axis.z) - abs(dist)

        if overlap <= 0 then
            return nil
        end

        if overlap < minOverlap then
            minOverlap = overlap
            local dir = dist < 0 and -1 or 1

            pushX = axis.x * overlap * dir
            pushZ = axis.z * overlap * dir
        end
    end

    return pushX, pushZ
end


--- Pushes this polygon box out of another collision box; returns the resolved position.
function CollisionBox.separatePolygon(self, box)
    if abs(self.y - box.y) < self.h + box.h then
        local px, pz = self:pushPolygonOutOfBox(box.x, box.z, box.w, box.l)

        if px ~= nil then
            return self.x + px, self.y, self.z + pz
        end
    end

    return self.x, self.y, self.z
end


--- Iteratively pushes this polygon out of occluded world tiles.
function CollisionBox.separateFromWorldPolygon(self)
    for pass = 1, 4 do
        local moved = false
        local x1, x2 = floor(self.x - self.w), floor(self.x + self.w)
        local z1, z2 = floor(self.z - self.l), floor(self.z + self.l)

        for tx = x1, x2 do
            for tz = z1, z2 do
                if World:isOccluded(tx + .5, tz + .5) then
                    local px, pz = self:pushPolygonOutOfBox(tx + .5, tz + .5, .5, .5)

                    if px ~= nil then
                        self:move(px, 0, pz)
                        moved = true
                    end
                end
            end
        end

        if not moved then
            break
        end
    end

    return self.x, self.y, self.z
end


--- Iteratively pushes this box out of occluded world geometry.
function CollisionBox.separateFromWorld(self)
    local step = .005
    local angStep = math.pi * 2 / 8

    for i = 1, 10 do
        for ang = angStep, math.pi * 2, angStep do
            local x = self.x + cos(ang) * self.w
            local z = self.z + sin(ang) * self.l

            if World:isOccluded(x,z) then
                self:move(cos(ang + math.pi) * step, 0, sin(ang + math.pi) * step)
            end
        end
    end

    return self.x, self.y, self.z
end


--- Resets the shot-skip flag and catches direct footprint changes in spatial broad phase.
function CollisionBox.update(self)
    self.skipOnShotThisFrame = false

    if self.broadPhaseW and (self.broadPhaseW ~= self.w or self.broadPhaseL ~= self.l) then
        CollisionBox.transformVersion = CollisionBox.transformVersion + 1
        self.broadPhaseW,self.broadPhaseL = self.w,self.l
    end

    updateBroadPhaseEntry(self)
end


--- Sets the filter tag used to categorise this box (e.g. "world").
function CollisionBox.setCollisionFilter(self, filter)
    self.collisionFilter = filter
    broadPhaseDirty = true
end


function CollisionBox.destroy(self)
    Entity.destroy(self)
    removeBroadPhaseEntry(self)
    removeFromTable(CollisionBox.list, self)
    broadPhaseDirty = true
    CollisionBox.transformVersion = CollisionBox.transformVersion + 1
end


return file
