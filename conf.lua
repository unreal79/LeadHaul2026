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
    base_res_x = 1280 -- base resolution for scaling, not necessarily the actual window size
    base_res_y = 720 -- base resolution for scaling, not necessarily the actual window size
    t.window.width = base_res_x
    t.window.height = base_res_y
    t.version = "11.5" -- minimum required LÖVE version
    t.window.highdpi = true -- enable high DPI mode for better scaling
    t.window.usedpiscale = true -- use high DPI scaling
end
