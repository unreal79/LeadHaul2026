-- Level loading, world mesh construction, occlusion lookup, and texture management.
local file = {priority = 0}

local WorldWorld = {}


--- Creates the World singleton with the texture atlas and empty occlusion data.
function WorldWorld:new()
    local inst = Class:init(WorldWorld)
    inst.textureAtlas = lg.newImage("assets/worldAtlas.png")
    inst.textureSize = 32
    inst.occlusionArray = {}
    inst.fillColor = {1,1,1, .03}
    return inst
end


--- Converts the occlusion image into a fast boolean 2-D lookup array.
function WorldWorld.buildOcclusionArray(self)
    local map = self.occlusionMap
    local w,h = map:getWidth(), map:getHeight()
    local array = {}

    for x = 0, w - 1 do
        array[x] = {}
        for z = 0, h - 1 do
            local pixel = CanvasCanvas.getPixel(map, x,z)
            array[x][z] = pixel == 0
        end
    end

    self.occlusionArray = array
end


--- Iterates the elements map and spawns interactive objects via WorldSpawner.
function WorldWorld.addElements(self, map)
    local w,h = map:getWidth(), map:getHeight()

    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb = CanvasCanvas.getPixel(map, x,z)
            WorldSpawner:spawnElement({cr,cg,cb}, x,z)
        end
    end
end


--- Iterates the entity map and spawns enemies and pickups via WorldSpawner.
function WorldWorld.addEntities(self, map)
    local w,h = map:getWidth(), map:getHeight()

    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb = CanvasCanvas.getPixel(map, x,z)
            WorldSpawner:spawnEntity({cr,cg,cb}, x,z)
        end
    end
end


--- Iterates the props map and spawns decorative prop sprites.
function WorldWorld.addProps(self, map)
    local w,h = map:getWidth(), map:getHeight()

    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb,ca = CanvasCanvas.getPixel(map, x,z)
            if ca > 0 then
                Prop:new(x,z, cr / self.textureSize * Prop.atlas:getWidth(),cg > 0 and 1 or 0)
            end
        end
    end
end


--- Loads all level data files, builds the world mesh, and starts the level music.
function WorldWorld.loadLevel(self, level)
    local path = "levels/" .. level

    MusicPlayer:stop()

    self:clear()

    self.occlusionMap = CanvasCanvas.fromImage(lg.newImage(path .. "/occ.png")):newImageData()
    self.textureMap = CanvasCanvas.fromImage(lg.newImage(path .. "/texture.png")):newImageData()
    self.elementMap = CanvasCanvas.fromImage(lg.newImage(path .. "/elements.png")):newImageData()
    self.entityMap = CanvasCanvas.fromImage(lg.newImage(path .. "/entities.png")):newImageData()
    self.idMap = CanvasCanvas.fromImage(lg.newImage(path .. "/ids.png")):newImageData()
    self.propMap = CanvasCanvas.fromImage(lg.newImage(path .. "/props.png")):newImageData()

    if lf.getInfo(path .. "/onstart.lua") then
        local dummy_func = function() end
        local onStartString = lf.read(path .. "/onstart.lua")
        print_log("Loading `onstart.lua`: " .. onStartString)
        local ok, onStartFunc = pcall(load(onStartString) or dummy_func)
        if ok and onStartFunc and onStartFunc ~= dummy_func then
            onStartFunc()
        else
            print_log("Failed to load `onstart.lua`: " .. tostring(onStartFunc))
        end
    end

    self.levelName = level
    self.nextlevel = lf.read(path .. "/nextlevel.txt")

    self:buildOcclusionArray()
    self:build()

    self:addElements(self.elementMap)
    self:addEntities(self.entityMap)
    self:addProps(self.propMap)

    if lf.read(path .. "/song.txt") ~= "" then
        MusicPlayer:setSong(la.newSource("assets/audio/music/" .. lf.read(path .. "/song.txt"), "static"))
        MusicPlayer:play()
    end

    Player.keys = {}
end


--- Builds the world mesh from the occlusion and texture maps using MeshBuilder.
function WorldWorld.build(self, map)
    map = map or self.occlusionMap

    local verts = {}
    local texture = self.textureAtlas
    local mapW,mapL = map:getWidth(), map:getHeight()

    for x = 0, mapW - 1 do
        for z = 0, mapL - 1 do
            local pixel = CanvasCanvas.getPixel(map, x,z)
            local pixelNorth = CanvasCanvas.getPixel(map, x,z - 1)
            local pixelSouth = CanvasCanvas.getPixel(map, x,z + 1)
            local pixelWest = CanvasCanvas.getPixel(map, x - 1,z)
            local pixelEast = CanvasCanvas.getPixel(map, x + 1,z)

            local quadX,quadY = self:getTexture(x,z)

            if pixel == 1 then
                verts = MeshBuilder:buildFloor(verts, x,z, 1, quadX,quadY)
                verts = MeshBuilder:buildCeiling(verts, x,z, 1, quadX,quadY)

                if pixelNorth == 0 then
                    verts = MeshBuilder:buildWallNorth(verts, x,z, 1, quadX,quadY)
                end
                if pixelSouth == 0 then
                    verts = MeshBuilder:buildWallSouth(verts, x,z, 1, quadX,quadY)
                end
                if pixelWest == 0 then
                    verts = MeshBuilder:buildWallWest(verts, x,z, 1, quadX,quadY)
                end
                if pixelEast == 0 then
                    verts = MeshBuilder:buildWallEast(verts, x,z, 1, quadX,quadY)
                end
            end

        end
    end

    self.model = g3d.newModel(verts, texture)
    self.model.fillColor = self.fillColor
end


--- Destroys all non-player entities and resets level counters and flags.
function WorldWorld.clear(self)
    for j = 1, 10 do
        for i, e in pairs(Entity.list) do
            if not e.isPlayer and not e.parent then
                e:destroy()
            end
        end
        Wind.map = lg.newCanvas(300,300):newImageData()
    end
    Flag.list = {}

    SecretArea.totalSecrets = 0
    SecretArea.secretsFound = 0
    Enemy.killed = 0
    Enemy.totalCount = 0
end


--- Returns the texture atlas grid coordinates for the given tile position.
function WorldWorld.getTexture(self, x,z)
    local tr,tg,tb,ta = CanvasCanvas.getPixel(self.textureMap, x,z)
    local step = 8
    return floor(tr * step + .5), floor(tg * step + .5)
end


--- Updates the texture of a tile and rebuilds the entire world mesh.
function WorldWorld.setTexture(self, x,z, tx,ty)
    local step = 8
    CanvasCanvas.setPixel(self.textureMap, x,z, {tx / step,ty / step, 0})
    self:build()
end


--- Returns true if the given world position is inside a solid wall cell.
function WorldWorld.isOccluded(self, x,z)
    x = min(max(0, x), #self.occlusionArray -1)
    z = min(max(0, z), #self.occlusionArray[1] -1)
    return self.occlusionArray[floor(x)][floor(z)]
end


--- Returns the numeric ID encoded in the ID map at the given tile position.
function WorldWorld.getId(self, x,z)
    local r,g,b = CanvasCanvas.getPixel(self.idMap, x,z)
    local val = r + g * 10 + b * 100
    return val
end


--- Initializes the World singleton.
function file:init()
    World = WorldWorld:new()
end


--- Draws the world mesh each frame.
function file:draw()
    World.model:draw()
end


return file
