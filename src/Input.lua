-- Input handling system for keyboard, mouse, and text input.
local file = {priority = -1}

Input = {}


-- Creates a new input system instance.
function Input:new()
    local inst = Class:init(Input)
    inst.presses = {} -- List of keys pressed this frame.
    inst.releases = {} -- List of keys released this frame.
    inst.textInput = {} -- List of text input events this frame.
    inst.mouse = {x = 0, y = 0, worldX = 0, worldY = 0} -- Mouse position in screen and world coordinates.

    return inst
end


-- Updates the input system each frame.
function Input:update()
    self:clearInput()
    self:updateMouse()
end


-- Clears input states that are no longer relevant.
function Input:clearInput()
    for i = #self.presses, 1, -1 do
        local press = self.presses[i]
        if press.firstFrame then
            table.remove(self.presses, i)
        else
            press.firstFrame = true
        end
    end

    for i = #self.releases, 1, -1 do
        local release = self.releases[i]
        if release.firstFrame then
            table.remove(self.releases, i)
        else
            release.firstFrame = true
        end
    end

    for i = #self.textInput, 1, -1 do
        local text = self.textInput[i]
        if text.firstFrame then
            table.remove(self.textInput, i)
        else
            text.firstFrame = true
        end
    end
end


-- Updates the mouse position based on the current cursor location.
function Input:updateMouse()
    local x, y = lm.getPosition()

    self.mouse.x = x -- Screen-space X coordinate of the mouse.
    self.mouse.y = y -- Screen-space Y coordinate of the mouse.

    self.mouse.worldX = x -- World-space X coordinate of the mouse.
    self.mouse.worldY = y -- World-space Y coordinate of the mouse.
end


-- Converts a key or list of keys into a table of keys.
function Input:asKeyList(key)
    if type(key) == "table" then
        return key
    end

    return {key}
end


-- Checks if a key matches any key in a list.
function Input:matchesAnyKey(keyList, key)
    for _, candidate in ipairs(keyList) do
        if candidate == key then
            return true
        end
    end

    return false
end


-- Checks if a key is currently held down.
function Input:isDown(key)
    local keys = Input:asKeyList(key)

    for _, bind in ipairs(keys) do
        if bind == "Mouse1" then
            if lm.isDown(1) then return true end
        elseif bind == "Mouse2" then
            if lm.isDown(2) then return true end
        elseif bind == "Mouse3" then
            if lm.isDown(3) then return true end
        elseif lk.isDown(bind) then
            return true
        end
    end

    return false
end


-- Checks if a key was pressed this frame.
function Input:isPressed(key)
    local keys = Input:asKeyList(key)

    for i, p in pairs(self.presses) do
        if Input:matchesAnyKey(keys, p.key) then
            return true
        end
    end

    return false
end


-- Returns a list of all key presses this frame.
function Input:getPresses()
    return self.presses
end


-- Checks if a key was released this frame.
function Input:isReleased(key)
    local keys = Input:asKeyList(key)

    for i = 1, #self.releases do
        local r = self.releases[i]

        if Input:matchesAnyKey(keys, r.key) then
            return true
        end
    end

    return false
end


-- Returns the amount the mouse wheel has moved this frame.
function Input:getWheelDelta()
    local val = self.wheel.y
    self.wheel.y = 0
    return val
end


-- Returns all text input received this frame.
function Input:getTextInput()
    return self.textInput
end


-- Checks if a physical key (by scancode) was pressed this frame; ignores auto-repeat.
-- Scancodes are layout independent, so the binding also works on a non-latin keyboard.
function Input:isScancodePressed(scancode)
    for i = 1, #self.presses do
        local press = self.presses[i]

        if press.scancode == scancode and not press.isrepeat then
            return true
        end
    end

    return false
end


-- Runs the input system for the current frame, updating mouse and clearing old input states.
function love.keypressed(key, scancode, isrepeat)
    if key == "printscreen" and use_printscreen_to_clipboard then
        local function imagedata_to_clipboard(image_data)
            local ok, err = set_clipboard_image(image_data)
            if ok then
                print("Screenshot copied to clipboard: " ..
                    image_data:getWidth() .. "x" .. image_data:getHeight())
            else
                print("Screenshot captured, clipboard copy failed: " .. tostring(err))
            end
        end

        love.graphics.captureScreenshot(imagedata_to_clipboard)
        return
    end

    table.insert(Input.presses, {key = key, scancode = scancode, isrepeat = isrepeat, id = "keyboard"})
end


-- Handles key press events from LÖVE.
function love.mousepressed(x, y, button, istouch)
    table.insert(Input.presses, {key = "Mouse"..button, id = "mouse"})
end


-- Handles key release events from LÖVE.
function love.keyreleased(key)
   table.insert(Input.releases, {key = key})
end


-- Handles mouse release events from LÖVE.
function love.mousereleased(x, y, button)
   table.insert(Input.releases, {key = "Mouse"..button})
end


-- Handles text input events from LÖVE.
function love.textinput(t)
    table.insert(Input.textInput, {key = t})
end


-- Handles mouse wheel movement events from LÖVE.
function love.wheelmoved(x, y)
    if y > 0 then
        table.insert(Input.presses, {key = "wheelUp", id = "wheel"})
    end
    if y < 0 then
        table.insert(Input.presses, {key = "wheelDown", id = "wheel"})
    end
end


function file:init()
    Input = Input:new()
end


function file:update()
    Input:update()
end


return file
