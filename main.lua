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

font_iosevkaCharon12 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 12)
font_iosevkaCharon16 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 16)
font_iosevkaCharon18 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 18)
font_iosevkaCharon32 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 32)

require("libs.errorhandler")
utf8 = require("utf8")
require("utils")

language = 1 -- default to English
require("src/Localization")
io.popen("chcp 65001") -- set console code page to UTF-8
set_UI_language() -- switch to English (United States) for error messages

g3d = require("g3d")
Webp = require("libs.love-webp") -- DLLs
JsonLib = require("libs.json")
FileHandler = require("FileHandler")
LoadingScreen = require("LoadingScreen")

lighting_enabled = true
fog_enabled = true
FXAA_enabled = true
bloom_enabled = true -- in postprocessing
SSAO_enabled = true
normal_mapping_enabled = true -- for walls, floors, and ceilings

MAX_LIGHTS = 32
AMBIENT_COLOR = {0.14, 0.13, 0.15} -- Ambient colour for the whole level (acts as scene-wide minimum brightness).
FOG_COLOR = {170/255, 200/255, 230/255} -- light blue atmospheric fog
FOG_NEAR = 2.0
FOG_FAR = 32.0
FOG_DENSITY = 0.85
NORMAL_MAP_STRENGTH = 1.0

-- Global variables
hdt = 0 -- half delta time, clamped to avoid large jumps
time = 0 -- accumulated time since the start of the game
World = nil
WorldSpawner = nil
Player = nil
Canvas = nil
audioSources = {}


function love.load()
    lg.setDefaultFilter("nearest", "nearest", 8)
    love.window.setFullscreen(true)

    if not LoadingScreen:begin() then
        love.event.quit()
        return
    end

    local requireComplete = FileHandler:requireFiles({"src", "libs", "menu", "objects"},
        function(current, total, path) -- callback for file loading progress
            return LoadingScreen:fileLoaded(current, total, path)
        end
    )
    if not requireComplete then
        love.event.quit()
        return
    end

    if not LoadingScreen:prepareInit(#FileHandler.scriptList) then
        love.event.quit()
        return
    end

    local initComplete = FileHandler:initScripts(
        function(current, total, path) -- callback for script initialization progress
            return LoadingScreen:scriptInitialized(current, total, path)
        end
    )
    if not initComplete then
        love.event.quit()
        return
    end

    g3d.shader:send("fogColor", FOG_COLOR)
    g3d.shader:send("fogNear", FOG_NEAR)
    g3d.shader:send("fogFar", FOG_FAR)
    g3d.shader:send("fogDensity", FOG_DENSITY)
end


function love.update(dt)
    hdt = math.min(dt, 1 / 30) -- affects animation speed. 300 = slowmo
    time = time + hdt
    FileHandler:updateScripts()
end


function love.draw(dt)
    if not Screen or not Screen.canvas then
        return
    end

    lg.setCanvas({Screen.canvas, depth = true})
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)

    FileHandler:drawScripts()
    lg.setCanvas()

    -- The FXAA pass runs inside Hud.drawScreen() after bloom and SSAO.
    FileHandler:drawScriptsAfter()

    if DEBUG then
        -- FPS counter
        lg.setColor(0.5, 0.5, 0.8)
        lg.setFont(font_iosevkaCharon12)
        lg.print("FPS: "..love.timer.getFPS()..", X: "..floor(Player.x)..", Z: "..floor(Player.z), 10,10)
    end
end
