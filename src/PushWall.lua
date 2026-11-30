-- Secret push-walls that slide away when the player interacts with them.
local file = {priority = .1}

PushWall = {list = {}}

local wallMovingSound = la.newSource("assets/audio/wallmoving.wav", "static")


--- Builds a 6-sided wall mesh from the tile's current texture atlas entry.
function PushWall.buildModel(self, u,v)
    local texture = World.textureAtlas
    local verts = {}
    local x,z = -.5,-.5

    verts = MeshBuilder:buildWallNorth(verts, x,z, 1, u,v)
    verts = MeshBuilder:buildWallSouth(verts, x,z, 1, u,v)
    verts = MeshBuilder:buildWallWest(verts, x,z, 1, u,v)
    verts = MeshBuilder:buildWallEast(verts, x,z, 1, u,v)

    self.model = g3d.newModel(verts, texture)
end


--- Creates a push-wall at the given tile with collision, fill colour, and move sound.
function PushWall:new(fillColor, x,z, flashMult)
    local inst = Class:init(PushWall, Entity, {x + .5, 0, z + .5})

    local u,v = World:getTexture(inst.x, inst.z)

    inst:buildModel(u,v)
    inst.model:setTranslation(inst.x, inst.y, inst.z)
    inst.fillColor = fillColor or {1,1,1, 0}
    inst.model.fillColor = inst.fillColor

    inst.collisionBox = CollisionBox:new(self.x ,0, self.z, 1,2,1)
    inst.collisionBox:setCollisionFilter("world")
    inst.collisionBox:setParent(inst)

    inst.moveSound = sound_wallMoving:clone()
    inst.moveSound:setParent(inst)
    inst.moveSound:setLooping(true)

    inst.moving = false
    inst.dir = 0
    inst.speed = 1
    inst.interactDist = 1.5
    inst.flashMult = flashMult
    inst:setAOOccluder(true) -- Solid surface: SSAO must see it, or the AO behind it shows through.

    table.insert(PushWall.list, inst)

    return inst
end


--- Removes the push-wall and its collision box from the world.
function PushWall.destroy(self)
    Entity.destroy(self)

    self.collisionBox:destroy()

    removeFromTable(PushWall.list, self)
end


--- Starts the wall sliding toward the open space when the player interacts.
function PushWall.checkForInteract(self)
    if self:dist(Player) < self.interactDist and Controller:isInteracting() and not self.moving then
        local ang = math.angle(self.x,self.z, Player.x,Player.z) + rad(45)
        local moveDir = floor(ang / rad(360) * 4) / 4 * rad(360) + math.pi

        local occDist = self.collisionBox.w
        if not World:isOccluded(self.x + cos(moveDir + math.pi) * occDist,
                self.z + sin(moveDir + math.pi) * occDist) then
            self.moving = true
            self.dir = moveDir
            self.moveSound:start()
            self.model.fillColor = {1,1,1,0}
            self.flashMult = 0
            Juice:zoom(1.1)
        end
    end
end


--- Slides the wall each frame and shakes the camera when the player is nearby.
function PushWall.moveInDir(self)
    if self.moving then
        local speed = self.speed
        self:move(cos(self.dir) * speed * hdt, 0, sin(self.dir) * speed * hdt)
        self.collisionBox:setPos(self.x,self.y,self.z)

        if self:dist(Player) < 5 then
            Juice:shake(.005)
        end
    end
end


--- Stops the wall when it hits geometry, snaps it to the grid, and shakes the camera.
function PushWall.stopMoving(self)
    if self.moving then
        local dist = self.collisionBox.w
        self.moving = not World:isOccluded(self.x + cos(self.dir) * dist, self.z + sin(self.dir) * dist)

        if not self.moving then
            self:setPos(
                floor(self.x) + .5,
                0,
                floor(self.z) + .5
            )

            self.moveSound:stop()
            Juice:zoom(1)
            Juice:shake(.015)
        end
    end
end


--- Syncs the g3d model translation to the current entity position.
function PushWall.parentModel(self)
    self.model:setTranslation(self.x,self.y,self.z)
end


--- Animates a pulsing fill-colour overlay on the push-wall surface.
function PushWall.updateFlash(self)
    if self.moving or self.flashMult == 0 then
        self.flashMult = 0
        self.model.fillColor = {1,1,1,0}
        return
    end

    self.model.fillColor = {1,1,1, self.fillColor[4] + abs(sin(time * 3.5)) * self.flashMult}
end


--- Runs per-frame push-wall interaction, movement, and flash updates.
function PushWall.update(self)
    self:checkForInteract()
    self:moveInDir()
    self:stopMoving()
    self:parentModel()
    self:updateFlash()
end


--- Draws the push-wall with two-sided mesh culling.
function PushWall.draw(self)
    lg.setMeshCullMode("none")
    self.model:draw()
    lg.setMeshCullMode("back")
end


--- Loads the wall-moving sound asset.
function file:init()
    sound_wallMoving = Sound:new(wallMovingSound, 1)
end


return file
