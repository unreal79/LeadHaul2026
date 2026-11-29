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
font_iosevkaCharon32 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 32)
font_iosevkaCharon42 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 42)
font_iosevkaCharon48 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 48)
font_iosevkaCharon54 = lg.newFont("assets/fonts/IosevkaCharon-Medium.ttf", 54)

require("libs.errorhandler")
utf8 = require("utf8")
require("utils")

language = 1 -- default to English
require("src/Localization")
io.popen("chcp 65001") -- set console code page to UTF-8
set_UI_language() -- switch to English (United States) for error messages

Tick = require("libs.tick")
g3d = require("g3d")
Webp = require("libs.love-webp") -- DLLs
JsonLib = require("libs.json")
FileHandler = require("FileHandler")
LoadingScreen = require("LoadingScreen")
KnifeTimer = require("libs.knife.timer")
GlobalTimers = {}

lighting_enabled = true
fog_enabled = true
FXAA_enabled = true
bloom_enabled = true -- in postprocessing
SSAO_enabled = true
normal_mapping_enabled = true -- for walls, floors, and ceilings
is_out_of_focus = false -- will be set to true when window loses focus, and false when regains it
SoundSources = {} -- to store paused audio sources when window loses focus

TICK_RATE = 1 / 60 -- default tick rate: 60 ticks per second (independent of actual frame rate)
HDT_RATE = 1 / 30 -- maximum half delta time rate (1/300 is slowmo), affects animation speed and mouse

-- Global variables
hdt = 0 -- half delta time
time = 0 -- accumulated time since the start of the game
World = nil
WorldSpawner = nil
Player = nil
Canvas = nil
audioSources = {}


function love.load()
    if not DEBUG then
        local system_info = get_system_info()
        for k, v in pairs(system_info) do
            print_log(tostring(k) .. ": " .. tostring(v))
        end
    end

    Tick.rate = TICK_RATE
    lg.setDefaultFilter("nearest", "nearest", 8)
    love.window.setFullscreen(true)

    if not LoadingScreen:begin() then -- start the loading screen
        love.event.quit()
        return
    end

    local requireComplete = FileHandler:requireFiles({"src", "libs", "menu", "objects"},
        {"tick.lua", "timer.lua", "json.lua", "love-webp.lua"},
        function(current, total, path, finalTotal) -- callback for file loading progress
            return LoadingScreen:fileLoaded(current, total, path, finalTotal)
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

    -- DEBUG: uncomment if you want to take screenshot 2 seconds after loading the game
    -- KnifeTimer.after(2.0, function()
    --     take_screenshot("test1.png")
    --     print_log("Scheduled screenshot in 2 seconds.")
    -- end):group(GlobalTimers)
end


function love.update(dt)
    if is_out_of_focus then
        return
    end
    KnifeTimer.update(dt, GlobalTimers)
    g3d.beginUpdate()
    hdt = math.min(dt, HDT_RATE) -- affects animation speed. 300 = slowmo
    time = time + hdt
    FileHandler:updateScripts()
end


function love.draw(dt)
    if not Screen or not Screen.canvas or is_out_of_focus then
        return
    end

    local renderAlpha = 1
    if Game.state == "playing" then
        renderAlpha = Tick.accum / Tick.rate
    end
    g3d.beginRender(renderAlpha)
        Lighting:update()

        -- lg.setShader()
        -- lg.setBlendMode("alpha", "alphamultiply")
        lg.setDepthMode("lequal", true)
        -- lg.setMeshCullMode("back")
        lg.setCanvas({Screen.canvas, depth = true})
        lg.clear(0, 0, 0, 1, true, true)
        lg.setColor(1, 1, 1, 1)

        FileHandler:drawScripts()
        lg.setCanvas()

        -- The FXAA pass runs inside Hud.drawScreen() after bloom and SSAO.
        FileHandler:drawScriptsAfter()
    g3d.endRender()

    if DEBUG then
        -- FPS counter
        lg.setColor(0.5, 0.5, 0.8)
        lg.setFont(font_iosevkaCharon16)
        lg.print("FPS: "..love.timer.getFPS()..", X: "..floor(Player.x)..", Z: "..floor(Player.z),
                base_res_x - 300,10)
    end
end


function love.focus(focused)
    is_out_of_focus = not focused
    if focused then
        if SoundSources then
            love.audio.play(SoundSources)
        end
        SoundSources = nil
    else
        SoundSources = love.audio.pause()
    end
end
