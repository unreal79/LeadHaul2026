-- Simple image element for use inside menus.
local file = {priority = 15}

MenuImage = {list = {}}


--- Creates a menu image element at the given screen position.
function MenuImage:new(img, x,y, sx,sy)
    local inst = Class:init(MenuImage)

    inst.img = img
    inst.x = x
    inst.y = y
    inst.sx = sx or 3
    inst.sy = sy or inst.sx

    table.insert(MenuImage.list, inst)

    return inst
end


--- Draws the image at its stored position.
function MenuImage.draw(self)
    lg.setColor(1,1,1)
    lg.draw(self.img, self.x,self.y, 0, self.sx,self.sy)
end


return file
