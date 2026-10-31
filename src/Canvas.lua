-- Utility helpers for creating canvases and reading/writing pixel data.
local file = {priority = 0}

Canvas = {}


--- Creates a new CanvasCanvas instance.
function Canvas:new()
    local inst = Class:init(Canvas)
    return inst
end


--- Creates a canvas from an image, applying an optional colour tint.
function Canvas.fromImage(img, color)
    color = color or {1,1,1}

    local canvas = lg.newCanvas(img:getWidth(), img:getHeight())
    local canvas_def = lg.getCanvas()
    local canvas_r, canvas_g, canvas_b, canvas_a = lg.getColor()

    lg.setCanvas(canvas)
        lg.scale(1 / Hud.scaleX, 1 / Hud.scaleY)
        lg.setColor(color)
        lg.draw(img, 0,0)
        lg.scale(Hud.scaleX, Hud.scaleY)
    lg.setCanvas(canvas_def)
    lg.setColor(canvas_r, canvas_g, canvas_b, canvas_a)

    return canvas
end


--- Reads a pixel from ImageData, clamping coordinates to valid bounds.
function Canvas.getPixel(data, x,y)
    if not data then return 0,0,0,0 end

    local w, h = data:getWidth(), data:getHeight()

    local r,g,b,a = data:getPixel(
        max(0, min(w - .00001, x)),
        max(0, min(h - .00001, y))
    )

    return r, g, b, a
end


--- Writes an RGBA pixel into ImageData at the given coordinates.
function Canvas.setPixel(data, x,y, color)
    data:setPixel(x,y, color[1],color[2],color[3], color[4] or 1)
end


--- Initializes the CanvasCanvas singleton.
function file:init()
    Canvas = Canvas:new()
end


return file
