-- Menu system: manages a list of menus keyed by game state, updates and draws the active one.
local file = {priority = 14, renderAfter = true}

Menu = {list = {}}


--- Creates a menu from an object definition and registers it in the global list.
function Menu:new(object)
    local inst = Class:init(Menu)
    inst.object = object

    for key, value in pairs(inst.object) do
        inst[key] = value
    end

    inst.updateMenu = inst.updateMenu or function() end
    table.insert(Menu.list, inst)

    inst.font = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 48)
    lg.setFont(inst.font)

    return inst
end


--- Calls initMenu() once when the menu first becomes the active game state.
function Menu.initMenuAtFirstFrame(self)
    if self.state == Game.state then
        if self.lastUpdateTime ~= time - hdt and self.initMenu then
            self:initMenu()
        end

        self.lastUpdateTime = time
    end

end


--- Disables relative mouse mode so the cursor can navigate the menu.
function Menu.setMouseMode(self)
    lm.setRelativeMode(false)
end


--- Calls update() on each menu element that has an update function.
function Menu.updateElements(self)
    for i, e in pairs(self.elements) do
        if e.update then
            e:update()
        end
    end
end


--- Runs all per-frame menu logic.
function Menu.update(self)
    self:initMenuAtFirstFrame()
    self:setMouseMode()
    self:updateMenu()
    self:updateElements()
end


--- Sets the font and hides the OS cursor before drawing menu elements.
function Menu.applyDrawaingSettings(self)
    lg.setFont(self.font)
    lm.setVisible(false)
end


--- Calls draw() on each menu element that has a draw function.
function Menu.drawElements(self)
    for i, e in pairs(self.elements) do
        if e.draw then
            e:draw()
        end
    end
end


--- Draws the custom cursor sprite with hover and active states.
function Menu.drawCursor(self)
    local mx,my = Controller:getCursorPos()
    local img = i_cursor

    for i, e in pairs(self.elements) do
        if e.hover then
            img = i_cursorHover
            if Controller:isMenuHolding() then
                img = i_cursorActive
            end
        end
    end

    local cursorScale = 3
    local cursorHalfW,cursorHalfH = img:getWidth() * cursorScale * .5,img:getHeight() * cursorScale * .5
    mx = max(cursorHalfW, min(Hud.w - cursorHalfW, mx))
    my = max(cursorHalfH, min(Hud.h - cursorHalfH, my))

    lg.setColor(1,1,1)
    lg.draw(img, mx,my, 0, cursorScale,cursorScale, img:getWidth() * .5,img:getHeight() * .5)
end


--- Master menu draw call: applies settings, draws elements, then the cursor.
function Menu.draw(self)
    self:applyDrawaingSettings()
    self:drawElements()
    self:drawCursor()
end


--- Loads cursor images and instantiates all menu objects.
function file:init()
    i_cursor = lg.newImage("assets/hud/cursor.png")
    i_cursorHover = lg.newImage("assets/hud/cursorHover.png")
    i_cursorActive = lg.newImage("assets/hud/cursorHoverActive.png")

    Menu:new(menu_gameover)
    Menu:new(menu_main)
    Menu:new(menu_pause)
    Menu:new(menu_endscreen)
    Menu:new(menu_settings)
    Menu:new(menu_levelselect)
end


local function updateMenus()
    for i, m in pairs(Menu.list) do
        if Game.state == m.state then
            m:update()
        end
    end
end


function file:update()
    updateMenus()
end


local function drawMenus()
    for i, m in pairs(Menu.list) do
        if Game.state == m.state then
            m:draw()
        end
    end
end


function file:draw()
    drawMenus()
end


return file
