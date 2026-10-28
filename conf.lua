function love.conf(t)
    DEBUG = true
    if DEBUG == nil then
        DEBUG = false
    end

	t.identity = "Lead haul"
	t.title = "Lead haul"
	t.console = true
	t.window.vsync = true
	t.window.depth = 16
	t.window.msaa = 0
	t.window.icon = "assets/icon.png"
	t.window.height = 720
	t.window.width = 1280
end
