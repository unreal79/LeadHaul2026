-- Timed on-screen text messages displayed at the centre of the screen.
local file = {priority = 12, renderAfter = true}

Message = {list = {}}


--- Creates a new timed on-screen message string.
function Message:new(str, timer)
    local inst = Class:init(Message)

    inst.str = str -- The message text.
    inst.timer = timer or 4

    table.insert(Message.list, inst)

    return inst
end


--- Runs per-frame message timer update.
function Message.update(self)
    self.timer = max(0, self.timer - hdt)
    if self.timer == 0 then
        self:destroy()
    end
end


--- Draw messages on the screen
function Message.draw(self)
    if not Message.list or #Message.list == 0 then return end

    local w, h = Screen.width, Screen.height
    local scaleX = 3 * Screen.width / Screen.baseWidth
    local scaleY = 3 * Screen.height / Screen.baseHeight
    local spacing = 14 * scaleY

    lg.setFont(Message.font)
    for i, msg in pairs(Message.list) do
        local y = (i - 1) * spacing + 10
        local alpha = min(1, msg.timer)

        lg.setColor(0,0,1, alpha)
        lg.printf(msg.str, 0, y, w / scaleX, "center", 0, 1,1)
    end
end


--- Removes the message from the global list.
function Message.destroy(self)
    removeFromTable(Message.list, self)
end


--- Loads the message font.
function file:init()
    Message.font = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 18)
end


function file:update()
    for i, m in pairs(Message.list) do
        m:update()
    end
end


function file:draw()
    Message:draw()
end


return file
