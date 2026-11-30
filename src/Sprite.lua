-- Billboard sprites that always face the camera, with animation and hit-flash support.
local file = {priority = .1}

Sprite = {list = {}, dir = 0, pitch = 0}

local verts = {
    {-.5, .5, 0, 0,1},
    {.5, .5, 0, 1,1},
    {.5, -.5, 0, 1,0},
    {-.5, -.5, 0, 0,0},
    {-.5, .5, 0, 0,1},
    {.5, -.5, 0, 1,0}
}

local img_error = lg.newImage("assets/error.png")

local batchVertexFormat = {
    {"VertexPosition", "float", 3},
    {"VertexTexCoord", "float", 2},
    {"VertexNormal", "float", 3},
    {"VertexColor", "byte", 4},
    {"VertexFillColor", "float", 4},
}
local batchMeshes = {}
local batchVertices = {}
local modelTemplates = setmetatable({}, {__mode = "k"})


--- Returns a reusable sprite quad template for the supplied image.
local function getModelTemplate(img)
    local template = modelTemplates[img]

    if not template then
        template = g3d.newModel(verts, img)
        modelTemplates[img] = template
    end

    return template
end


--- Creates a billboard sprite at the given position.
function Sprite:new(img, x,y,z, scale, center)
    local inst = Class:init(Sprite, Entity, {x, y, z})

    inst.img = img or img_error
    inst.hitTimer = 0

    inst.hidden = false

    inst.center = center or false
    inst.scaleX = scale or 1
    inst.scaleY = scale or 1
    inst.scaleZ = scale or 1

    if not inst.center then
        inst.y = inst.y - .5 * inst.scaleY
        inst.parentOffset.y = inst.parentOffset.y - .5 * inst.scaleY
    end

    local vx,vy,vz = g3d.camera.getLookVector()
    Sprite.dir = math.pi/2 - math.atan2(vz, vx)
    Sprite.pitch = tan(-vy)
    local pitch = inst.center and Sprite.pitch or 0

    inst.model = getModelTemplate(inst.img):cloneForTransform(
        {inst.x,inst.y,inst.z},
        {0,Sprite.dir,pitch},
        {inst.scaleX,inst.scaleY,inst.scaleZ}
    )

    table.insert(Sprite.list, inst)

    return inst
end


--- Applies an animation's current-frame model to this sprite.
function Sprite.applyAnimation(self, anim)
    Sprite.applySpriteSheet(self, anim)
end


--- Applies immutable frame geometry to this sprite's independently transformed model.
function Sprite.applySpriteSheet(self, sheet)
    local model = self.model
    local frameModel = sheet.model
    local geometryChanged = model.mesh ~= frameModel.mesh or
        model.texture ~= frameModel.texture or model.verts ~= frameModel.verts

    self.img = sheet.img

    if not model.meshShared and model.mesh ~= frameModel.mesh then
        model.mesh:release()
    end

    model.mesh = frameModel.mesh
    model.meshShared = true
    model.verts = frameModel.verts
    model.texture = frameModel.texture
    model:setTranslation(self.x, self.y, self.z)
    model:setScale(self.scaleX, self.scaleY, self.scaleZ)
    self:setDirection()
    self:setHit(self.hitTimer)

    if geometryChanged then
        model:notifyChange()
    end
end


--- Sets the sprite scale on each axis independently.
function Sprite.setScale(self, sx, sy, sz)
    self.scaleX = sx
    self.scaleY = sy or sx
    self.scaleZ = sz or sx

    self.model:setScale(self.scaleX, self.scaleY, self.scaleZ)
end


--- Moves the sprite entity and updates the g3d model translation.
function Sprite.setPos(self, x, y, z)
    Entity.setPos(self, x, y, z)

    self.model:setTranslation(self.x, self.y, self.z)
end


--- Sets the hit-flash timer to the given value.
function Sprite.setHit(self, timer)
    self.hitTimer = timer
end


--- Marks this sprite as hidden so it is skipped during drawing.
function Sprite.hide(self)
    if self.hidden then return end

    self.hidden = true
    if self.aoOccluder then
        g3d.invalidateAOOccluders()
    end
end


--- Marks this sprite as visible.
function Sprite.reveal(self)
    if not self.hidden then return end

    self.hidden = false
    if self.aoOccluder then
        g3d.invalidateAOOccluders()
    end
end


--- Rotates the sprite model to face the current camera direction.
function Sprite.setDirection(self)
    local dir = Sprite.dir
    local pitch = 0
    if self.center then
        pitch = Sprite.pitch
    end

    self.model:setRotation(0, dir, pitch)
end


--- Decays the hit-flash timer each frame.
function Sprite.updateHit(self)
    self.hitTimer = max(0, self.hitTimer - hdt)
end


--- Runs per-frame direction tracking and hit-flash decay.
function Sprite.update(self)
    self:setDirection()
    self:updateHit()
end


--- Removes the sprite from the global list.
function Sprite.destroy(self)
    Entity.destroy(self)

    removeFromTable(Sprite.list, self)
end


--- Loads the error placeholder texture.
function file:init()
end


function file:update()
    local vx,vy,vz = g3d.camera.getLookVector()
    Sprite.dir = math.pi/2 - math.atan2(vz, vx)
    Sprite.pitch = tan(-vy)

    for i, s in pairs(Sprite.list) do
        s:update()
    end
end


--- Appends one sprite quad transformed into world space for batched drawing.
local function appendBatchModel(model, vertices)
    local matrix = model:getRenderMatrix()
    local fillColor = model.fillColor or {1,1,1,0}

    for i = 1, #model.verts do
        local vertex = model.verts[i]
        local x,y,z = vertex[1],vertex[2],vertex[3]
        local worldX = matrix[1] * x + matrix[2] * y + matrix[3] * z + matrix[4]
        local worldY = matrix[5] * x + matrix[6] * y + matrix[7] * z + matrix[8]
        local worldZ = matrix[9] * x + matrix[10] * y + matrix[11] * z + matrix[12]

        vertices[#vertices + 1] = {
            worldX,worldY,worldZ,
            vertex[4],vertex[5],
            0,0,0,
            1,1,1,1,
            fillColor[1],fillColor[2],fillColor[3],fillColor[4],
        }
    end
end


--- Uploads and draws one contiguous texture batch through the shared g3d shader.
local function drawBatch(texture)
    local vertexCount = #batchVertices
    if not texture or vertexCount == 0 then return end

    local batch = batchMeshes[texture]
    if not batch or batch.capacity < vertexCount then
        if batch then
            batch.mesh:release()
        end

        batch = {
            mesh = lg.newMesh(batchVertexFormat, vertexCount, "triangles", "dynamic"),
            capacity = vertexCount,
        }
        batchMeshes[texture] = batch
    end

    batch.mesh:setTexture(texture)
    batch.mesh:setVertices(batchVertices)
    batch.mesh:setDrawRange(1, vertexCount)
    lg.draw(batch.mesh)
end


--- Draws visible billboards in contiguous batches while preserving their list order.
function file:draw()
    local shader = g3d.spriteBatchShader
    local previousShader = lg.getShader()
    local batchTexture = nil

    lg.setShader(shader)
        shader:send("viewMatrix", g3d.camera.getRenderViewMatrix())
        shader:send("projectionMatrix", g3d.camera.getRenderProjectionMatrix())
        shader:send("isCanvasEnabled", lg.getCanvas() ~= nil)

        local function flushBatch()
            drawBatch(batchTexture)
            for i = #batchVertices, 1, -1 do
                batchVertices[i] = nil
            end
        end

        for i = 1, #Sprite.list do
            local sprite = Sprite.list[i]
            local model = sprite.model

            if not sprite.hidden and model:isFrustumVisible() then
                if not model.verts then
                    flushBatch()
                    batchTexture = nil
                    model:draw()
                    lg.setShader(shader)
                elseif model.texture ~= batchTexture then
                    flushBatch()
                    batchTexture = model.texture
                    appendBatchModel(model, batchVertices)
                else
                    appendBatchModel(model, batchVertices)
                end
            end
        end

        flushBatch()
    lg.setShader(previousShader)
end


return file
