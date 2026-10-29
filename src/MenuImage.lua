-- Simple image element for use inside menus.
local file = {priority = 15}

MenuImage = {list = {}}


--- Creates a menu image element at the given screen position.
function MenuImage:new(img, x,y)
    local inst = Class:init(MenuImage)

    inst.img = img
    inst.x = x
    inst.y = y

    table.insert(MenuImage.list, inst)

    return inst
end


--- Draws the image at its stored position.
function MenuImage.draw(self)
    lg.setColor(1,1,1)
    lg.draw(self.img, self.x,self.y)
end


return file
