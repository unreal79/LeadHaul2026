-- Base class for all world objects; manages position, parent hierarchy, and the global entity list.
local file = {priority = 0}

Entity = {list = {}, aoOccluders = {}}


--- Creates a new entity at the given 3-D position and registers it in the global list.
function Entity:new(x,y,z)
    local inst = Class:init(Entity)

    inst.x = x or 0
    inst.y = y or 0
    inst.z = z or 0
    inst.parentOffset = {x = 0, y = 0, z = 0}

    table.insert(Entity.list, inst)

    return inst
end


--- Destroys every entity currently in the global list.
function Entity.destroyAll(self)
    while #Entity.list > 0 do
        for i, e in pairs(Entity.list) do
            e:destroy()
        end
    end
end


--- Returns the entity's current x, y, z position.
function Entity.getPos(self)
    return self.x,self.y,self.z
end


--- Sets the entity position, keeping the current value for any nil axis.
function Entity.setPos(self, x,y,z)
    self.x = x or self.x or 0
    self.y = y or self.y or 0
    self.z = z or self.z or 0
end


--- Translates the entity by the given delta.
function Entity.move(self, dx,dy,dz, steps)
    self.x = self.x + (dx or 0)
    self.y = self.y + (dy or 0)
    self.z = self.z + (dz or 0)
end


--- Returns the 2-D XZ distance to another entity.
function Entity.dist(self, other)
    return math.dist(self.x,self.z, other.x,other.z)
end


--- Attaches this entity to a parent and stores the positional offset.
function Entity.setParent(self, parent, offsetX,offsetY,offsetZ)
    self.parent = parent

    self.parentOffset.x = offsetX or self.parentOffset.x or 0
    self.parentOffset.y = offsetY or self.parentOffset.y or 0
    self.parentOffset.z = offsetZ or self.parentOffset.z or 0
end


--- Registers or unregisters this entity as a model-owning AO occluder.
function Entity.setAOOccluder(self, enabled)
    enabled = enabled == true
    if self.aoOccluder == enabled then
        return false
    end

    self.aoOccluder = enabled

    if self.model then
        self.model.aoOccluder = enabled
    end

    if enabled then
        table.insert(Entity.aoOccluders, self)
    else
        removeFromTable(Entity.aoOccluders, self)
    end

    g3d.invalidateAOOccluders()
    return true
end


--- Removes this entity from the global list.
function Entity.destroy(self)
    if self.aoOccluder then
        self:setAOOccluder(false)
    end

    for i,e in pairs(Entity.list) do
        if e == self then
            table.remove(Entity.list, i)
        end
    end

    -- update Entity list
    local list = {}
    for i,e in pairs(Entity.list) do
        list[i] = e
    end

    Entity.list = list
end


--- Moves this entity to its parent position plus the stored offset.
function Entity.updateToParent(self)
    if self.parent then
        self:setPos(
            self.parent.x + self.parentOffset.x,
            self.parent.y + self.parentOffset.y,
            self.parent.z + self.parentOffset.z
        )
    end
end


local function _updateEntities()
    for i, e in pairs(Entity.list) do
        if e.update and Game and Game.state == "playing" then
            e:update()
        end
        e:updateToParent()
    end
end


function file:update()
    _updateEntities()
end


local function _drawEntities()
    -- Opaque entities first so transparent surfaces can blend over them.
    for i, e in pairs(Entity.list) do
        if e.draw and not e.transparent then
            e:draw()
        end
    end

    -- Transparent entities last, blended over the already drawn scene.
    for i, e in pairs(Entity.list) do
        if e.draw and e.transparent then
            e:draw()
        end
    end
end


function file:draw()
    _drawEntities()
end


return file
