-- Level loading, world mesh construction, occlusion lookup, and texture management.
local file = {priority = 0}

World = {}

local levelList = {
    "e1m1",
    "e1m2",
    "e1m3",
    "e1m4",
    "e1m5",
    "e1m6",
    "menu",
    -- "test"
}

local occlusionMapsImage = {}
local textureMapsImage = {}
local elementMapsImage = {}
local entityMapsImage = {}
local idMapsImage = {}
local propMapsImage = {}
local songMapsAudio = {}

for _, level in ipairs(levelList) do
    local path = "levels/" .. level
    occlusionMapsImage[level] = lg.newImage(path .. "/occ.png")
    textureMapsImage[level] = lg.newImage(path .. "/texture.png")
    elementMapsImage[level] = lg.newImage(path .. "/elements.png")
    entityMapsImage[level] = lg.newImage(path .. "/entities.png")
    idMapsImage[level] = lg.newImage(path .. "/ids.png")
    propMapsImage[level] = lg.newImage(path .. "/props.png")
    local song = lf.read(path .. "/song.txt")
    if song ~= "" then
        song = song:gsub("\r", ""):gsub("\n", "")
        songMapsAudio[level] = la.newSource("assets/audio/music/" .. song, "stream")
    else
        songMapsAudio[level] = nil
    end
end


--- Creates the World singleton with the texture atlases and normal-map shader.
function World:new()
    local inst = Class:init(World)
    if DEBUG then
        print_log("Creating World instance from `assets/worldAtlas.webp`")
    end

    inst.textureAtlas = pic_webp("assets/worldAtlas.webp")
    inst.normalMap = pic_webp("assets/worldAtlas_normal.webp")
    inst.normalMap:setFilter("nearest", "nearest")
    g3d.shader:send("normalMap", inst.normalMap)
    inst.textureSize = inst.textureAtlas:getWidth()/16
    inst.occlusionArray = {}
    inst.fillColor = {1,1,1, .03}
    return inst
end


--- Converts the occlusion image into a fast boolean 2-D lookup array.
function World.buildOcclusionArray(self)
    local map = self.occlusionMap
    local w, h = map:getWidth(), map:getHeight()
    local array = {}

    for x = 0, w - 1 do
        array[x] = {}
        for z = 0, h - 1 do
            local pixel = Canvas.getPixel(map, x,z)
            array[x][z] = pixel == 0
        end
    end

    self.occlusionArray = array
end


--- Iterates the elements map and spawns interactive objects via WorldSpawner.
function World.addElements(self, map)
    local w,h = map:getWidth(), map:getHeight()

    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb = Canvas.getPixel(map, x,z)
            WorldSpawner:spawnElement({cr,cg,cb}, x,z)
        end
    end
end


--- Iterates the entity map and spawns enemies and pickups via WorldSpawner.
function World.addEntities(self, map)
    local w,h = map:getWidth(), map:getHeight() -- 80 x 60
    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb = Canvas.getPixel(map, x,z)
            WorldSpawner:spawnEntity({cr,cg,cb}, x,z)
        end
    end
end


--- Iterates the props map and spawns decorative prop sprites.
function World.addProps(self, map)
    local w,h = map:getWidth(), map:getHeight()

    for x = 0, w - 1 do
        for z = 0, h - 1 do
            local cr,cg,cb,ca = Canvas.getPixel(map, x,z)
            if ca > 0 then
                Prop:new(x,z, cr / self.textureSize * Prop.atlas:getWidth(),cg > 0 and 1 or 0)
            end
        end
    end
end


--- Loads all level data files, builds the world mesh, and starts the level music.
--- Optional playerDir and playerPitch are yaw and pitch angles in radians.
function World.loadLevel(self, level, playerDir, playerPitch)
    local path = "levels/" .. level

    MusicPlayer:stop()

    self:clear()

    WorldSpawner:clearPlayerOverrides()

    self.occlusionMap = Canvas.fromImage(occlusionMapsImage[level]):newImageData()
    self.textureMap = Canvas.fromImage(textureMapsImage[level]):newImageData()
    self.elementMap = Canvas.fromImage(elementMapsImage[level]):newImageData()
    self.entityMap = Canvas.fromImage(entityMapsImage[level]):newImageData()
    self.idMap = Canvas.fromImage(idMapsImage[level]):newImageData()
    self.propMap = Canvas.fromImage(propMapsImage[level]):newImageData()

    if lf.getInfo(path .. "/onstart.lua") then
        local dummy_func = function() end
        local onStartString = lf.read(path .. "/onstart.lua")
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

    if playerDir then
        Player.cam.dir = playerDir
    end
    if playerPitch then
        Player.cam.pitch = max(min(playerPitch, pi * .499), pi * -.499)
    end
    if playerDir or playerPitch then
        Player:updateCameraUp()
        Player:parentCamera()
    end

    if songMapsAudio[level] then
        MusicPlayer:setSong(songMapsAudio[level])
        MusicPlayer:play()
    end

    Player.keys = {}
    g3d.resetInterpolation()
end


--- Builds the world mesh from the occlusion and texture maps using MeshBuilder.
function World.build(self, map)
    map = map or self.occlusionMap

    local verts = {}
    local texture = self.textureAtlas
    local mapW, mapL = map:getWidth(), map:getHeight()

    for x = 0, mapW - 1 do
        for z = 0, mapL - 1 do
            local pixel = Canvas.getPixel(map, x,z)
            local pixelNorth = Canvas.getPixel(map, x,z - 1)
            local pixelSouth = Canvas.getPixel(map, x,z + 1)
            local pixelWest = Canvas.getPixel(map, x - 1,z)
            local pixelEast = Canvas.getPixel(map, x + 1,z)

            local quadX, quadY = self:getTexture(x,z)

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
    self.model.frustumCullingEnabled = false
    self.model.fillColor = self.fillColor
    self.model.normalMap = self.normalMap
    self.model.normalMapStrength = NORMAL_MAP_STRENGTH
end


--- Destroys all non-player entities and resets level counters and flags.
function World.clear(self)
    if BulletHoleDecals and BulletHoleDecals.clear then
        BulletHoleDecals:clear()
    end
    if weapon_chargerifle and weapon_chargerifle.clearBeams then
        weapon_chargerifle:clearBeams()
    end

    for i, e in pairs(Entity.list) do
        if not e.isPlayer and not e.parent then
            e:destroy()
        end
    end
    Wind.map = lg.newCanvas(300,300):newImageData()

    Flag.list = {}

    for i, s in pairs(Sound.list) do
        s:stop()
    end

    SecretArea.totalSecrets = 0
    SecretArea.secretsFound = 0
    Enemy.killed = 0
    Enemy.totalCount = 0
end


--- Returns the texture atlas grid coordinates for the given tile position.
function World.getTexture(self, x,z)
    local tr,tg,tb,ta = Canvas.getPixel(self.textureMap, x,z)
    local step = 8
    return floor(tr * step + .5), floor(tg * step + .5)
end


--- Updates the texture of a tile and rebuilds the entire world mesh.
function World.setTexture(self, x,z, tx,ty)
    local step = 8
    Canvas.setPixel(self.textureMap, x,z, {tx / step,ty / step, 0})
    self:build()
end


--- Returns true if the given world position is inside a solid wall cell.
function World.isOccluded(self, x,z)
    x = min(max(0, x), #self.occlusionArray -1)
    z = min(max(0, z), #self.occlusionArray[1] -1)
    return self.occlusionArray[floor(x)][floor(z)]
end


--- Returns the numeric ID encoded in the ID map at the given tile position.
function World.getId(self, x,z)
    local r,g,b = Canvas.getPixel(self.idMap, x,z)
    local val = r + g * 10 + b * 100
    return val
end


--- Initializes the World singleton.
function file:init()
    World = World:new()
end


--- Draws the world mesh with optional normal mapping in the shared g3d shader.
function file:draw()
    World.model.normalMapEnabled = normal_mapping_enabled
    World.model:draw()
end


return file
