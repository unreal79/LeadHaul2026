-- Main file

lg = love.graphics
la = love.audio
lm = love.mouse
lk = love.keyboard
lf = love.filesystem
li = love.image
lt = love.timer
lw = love.window
max = math.max
min = math.min
rad = math.rad
deg = math.deg
sin = math.sin
cos = math.cos
tan = math.tan
atan = math.atan
floor = math.floor
ceil = math.ceil
abs = math.abs
random = love.math.random
pi = math.pi

font_mplusrounded12 = lg.newFont("assets/fonts/MPLUSRounded1c-Regular.ttf", 12)
font_mplusrounded16 = lg.newFont("assets/fonts/MPLUSRounded1c-Regular.ttf", 16)

require("libs.errorhandler")
utf8 = require("utf8")
require("utils")

io.popen("chcp 65001") -- set console code page to UTF-8
set_UI_language() -- switch to English (United States) for error messages

g3d = require("g3d")
Webp = require("libs.love-webp")
FileHandler = require("src.FileHandler")

local FLICKER_INTENSITY  = 0.03 -- 0 = no flicker, 1 = full flicker
local WAVE_INTENSITY     = 2.5 -- 0 = no jitter, 1 = big wave distortion
local CONTRAST_A         = 0.8 -- layer A: semi-contrasty (0=soft, 1=full binary)
local CONTRAST_B         = 0.0 -- layer B: soft grayscale, blended at 50%/50%
local COLOR_DARK         = {78/255, 23/255, 24/255} -- sandal wood red
local COLOR_LIGHT        = {212/255, 175/255, 55/255} -- muted gold

local begotten_canvas = nil
local prev_canvas     = nil
local begotten_shader = nil
local color_drift = 0.0 -- -1 = negative color drift, 0 = no color drift, 1 = color drift

-- Global variables
hdt = 0 -- half delta time, clamped to avoid large jumps
time = 0 -- accumulated time since the start of the game
World = nil
WorldSpawner = nil
Player = nil
Canvas = nil
audioSources = {}


function love.load()
    lg.setDefaultFilter("nearest")

    FileHandler:requireFiles("src")
    FileHandler:requireFiles("libs")
    FileHandler:requireFiles("menu")
    FileHandler:requireFiles("objects")
    FileHandler:initScripts()

    love.window.setFullscreen(true)

    local w, h = lg.getDimensions()
    begotten_canvas = lg.newCanvas(w, h)
    prev_canvas     = lg.newCanvas(w, h)
    begotten_shader = lg.newShader("assets/shaders/begotten.glsl")
    begotten_shader:send("flickerIntensity", FLICKER_INTENSITY)
    begotten_shader:send("waveIntensity",    WAVE_INTENSITY)
    begotten_shader:send("contrastA",        CONTRAST_A)
    begotten_shader:send("contrastB",        CONTRAST_B)
    begotten_shader:send("colorDark",        COLOR_DARK)
    begotten_shader:send("colorLight",       COLOR_LIGHT)
    lg.setCanvas(prev_canvas)
        lg.clear(0, 0, 0, 1)
    lg.setCanvas()
end


function love.update(dt)
    hdt = math.min(dt, 1 / 30) -- affects animation speed. 300 = slowmo
    time = time + hdt
    FileHandler:updateScripts()
end


function love.draw(dt)
    if not begotten_canvas or not prev_canvas or not begotten_shader then
        return
    end

    -- === Render scene to canvas (between CameraMgr.attach / detach) ===
    lg.setCanvas({ begotten_canvas, depth = true })
        lg.clear(0, 0, 0, 1)
        lg.setColor(1, 1, 1, 1)

        FileHandler:drawScripts()
    lg.setCanvas()

    -- === Apply Begotten post-process shader to the full canvas ===
    begotten_shader:send("time",             love.timer.getTime())
    begotten_shader:send("resolution",       {lg.getWidth(), lg.getHeight()})
    begotten_shader:send("prevFrame",        prev_canvas)
    color_drift = math.sin(love.timer.getTime()) * 0.7 -- oscillates between -0.7 and 0.7
    begotten_shader:send("colorDrift",       color_drift)

    -- Force the post-process pass to use the real screen size, not any leftover transform/scale
    -- from previous 2D or UI drawing. This prevents the shader result from appearing zoomed into
    -- only the top-left corner of the window.
    lg.push()
        lg.origin()
        lg.scale(1, 1)
        -- lg.setShader(begotten_shader)
            lg.setColor(1, 1, 1, 1)
            lg.draw(begotten_canvas, 0, 0, 0, lg.getWidth() / begotten_canvas:getWidth(),
                    lg.getHeight() / begotten_canvas:getHeight())
        -- lg.setShader()
    lg.pop()

    -- === Copy raw scene to prev_canvas for temporal ghosting next frame ===
    lg.setCanvas(prev_canvas)
        lg.clear(0, 0, 0, 1)
        lg.draw(begotten_canvas, 0, 0)
    lg.setCanvas()

    -- === Draw HUD and overlay elements after the Begotten pass, without applying the shader again ===
    FileHandler:drawScriptsAfter()

    -- FPS counter
    lg.setColor(0.5, 0.5, 0.8)
    lg.setFont(font_mplusrounded12)
    lg.print("FPS: "..love.timer.getFPS()..", X: "..floor(Player.x)..", Z: "..floor(Player.z), 10,10)
end
