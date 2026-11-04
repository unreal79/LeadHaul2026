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
    t.window.width = 1280
    t.window.height = 720
end
