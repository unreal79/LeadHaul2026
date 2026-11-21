function love.conf(t)
    DEBUG = true
    if DEBUG == nil then
        DEBUG = false
    end

    t.identity = "Lead haul 2026"
    t.title = "Lead haul 2026"
    t.console = true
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
end
