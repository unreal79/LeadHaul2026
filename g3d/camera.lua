-- written by groverbuger for g3d
-- MIT license

local g3d = package.loaded[(...):match("^(.*)%.[^.]+$")]
local newMatrix = require(g3d.path .. ".matrices")

----------------------------------------------------------------------------------------------------
-- define the camera singleton
----------------------------------------------------------------------------------------------------

local camera = {
    fov = math.pi/2,
    nearClip = 0.001,
    farClip = 1000,
    aspectRatio = love.graphics.getWidth()/love.graphics.getHeight(),
    position = {0,0,0},
    target = {0,0,1},
    up = {0,-1,0},

    viewMatrix = newMatrix(),
    projectionMatrix = newMatrix(),
    renderViewMatrix = newMatrix(),
    renderProjectionMatrix = newMatrix(),
    renderInterpolationEnabled = false,
}

-- private variables used only for the first person camera functions
local fpsController = {
    direction = 0,
    pitch = 0
}


-- read-only variables, can't be set by the end user
function camera.getDirectionPitch()
    return fpsController.direction, fpsController.pitch
end


-- captures the camera state before a fixed simulation step
function camera.captureInterpolationState()
    camera.previousPosition = camera.previousPosition or {0,0,0}
    camera.previousTarget = camera.previousTarget or {0,0,0}
    camera.previousUp = camera.previousUp or {0,-1,0}

    for i = 1, 3 do
        camera.previousPosition[i] = camera.position[i]
        camera.previousTarget[i] = camera.target[i]
        camera.previousUp[i] = camera.up[i]
    end
    camera.previousFov = camera.fov
end


-- prepares interpolated matrices for one rendered presentation frame
function camera.setRenderInterpolation(alpha)
    if not camera.previousPosition or alpha >= 1 or (Game and Game.state ~= "playing") then
        camera.renderInterpolationEnabled = false
        return
    end

    camera.renderPosition = camera.renderPosition or {0,0,0}
    camera.renderTarget = camera.renderTarget or {0,0,0}
    camera.renderUp = camera.renderUp or {0,-1,0}

    for i = 1, 3 do
        camera.renderPosition[i] = camera.previousPosition[i] +
            (camera.position[i] - camera.previousPosition[i]) * alpha
        camera.renderTarget[i] = camera.previousTarget[i] +
            (camera.target[i] - camera.previousTarget[i]) * alpha
        camera.renderUp[i] = camera.previousUp[i] +
            (camera.up[i] - camera.previousUp[i]) * alpha
    end

    camera.renderViewMatrix:setViewMatrix(
        camera.renderPosition,
        camera.renderTarget,
        camera.renderUp
    )
    camera.renderFov = camera.previousFov + (camera.fov - camera.previousFov) * alpha
    camera.renderProjectionMatrix:setProjectionMatrix(
        camera.renderFov,
        camera.nearClip,
        camera.farClip,
        camera.aspectRatio
    )
    camera.renderInterpolationEnabled = true
end


-- clears the render-only camera transform
function camera.clearRenderInterpolation()
    camera.renderInterpolationEnabled = false
end


-- returns the matrix used for this presentation frame
function camera.getRenderViewMatrix()
    if camera.renderInterpolationEnabled then
        return camera.renderViewMatrix
    end
    return camera.viewMatrix
end


-- returns the projection matrix used for this presentation frame
function camera.getRenderProjectionMatrix()
    if camera.renderInterpolationEnabled then
        return camera.renderProjectionMatrix
    end
    return camera.projectionMatrix
end


-- returns the eye position used for this presentation frame
function camera.getRenderPosition()
    if camera.renderInterpolationEnabled then
        return camera.renderPosition[1], camera.renderPosition[2], camera.renderPosition[3]
    end
    return camera.position[1], camera.position[2], camera.position[3]
end


-- Returns true when a world-space bounding sphere can intersect the camera frustum.
function camera.isSphereVisible(x,y,z, radius)
    radius = max(radius or 0, 0)

    local px,py,pz
    local tx,ty,tz
    local ux,uy,uz
    local fov = camera.fov

    if camera.renderInterpolationEnabled then
        px,py,pz = camera.renderPosition[1],camera.renderPosition[2],camera.renderPosition[3]
        tx,ty,tz = camera.renderTarget[1],camera.renderTarget[2],camera.renderTarget[3]
        ux,uy,uz = camera.renderUp[1],camera.renderUp[2],camera.renderUp[3]
        fov = camera.renderFov or fov
    else
        px,py,pz = camera.position[1],camera.position[2],camera.position[3]
        tx,ty,tz = camera.target[1],camera.target[2],camera.target[3]
        ux,uy,uz = camera.up[1],camera.up[2],camera.up[3]
    end

    local cache = camera.frustumCache
    if not cache or cache.px ~= px or cache.py ~= py or cache.pz ~= pz or
            cache.tx ~= tx or cache.ty ~= ty or cache.tz ~= tz or
            cache.ux ~= ux or cache.uy ~= uy or cache.uz ~= uz or cache.fov ~= fov then
        local fx,fy,fz = tx - px,ty - py,tz - pz
        local forwardLength = math.sqrt(fx * fx + fy * fy + fz * fz)

        if forwardLength <= .000001 then
            return true
        end

        fx,fy,fz = fx / forwardLength,fy / forwardLength,fz / forwardLength
        local rx,ry,rz = fy * uz - fz * uy, fz * ux - fx * uz, fx * uy - fy * ux
        local rightLength = math.sqrt(rx * rx + ry * ry + rz * rz)

        if rightLength <= .000001 then
            return true
        end

        rx,ry,rz = rx / rightLength,ry / rightLength,rz / rightLength
        local upx,upy,upz = ry * fz - rz * fy,rz * fx - rx * fz,rx * fy - ry * fx
        local tanY = tan(fov * .5)
        local tanX = tanY * camera.aspectRatio

        cache = {
            px = px, py = py, pz = pz,
            tx = tx, ty = ty, tz = tz,
            ux = ux, uy = uy, uz = uz,
            fov = fov,
            fx = fx, fy = fy, fz = fz,
            rx = rx, ry = ry, rz = rz,
            upx = upx, upy = upy, upz = upz,
            tanX = tanX,
            tanY = tanY,
            radiusX = math.sqrt(1 + tanX * tanX),
            radiusY = math.sqrt(1 + tanY * tanY),
        }
        camera.frustumCache = cache
    end

    local dx,dy,dz = x - cache.px,y - cache.py,z - cache.pz
    local depth = dx * cache.fx + dy * cache.fy + dz * cache.fz

    if depth + radius < camera.nearClip or depth - radius > camera.farClip then
        return false
    end

    local horizontal = dx * cache.rx + dy * cache.ry + dz * cache.rz
    if abs(horizontal) - radius * cache.radiusX > depth * cache.tanX then
        return false
    end

    local vertical = dx * cache.upx + dy * cache.upy + dz * cache.upz
    if abs(vertical) - radius * cache.radiusY > depth * cache.tanY then
        return false
    end

    return true
end


-- convenient function to return the camera's normalized look vector
function camera.getLookVector()
    local vx = camera.target[1] - camera.position[1]
    local vy = camera.target[2] - camera.position[2]
    local vz = camera.target[3] - camera.position[3]
    local length = math.sqrt(vx^2 + vy^2 + vz^2)

    -- make sure not to divide by 0
    if length > 0 then
        return vx/length, vy/length, vz/length
    end
    return vx,vy,vz
end


-- give the camera a point to look from and a point to look towards
function camera.lookAt(x,y,z, xAt,yAt,zAt)
    camera.position[1] = x or camera.position[1]
    camera.position[2] = y or camera.position[2]
    camera.position[3] = z or camera.position[3]
    camera.target[1] = xAt
    camera.target[2] = yAt
    camera.target[3] = zAt

    -- update the fpsController's direction and pitch based on lookAt
    -- thanks 4v0v!
    local dx,dy,dz = camera.getLookVector()
    fpsController.direction = math.pi/2 - math.atan2(dz, dx)
    fpsController.pitch = -math.atan2(dy, math.sqrt(dx^2 + dz^2))

    -- update the camera in the shader
    camera.updateViewMatrix()
end


-- move and rotate the camera, given a point and a direction and a pitch (vertical direction)
function camera.lookInDirection(x,y,z, directionTowards,pitchTowards)
    camera.position[1] = x or camera.position[1]
    camera.position[2] = y or camera.position[2]
    camera.position[3] = z or camera.position[3]

    fpsController.direction = directionTowards or fpsController.direction
    fpsController.pitch = pitchTowards or fpsController.pitch

    -- convert the direction and pitch into a target point

    -- turn the cos of the pitch into a sign value, either 1, -1, or 0
    local sign = math.cos(fpsController.pitch)
    sign = (sign > 0 and 1) or (sign < 0 and -1) or 0

    -- don't let cosPitch ever hit 0, because weird camera glitches will happen
    local cosPitch = sign*math.max(math.abs(math.cos(fpsController.pitch)), 0.00001)

    camera.target[1] = camera.position[1]+math.sin(fpsController.direction)*cosPitch
    camera.target[2] = camera.position[2]-math.sin(fpsController.pitch)
    camera.target[3] = camera.position[3]+math.cos(fpsController.direction)*cosPitch

    -- update the camera in the shader
    camera.updateViewMatrix()
end


-- recreate the camera's view matrix from its current values
-- and send the matrix to the shader specified, or the default shader
function camera.updateViewMatrix(shaderGiven)
    local shader = shaderGiven or g3d.shader
    camera.viewMatrix:setViewMatrix(camera.position, camera.target, camera.up)
    shader:send("viewMatrix", camera.viewMatrix)
end


-- recreate the camera's projection matrix from its current values
-- and send the matrix to the shader specified, or the default shader
function camera.updateProjectionMatrix(shaderGiven)
    local shader = shaderGiven or g3d.shader
    camera.projectionMatrix:setProjectionMatrix(camera.fov, camera.nearClip, camera.farClip, camera.aspectRatio)
    shader:send("projectionMatrix", camera.projectionMatrix)
end

-- recreate the camera's orthographic projection matrix from its current values
-- and send the matrix to the shader specified, or the default shader
function camera.updateOrthographicMatrix(shaderGiven, size)
    local shader = shaderGiven or g3d.shader
    camera.projectionMatrix:setOrthographicMatrix(camera.fov, size or 5, camera.nearClip, camera.farClip, camera.aspectRatio)
    shader:send("projectionMatrix", camera.projectionMatrix)
end


-- simple first person camera movement with WASD
-- put this local function in your love.update to use, passing in dt
function camera.firstPersonMovement(dt)
    -- collect inputs
    local moveX, moveY = 0, 0
    local cameraMoved = false
    local speed = 9
    if love.keyboard.isDown "w" then moveY = moveY - 1 end
    if love.keyboard.isDown "a" then moveX = moveX - 1 end
    if love.keyboard.isDown "s" then moveY = moveY + 1 end
    if love.keyboard.isDown "d" then moveX = moveX + 1 end
    if love.keyboard.isDown "space" then
        camera.position[2] = camera.position[2] - speed*dt
        cameraMoved = true
    end
    if love.keyboard.isDown "lshift" then
        camera.position[2] = camera.position[2] + speed*dt
        cameraMoved = true
    end

    -- do some trigonometry on the inputs to make movement relative to camera's direction
    -- also to make the player not move faster in diagonal directions
    if moveX ~= 0 or moveY ~= 0 then
        local angle = math.atan2(moveY, moveX)
        camera.position[1] = camera.position[1] + math.cos(fpsController.direction + angle) * speed * dt
        camera.position[3] = camera.position[3] + math.sin(fpsController.direction + angle + math.pi) * speed * dt
        cameraMoved = true
    end

    -- update the camera's in the shader
    -- only if the camera moved, for a slight performance benefit
    if cameraMoved then
        camera.lookInDirection()
    end
end


-- use this in your love.mousemoved function, passing in the movements
function camera.firstPersonLook(dx,dy)
    -- capture the mouse
    love.mouse.setRelativeMode(true)

    local sensitivity = 1/300
    fpsController.direction = fpsController.direction + dx*sensitivity
    fpsController.pitch = math.max(math.min(fpsController.pitch - dy*sensitivity, math.pi*0.5), math.pi*-0.5)

    camera.lookInDirection(camera.position[1],camera.position[2],camera.position[3], fpsController.direction,fpsController.pitch)
end


return camera
