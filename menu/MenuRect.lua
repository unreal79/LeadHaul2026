-- Solid-colour rectangle element for use inside menus.
local file = {priority = 15}

MenuRect = {list = {}}


--- Creates a solid coloured rectangle element.
function MenuRect:new(color, x,y,w,h)
    local inst = Class:init(MenuRect)

    inst.color = color
    inst.x = x
    inst.y = y
    inst.w = w
    inst.h = h

    table.insert(MenuRect.list, inst)

    return inst
end


--- Draws the filled rectangle with its stored colour.
function MenuRect.drawRect(self)
    lg.setColor(self.color)
    lg.rectangle("fill", self.x,self.y, self.w,self.h)
end


--- Entry point for drawing the rect element.
function MenuRect.draw(self)
    self:drawRect()
end


return file
