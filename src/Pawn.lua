-- Mobile character base with a collision box and multi-step environment collision.
local file = {priority = 0}

Pawn = {list = {}}


--- Creates a pawn with a world-filter collision box at the given position.
function Pawn:new(x,y,z, w,h)
    local inst = Class:init(Pawn, Entity, {x,y,z})

    w,h = w or .1, h or (0.7 * 2)
    inst.collisionBox = CollisionBox:new(inst.x,inst.y,inst.z, w,h,w)
    inst.collisionBox:setParent(inst, 0,0,0)
    inst.collisionBox:setCollisionFilter("world")

    inst.moveSteps = 8

    table.insert(Pawn.list, inst)

    return inst
end


--- Moves the pawn and its collision box to the given position.
function Pawn.setPos(self, x,y,z)
    Entity.setPos(self, x,y,z)
    self.collisionBox:setPos(x,y,z)
end


--- Resolves overlaps with nearby world-filter collision boxes and world geometry.
function Pawn.collideWithEnvironment(self)
    local box = self.collisionBox
    local isPolygon = box.polygon ~= nil
    local checkedOrder = 0

    while true do
        local potential = box:queryPotential()
        local moved = false
        local checked = false

        for i = 1, #potential do
            local other = potential[i]

            if other.broadPhaseOrder > checkedOrder then
                checkedOrder = other.broadPhaseOrder
                checked = true

                if other.collisionFilter == "world" then
                    local beforeX,beforeY,beforeZ = box.x,box.y,box.z
                    local x,y,z

                    if isPolygon then
                        x,y,z = box:separatePolygon(other)
                    else
                        x,y,z = box:separate(other)
                    end

                    self:setPos(x,y,z)
                    box:setPos(x,y,z)

                    if box.x ~= beforeX or box.y ~= beforeY or box.z ~= beforeZ then
                        moved = true
                        break
                    end
                end
            end
        end

        if not checked or not moved then
            break
        end
    end

    local x,y,z

    if isPolygon then
        x,y,z = box:separateFromWorldPolygon()
    else
        x,y,z = box:separateFromWorld()
    end

    self:setPos(x,y,z)
end


--- Runs per-frame environment collision resolution.
function Pawn.update(self)
    self:collideWithEnvironment()
end


--- Moves the pawn in small sub-steps to prevent tunnelling through geometry.
function Pawn.move(self, x,y,z)
    x = x / self.moveSteps
    y = y / self.moveSteps
    z = z / self.moveSteps

    for i = 1, self.moveSteps do
        Entity.move(self, x,y,z)
        self.collisionBox:move(x,y,z)

        self:collideWithEnvironment()
    end
end


--- Removes the pawn and its collision box from the world.
function Pawn.destroy(self)
    Entity.destroy(self)

    self.collisionBox:destroy()

    removeFromTable(Pawn.list, self)
end


return file
