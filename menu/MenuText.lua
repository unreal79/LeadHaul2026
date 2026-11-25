-- Text label element with a drop shadow for use inside menus.
local file = {priority = 15}

MenuText = {list = {}}


--- Creates a text element with colour, alignment, position, and optional scale.
function MenuText:new(label, color, x,y, align, r,sx,sy)
    local inst = Class:init(MenuText)

    inst.label = label
    inst.color = color or {1,1,1,1}
    inst.x = x or "center"
    inst.y = y or 0
    inst.align = align or "center"
    inst.r = r or 0
    inst.sx = sx or 1
    inst.sy = sy or inst.sx

    if inst.x == "center" then
        inst.x = 960
    end

    table.insert(MenuText.list, inst)

    return inst
end


--- Draws the text with a drop shadow offset.
function MenuText.drawLabel(self)
    local w = 10^5
    local x = self.align == "center" and self.x - w * .5 * self.sx or self.x
    local label = self.label
    if type(label) == "table" then
        label = get_localized(label)
    end

    local shadowOffset = 6
    lg.setColor(0,0,0, .5)
    lg.printf(label, x + shadowOffset,self.y + shadowOffset, w, self.align, self.r, self.sx,self.sy)

    lg.setColor(self.color)
    lg.printf(label, x,self.y, w, self.align, self.r, self.sx,self.sy)
end


--- Entry point for drawing the text element.
function MenuText.draw(self)
    self:drawLabel()
end


return file
