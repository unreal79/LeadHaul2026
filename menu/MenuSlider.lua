-- Horizontal slider widget for adjusting numeric settings in menus.
local file = {priority = 15}

img_menuSlider = lg.newImage("assets/hud/slider.png")
img_menuSliderHover = lg.newImage("assets/hud/sliderHover.png")

MenuSlider = {list = {}}


--- Creates a slider with label, range, step size, and a value-change callback.
function MenuSlider:new(func, label, x,y,w,h, steps, defaultValue, minValue, maxValue, labelOffset, labelWidth)
    local inst = Class:init(MenuSlider)

    inst.func = func
    inst.label = label
    inst.x = x
    inst.y = y
    inst.w = w or 600
    inst.h = h or 75
    inst.steps = steps or 0.0001
    inst.minValue = minValue
    inst.maxValue = maxValue
    inst.labelOffset = labelOffset
    inst.labelWidth = labelWidth

    inst.value = defaultValue or .5

    if inst.minValue ~= nil and inst.maxValue ~= nil then
        inst.value = max(0, min(1, (inst.value - inst.minValue) / (inst.maxValue - inst.minValue)))
    end

    inst.hover = false

    if inst.x == "center" then
        inst.x = 960 - inst.w * .5
    end

    table.insert(MenuSlider.list, inst)

    return inst
end


--- Updates the hover flag based on the current cursor position.
function MenuSlider.setHover(self)
    local mx,my = Controller:getCursorPos()

    self.hover = mx > self.x and
    mx < self.x + self.w and
    my > self.y and
    my < self.y + self.h
end


--- Snaps the value to the nearest step and calls the callback while dragging.
function MenuSlider.setValue(self)
    local mx,my = Controller:getCursorPos()

    if self.hover and Controller:isMenuHolding() then
        local position = max(0, min(1, (mx - self.x) / self.w))

        if self.minValue ~= nil and self.maxValue ~= nil then
            local actualValue = self.minValue + position * (self.maxValue - self.minValue)
            actualValue = floor((actualValue - self.minValue) / self.steps + .5) * self.steps + self.minValue
            actualValue = max(self.minValue, min(self.maxValue, actualValue))

            self.value = (actualValue - self.minValue) / (self.maxValue - self.minValue)
            self.func(actualValue)
        else
            self.value = floor(position / self.steps + .5) * self.steps
            self.value = max(0, min(1, self.value))

            self.func(self.value)
        end
    end
end


--- Runs hover detection and value update.
function MenuSlider.update(self)
    self:setHover()
    self:setValue()
end


--- Draws the slider track line and the draggable handle.
function MenuSlider.drawSlide(self)
    local slideWidth = 24
    local lineHeight = 6
    local img = img_menuSlider

    if self.hover then img = img_menuSliderHover end

    lg.setColor(1,1,1)
    lg.rectangle("fill", self.x,self.y + self.h * .5 - lineHeight * .5,self.w,lineHeight)

    lg.setColor(1,1,1)
    local slideX = self.x + self.w * self.value - slideWidth * .5
    lg.draw(img, slideX,self.y, 0, slideWidth / img:getWidth(),3, 0,0)
end


--- Draws the slider label text to the right of the track.
function MenuSlider.drawLabel(self)
    local stringHeight = 66
    local labelOffset = 30
    local label = self.label
    if type(label) == "table" then
        label = get_localized(label)
    end

    local labelXOffset = self.labelOffset or labelOffset
    local labelWidth = self.labelWidth or self.w

    lg.setColor(1,1,1)
    lg.printf(label, self.x + self.w + labelXOffset,self.y + (self.h - stringHeight) * .5, labelWidth, "left")
end


--- Draws the slider track and label.
function MenuSlider.draw(self)
    self:drawSlide()
    self:drawLabel()
end


return file
