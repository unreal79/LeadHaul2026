-- 9-slice button widget with hover state and a click callback for menus.
local file = {priority = 15}

MenuButton = {list = {}}

img_menuButton = lg.newImage("assets/hud/button.png")
img_menuButtonHover = lg.newImage("assets/hud/buttonHover.png")


--- Creates a button with label, bounds, and a callback function to fire on click.
function MenuButton:new(func, label, x,y,w,h)
    local inst = Class:init(MenuButton)

    inst.func = func
    inst.label = label
    inst.x = x
    inst.y = y
    inst.w = w or 600
    inst.h = h or 75

    inst.hover = false

    if inst.x == "center" then
        inst.x = 960 - inst.w * .5
    end

    inst.texture = img_menuButton
    inst.textureHover = img_menuButtonHover
    inst.textureScale = 3
    inst.quadSize = inst.texture:getWidth() / 3
    inst.drawQuadSize = inst.quadSize * inst.textureScale

    inst.topLeftQuad = lg.newQuad(0,0, inst.quadSize,inst.quadSize, inst.texture)
    inst.topMidQuad = lg.newQuad(inst.quadSize,0, inst.quadSize,inst.quadSize, inst.texture)
    inst.topRightQuad = lg.newQuad(inst.quadSize * 2,0, inst.quadSize,inst.quadSize, inst.texture)

    inst.midLeftQuad = lg.newQuad(0,inst.quadSize, inst.quadSize,inst.quadSize, inst.texture)
    inst.midMidQuad = lg.newQuad(inst.quadSize,inst.quadSize, inst.quadSize,inst.quadSize, inst.texture)
    inst.midRightQuad = lg.newQuad(inst.quadSize * 2,inst.quadSize, inst.quadSize,inst.quadSize, inst.texture)

    inst.botLeftQuad = lg.newQuad(0,inst.quadSize * 2, inst.quadSize,inst.quadSize, inst.texture)
    inst.botMidQuad = lg.newQuad(inst.quadSize,inst.quadSize * 2, inst.quadSize,inst.quadSize, inst.texture)
    inst.botRightQuad = lg.newQuad(inst.quadSize * 2,inst.quadSize * 2, inst.quadSize,inst.quadSize, inst.texture)

    table.insert(MenuButton.list, inst)

    return inst
end


--- Updates the hover flag based on the current cursor position.
function MenuButton.setHover(self)
    local mx,my = Controller:getCursorPos()

    self.hover = mx > self.x and
    mx < self.x + self.w and
    my > self.y and
    my < self.y + self.h
end


--- Fires the callback when the button is hovered and the select action fires.
function MenuButton.activateButton(self)
    if self.hover and Controller:isMenuSelecting() then
        self.func()
    end
end


--- Runs hover detection and click activation.
function MenuButton.update(self)
    self:setHover()
    self:activateButton()
end


--- Draws the 9-slice button sprite in the normal or hovered state.
function MenuButton.drawBox(self)
    local texture = self.texture

    lg.setColor(1,1,1)
    if self.hover then texture = self.textureHover end
    lg.rectangle("fill", self.x,self.y,self.w,self.h)

    lg.draw(texture, self.topLeftQuad, self.x,self.y, 0, self.textureScale,self.textureScale)
    lg.draw(texture, self.topMidQuad, self.x + self.drawQuadSize,self.y, 0,
        (self.w - self.drawQuadSize * 2) / self.quadSize, self.textureScale)
    lg.draw(texture, self.topRightQuad, self.x + self.w - self.drawQuadSize,self.y, 0,
        self.textureScale,self.textureScale)

    lg.draw(texture, self.midLeftQuad, self.x,self.y + self.drawQuadSize, 0, self.textureScale,
        (self.h - self.drawQuadSize * 2) / self.quadSize)
    lg.draw(texture, self.midMidQuad, self.x + self.drawQuadSize,self.y + self.drawQuadSize, 0,
        (self.w - self.drawQuadSize * 2) / self.quadSize,
        (self.h - self.drawQuadSize * 2) / self.quadSize)
    lg.draw(texture, self.midRightQuad, self.x + self.w - self.drawQuadSize,self.y + self.drawQuadSize, 0,
        self.textureScale,(self.h - self.drawQuadSize * 2) / self.quadSize)

    lg.draw(texture, self.botLeftQuad, self.x,self.y + self.h - self.drawQuadSize, 0,
        self.textureScale,self.textureScale)
    lg.draw(texture, self.botMidQuad, self.x + self.drawQuadSize,self.y + self.h - self.drawQuadSize, 0,
        (self.w - self.drawQuadSize * 2) / self.quadSize, self.textureScale)
    lg.draw(texture, self.botRightQuad, self.x + self.w - self.drawQuadSize,self.y + self.h - self.drawQuadSize,
        0, self.textureScale,self.textureScale)
end


--- Draws the button label text centred within the button bounds.
function MenuButton.drawLabel(self)
    local stringHeight = 72
    local label = self.label
    if type(label) == "table" then
        label = get_localized(label)
    end

    lg.setColor(200 / 255,225 / 255,235 / 255)
    lg.printf(label, self.x,self.y + (self.h - stringHeight) * .5, self.w, "center")
end


--- Draws the button box and label.
function MenuButton.draw(self)
    self:drawBox()
    self:drawLabel()
end


return file
