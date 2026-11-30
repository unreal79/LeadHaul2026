-- written by groverbuger for g3d
-- MIT license

local g3d = package.loaded[(...):match("^(.*)%.[^.]+$")]
local newMatrix = require(g3d.path .. ".matrices")
local loadObjFile = require(g3d.path .. ".objloader")
local collisions = require(g3d.path .. ".collisions")
local vectors = require(g3d.path .. ".vectors")
local camera = require(g3d.path .. ".camera")
local vectorCrossProduct = vectors.crossProduct
local vectorNormalize = vectors.normalize

local function copyArray(target, values)
    target = target or {}
    for i = 1, #values do
        target[i] = values[i]
    end
    for i = #values + 1, #target do
        target[i] = nil
    end
    return target
end


local function lerpAngle(from, to, alpha)
    local difference = (to - from + math.pi) % (math.pi * 2) - math.pi
    return from + difference * alpha
end


local function getVertexBounds(verts)
    if not verts or #verts == 0 then
        return 0,0,0, 0
    end

    local minX,minY,minZ = math.huge,math.huge,math.huge
    local maxX,maxY,maxZ = -math.huge,-math.huge,-math.huge

    for i = 1, #verts do
        local vertex = verts[i]
        local x,y,z = vertex[1],vertex[2],vertex[3]

        minX,maxX = min(minX, x),max(maxX, x)
        minY,maxY = min(minY, y),max(maxY, y)
        minZ,maxZ = min(minZ, z),max(maxZ, z)
    end

    local centerX = (minX + maxX) * .5
    local centerY = (minY + maxY) * .5
    local centerZ = (minZ + maxZ) * .5
    local extentX = maxX - centerX
    local extentY = maxY - centerY
    local extentZ = maxZ - centerZ
    local radius = math.sqrt(
        extentX * extentX + extentY * extentY + extentZ * extentZ)

    return centerX,centerY,centerZ, radius
end

----------------------------------------------------------------------------------------------------
-- define a model class
----------------------------------------------------------------------------------------------------

local model = {}
model.__index = model

-- define some default properties that every model should inherit
-- that being the standard vertexFormat and basic 3D shader
model.vertexFormat = {
    {"VertexPosition", "float", 3},
    {"VertexTexCoord", "float", 2},
    {"VertexNormal", "float", 3},
    {"VertexColor", "byte", 4},
}
model.shader = g3d.shader


-- this returns a new instance of the model class
-- a model must be given a .obj file or equivalent lua table, and a texture
-- translation, rotation, and scale are all 3d vectors and are all optional
local function newModel(verts, texture, translation, rotation, scale)
    local self = setmetatable({}, model)

    -- if verts is a string, use it as a path to a .obj file
    -- otherwise verts is a table, use it as a model defintion
    if type(verts) == "string" then
        verts = loadObjFile(verts)
    end

    -- if texture is a string, use it as a path to an image file
    -- otherwise texture is already an image, so don't bother
    if type(texture) == "string" then
        texture = love.graphics.newImage(texture)
    end

    -- initialize my variables
    self.verts = verts
    self.texture = texture
    self.mesh = love.graphics.newMesh(self.vertexFormat, self.verts, "triangles")
    self.mesh:setTexture(self.texture)
    self.meshShared = false
    self.matrix = newMatrix()
    self.fillColor = { 1, 1, 1, 0 } -- alpha=0: normal rendering; alpha>0: additive color overlay
    self.normalMap = nil
    self.normalMapEnabled = false
    self.normalMapStrength = NORMAL_MAP_STRENGTH
    self.boundsCenterX,self.boundsCenterY,self.boundsCenterZ,self.boundsRadius =
        getVertexBounds(self.verts)
    self.frustumCullingEnabled = true
    if type(scale) == "number" then scale = {scale, scale, scale} end
    self:setTransform(translation or {0,0,0}, rotation or {0,0,0}, scale or {1,1,1})

    return self
end


-- populate model's normals in model's mesh automatically
-- if true is passed in, then the normals are all flipped
function model:makeNormals(isFlipped)
    for i=1, #self.verts, 3 do
        if isFlipped then
            self.verts[i+1], self.verts[i+2] = self.verts[i+2], self.verts[i+1]
        end

        local vp = self.verts[i]
        local v = self.verts[i+1]
        local vn = self.verts[i+2]

        local n_1, n_2, n_3 = vectorNormalize(vectorCrossProduct(v[1]-vp[1], v[2]-vp[2], v[3]-vp[3], vn[1]-v[1], vn[2]-v[2], vn[3]-v[3]))
        vp[6], v[6], vn[6] = n_1, n_1, n_1
        vp[7], v[7], vn[7] = n_2, n_2, n_2
        vp[8], v[8], vn[8] = n_3, n_3, n_3
    end

    self.mesh = love.graphics.newMesh(self.vertexFormat, self.verts, "triangles")
    self.mesh:setTexture(self.texture)
    self.meshShared = false
    self:notifyChange()
end


-- captures the transform before the first mutation in the current simulation tick
function model:captureInterpolationState()
    local tick = g3d.interpolationTick or 0
    if self.interpolationTick == tick or not self.translation then
        return
    end

    self.interpolationTick = tick
    self.previousTranslation = copyArray(self.previousTranslation, self.translation)
    self.previousRotation = copyArray(self.previousRotation, self.rotation)
    self.previousScale = copyArray(self.previousScale, self.scale)
end


-- copies another model's previous transform after replacing an animated model
function model:copyInterpolationState(other)
    if not other then
        return
    end

    other:captureInterpolationState()
    if not other.previousTranslation then
        return
    end

    self.interpolationTick = g3d.interpolationTick or 0
    self.previousTranslation = copyArray(self.previousTranslation, other.previousTranslation)
    self.previousRotation = copyArray(self.previousRotation, other.previousRotation)
    self.previousScale = copyArray(self.previousScale, other.previousScale)
end


-- returns the render-space translation for the active interpolation factor
function model:getRenderTranslation()
    local alpha = g3d.renderAlpha or 1
    if alpha >= 1 or self.interpolationTick ~= (g3d.interpolationTick or 0) or
            not self.previousTranslation then
        return self.translation[1], self.translation[2], self.translation[3]
    end

    return
        self.previousTranslation[1] + (self.translation[1] - self.previousTranslation[1]) * alpha,
        self.previousTranslation[2] + (self.translation[2] - self.previousTranslation[2]) * alpha,
        self.previousTranslation[3] + (self.translation[3] - self.previousTranslation[3]) * alpha
end


-- builds and returns the interpolated model matrix when a fixed update changed this model
function model:getRenderMatrix(interpolate)
    local alpha = g3d.renderAlpha or 1
    if interpolate == false or alpha >= 1 or
            self.interpolationTick ~= (g3d.interpolationTick or 0) or
            not self.previousTranslation then
        return self.matrix
    end

    self.renderMatrix = self.renderMatrix or newMatrix()
    self.renderTranslation = self.renderTranslation or {0,0,0}
    self.renderRotation = self.renderRotation or {0,0,0}
    self.renderScale = self.renderScale or {1,1,1}

    for i = 1, 3 do
        self.renderTranslation[i] = self.previousTranslation[i] +
            (self.translation[i] - self.previousTranslation[i]) * alpha
        self.renderScale[i] = self.previousScale[i] +
            (self.scale[i] - self.previousScale[i]) * alpha
    end

    if #self.rotation == 3 and #self.previousRotation == 3 then
        for i = 1, 3 do
            self.renderRotation[i] = lerpAngle(self.previousRotation[i], self.rotation[i], alpha)
        end
        self.renderRotation[4] = nil
    else
        for i = 1, #self.rotation do
            self.renderRotation[i] = self.previousRotation[i] +
                (self.rotation[i] - self.previousRotation[i]) * alpha
        end
    end

    self.renderMatrix:setTransformationMatrix(
        self.renderTranslation,
        self.renderRotation,
        self.renderScale
    )

    return self.renderMatrix
end


-- move and rotate given two 3d vectors
function model:setTransform(translation, rotation, scale)
    self:captureInterpolationState()
    self.translation = translation or self.translation
    self.rotation = rotation or self.rotation
    self.scale = scale or self.scale
    self:updateMatrix()
end


-- move given one 3d vector
function model:setTranslation(tx,ty,tz)
    if self.translation[1] == tx and self.translation[2] == ty and
            self.translation[3] == tz then
        return
    end

    self:captureInterpolationState()
    self.translation[1] = tx
    self.translation[2] = ty
    self.translation[3] = tz
    self:updateMatrix()
end


-- rotate given one 3d vector
-- using euler angles
function model:setRotation(rx,ry,rz)
    if #self.rotation == 3 and self.rotation[1] == rx and
            self.rotation[2] == ry and self.rotation[3] == rz then
        return
    end

    self:captureInterpolationState()
    self.rotation[1] = rx
    self.rotation[2] = ry
    self.rotation[3] = rz
    self.rotation[4] = nil
    self:updateMatrix()
end


-- create a quaternion from an axis and an angle
function model:setAxisAngleRotation(x,y,z,angle)
    self:captureInterpolationState()
    x,y,z = vectorNormalize(x,y,z)
    angle = angle / 2

    self.rotation[1] = x * math.sin(angle)
    self.rotation[2] = y * math.sin(angle)
    self.rotation[3] = z * math.sin(angle)
    self.rotation[4] = math.cos(angle)

    self:updateMatrix()
end


-- rotate given one quaternion
function model:setQuaternionRotation(x,y,z,w)
    self:captureInterpolationState()
    self.rotation[1] = x
    self.rotation[2] = y
    self.rotation[3] = z
    self.rotation[4] = w
    self:updateMatrix()
end


-- resize model's matrix based on a given 3d vector
function model:setScale(sx,sy,sz)
    sy,sz = sy or sx,sz or sx
    if self.scale[1] == sx and self.scale[2] == sy and self.scale[3] == sz then
        return
    end

    self:captureInterpolationState()
    self.scale[1] = sx
    self.scale[2] = sy
    self.scale[3] = sz
    self:updateMatrix()
end


--- Marks dependent cached geometry dirty after this model changes.
function model:notifyChange()
    if self.aoOccluder then
        g3d.invalidateAOOccluders()
    end
end


-- update the model's transformation matrix
function model:updateMatrix()
    self.matrix:setTransformationMatrix(self.translation, self.rotation, self.scale)
    self:notifyChange()
end


-- align's the model matrix to a given point
-- up vector is assumed to be normalized
function model:lookAtFrom(pos, target, up)
    local pos = pos or self.translation
    self.matrix:lookAtFrom(pos, target, up or {0,0,1}, self.scale)
    self:notifyChange()
end


function model:lookAt(target, up)
    self.matrix:lookAtFrom(self.translation, target, up or {0,-1,0}, self.scale)
    self:notifyChange()
end


-- Returns true when this model's bounding sphere intersects the active camera frustum.
function model:isFrustumVisible(interpolate)
    if not self.frustumCullingEnabled or self.boundsRadius <= 0 then
        return true
    end

    local matrix = self:getRenderMatrix(interpolate)
    local centerX = matrix[1] * self.boundsCenterX + matrix[2] * self.boundsCenterY +
        matrix[3] * self.boundsCenterZ + matrix[4]
    local centerY = matrix[5] * self.boundsCenterX + matrix[6] * self.boundsCenterY +
        matrix[7] * self.boundsCenterZ + matrix[8]
    local centerZ = matrix[9] * self.boundsCenterX + matrix[10] * self.boundsCenterY +
        matrix[11] * self.boundsCenterZ + matrix[12]
    local scaleX = math.sqrt(
        matrix[1] * matrix[1] + matrix[5] * matrix[5] + matrix[9] * matrix[9])
    local scaleY = math.sqrt(
        matrix[2] * matrix[2] + matrix[6] * matrix[6] + matrix[10] * matrix[10])
    local scaleZ = math.sqrt(
        matrix[3] * matrix[3] + matrix[7] * matrix[7] + matrix[11] * matrix[11])
    local radius = self.boundsRadius * max(scaleX, scaleY, scaleZ)

    return camera.isSphereVisible(centerX,centerY,centerZ, radius)
end


-- draw the model
function model:draw(shader, interpolate)
    if not self:isFrustumVisible(interpolate) then
        return false
    end

    local normalMappingEnabled = self.normalMap ~= nil and self.normalMapEnabled == true
    if shader == nil and normalMappingEnabled then
        shader = g3d.normalMapShader
    end

    local shader = shader or self.shader
    local previousShader = love.graphics.getShader()
    love.graphics.setShader(shader)
    shader:send("modelMatrix", self:getRenderMatrix(interpolate))
    shader:send("viewMatrix", camera.getRenderViewMatrix())
    shader:send("projectionMatrix", camera.getRenderProjectionMatrix())
    shader:send("isCanvasEnabled", love.graphics.getCanvas() ~= nil)
    if shader:hasUniform "fillColor" then
        shader:send("fillColor", self.fillColor or {1,1,1,0})
    end
    if normalMappingEnabled and shader:hasUniform "normalMap" then
        shader:send("normalMap", self.normalMap)
    end
    love.graphics.draw(self.mesh)
    love.graphics.setShader(previousShader)
end


-- the fallback function if ffi was not loaded
function model:compress()
    print_log("[g3d warning] Compression requires FFI!\n" .. debug.traceback())
end


-- makes models use less memory when loaded in ram
-- by storing the vertex data in an array of vertix structs instead of lua tables
-- requires ffi
-- note: throws away the model's verts table
local success, ffi = pcall(require, "ffi")
if success then
    ffi.cdef([[
        struct vertex {
            float x, y, z;
            float u, v;
            float nx, ny, nz;
            uint8_t r, g, b, a;
        }
    ]])

    function model:compress()
        local data = love.data.newByteData(ffi.sizeof("struct vertex") * #self.verts)
        local datapointer = ffi.cast("struct vertex *", data:getFFIPointer())

        for i, vert in ipairs(self.verts) do
            local dataindex = i - 1
            datapointer[dataindex].x  = vert[1]
            datapointer[dataindex].y  = vert[2]
            datapointer[dataindex].z  = vert[3]
            datapointer[dataindex].u  = vert[4] or 0
            datapointer[dataindex].v  = vert[5] or 0
            datapointer[dataindex].nx = vert[6] or 0
            datapointer[dataindex].ny = vert[7] or 0
            datapointer[dataindex].nz = vert[8] or 0
            datapointer[dataindex].r  = (vert[9] or 1)*255
            datapointer[dataindex].g  = (vert[10] or 1)*255
            datapointer[dataindex].b  = (vert[11] or 1)*255
            datapointer[dataindex].a  = (vert[12] or 1)*255
        end

        if not self.meshShared then
            self.mesh:release()
        end
        self.mesh = love.graphics.newMesh(self.vertexFormat, #self.verts, "triangles")
        self.mesh:setVertices(data)
        self.mesh:setTexture(self.texture)
        self.meshShared = false
        self.verts = nil
        self:notifyChange()
    end
end


function model:rayIntersection(...)
    return collisions.rayIntersection(self.verts, self, ...)
end


function model:isPointInside(...)
    return collisions.isPointInside(self.verts, self, ...)
end


function model:sphereIntersection(...)
    return collisions.sphereIntersection(self.verts, self, ...)
end


function model:closestPoint(...)
    return collisions.closestPoint(self.verts, self, ...)
end


function model:capsuleIntersection(...)
    return collisions.capsuleIntersection(self.verts, self, ...)
end


-- Returns an independent transform model backed by this model's immutable mesh data.
function model:cloneForTransform(translation, rotation, scale)
    local clone = setmetatable({}, model)
    if type(scale) == "number" then scale = {scale, scale, scale} end

    clone.verts = self.verts
    clone.texture = self.texture
    clone.mesh = self.mesh
    clone.matrix = newMatrix()
    clone.fillColor = {1,1,1,0}
    clone.normalMap = self.normalMap
    clone.normalMapEnabled = self.normalMapEnabled
    clone.normalMapStrength = self.normalMapStrength
    clone.boundsCenterX = self.boundsCenterX
    clone.boundsCenterY = self.boundsCenterY
    clone.boundsCenterZ = self.boundsCenterZ
    clone.boundsRadius = self.boundsRadius
    clone.frustumCullingEnabled = self.frustumCullingEnabled
    clone.meshShared = true
    clone:setTransform(
        translation or {0,0,0},
        rotation or {0,0,0},
        scale or {1,1,1}
    )

    return clone
end


-- quick and dirty clone function
function model:clone()
    local clone = g3d.newModel(
        self.verts,
        self.texture,
        { self.translation[1], self.translation[2], self.translation[3] },
        { self.rotation[1], self.rotation[2], self.rotation[3] },
        { self.scale[1], self.scale[2], self.scale[3] }
    )
    clone.normalMap = self.normalMap
    clone.normalMapEnabled = self.normalMapEnabled
    clone.normalMapStrength = self.normalMapStrength
    clone.frustumCullingEnabled = self.frustumCullingEnabled

    return clone
end


function model:setTexture(texture)
    if self.meshShared and self.verts then
        self.mesh = love.graphics.newMesh(self.vertexFormat, self.verts, "triangles")
        self.mesh:setTexture(self.texture)
        self.meshShared = false
    end

    if self.texture ~= texture then
        self.texture = texture
        self.mesh:setTexture(self.texture)
        self:notifyChange()
    end
end


return newModel
