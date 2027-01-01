function love.conf(t)
    -- DEBUG = true
    if DEBUG == nil then
        DEBUG = false
    end

    t.identity = "Lead haul 2026"
    t.title = "Lead Haul 2026"
    if DEBUG then
        t.console = true
    else
        t.console = false
    end
    t.window.vsync = true
    t.window.depth = 16
    t.window.msaa = 0
    t.window.icon = "assets/icon.png"
    base_res_x = 1920 -- base resolution
    base_res_y = 1080 -- base resolution
    t.window.width = 1280 -- initial window size
    t.window.height = 720 -- initial window size
    t.version = "11.5" -- minimum required LÖVE version
    t.window.highdpi = true -- enable high DPI mode for better scaling
    t.window.usedpiscale = true -- use high DPI scaling

    UI_SCALE = 1.0 -- global UI scale factor
    MAX_LIGHTS = 32 -- maximum number of dynamic lights in the scene
    AMBIENT_COLOR = {0.14, 0.13, 0.15} -- Ambient colour for the whole level (acts as scene-wide minimum brightness).
    FOG_COLOR = {170/255, 200/255, 230/255} -- light blue atmospheric fog
    FOG_NEAR = 2.0 -- distance at which fog starts
    FOG_FAR = 32.0 -- distance at which fog is fully opaque
    FOG_DENSITY = 0.85 -- density of the fog
    NORMAL_MAP_STRENGTH = 1.0 -- strength of normal mapping effect
    use_printscreen_to_clipboard = true -- enable custom capturing screenshots to the clipboard
end
