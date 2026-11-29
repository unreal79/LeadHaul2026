-- Loading screen rendered manually while the game modules and assets initialize.
local LoadingScreen = {
    phase = t.loading,
    status = get_localized(t.loading_progress, 0,0),
    detail = get_localized(t.preparing_module_list),
    progress = 0,
    shouldQuit = false,
    requireCurrent = 0,
    requireTotal = 0,
    initCurrent = 0,
    initTotal = 0,
}

local BACKGROUND_COLOR = {0.025, 0.032, 0.035, 1}
local PANEL_COLOR = {0.045, 0.058, 0.061, 1}
local GRID_COLOR = {0.25, 0.34, 0.33, 0.08}
local BORDER_COLOR = {0.48, 0.55, 0.53, 0.28}
local TEXT_COLOR = {0.88, 0.91, 0.89, 1}
local MUTED_COLOR = {0.55, 0.62, 0.60, 0.82}
local TRACK_COLOR = {0.11, 0.14, 0.14, 1}
local ACCENT_COLOR = {0.88, 0.43, 0.18, 1}
local SECONDARY_COLOR = {0.28, 0.70, 0.61, 1}

local getAsyncKeyState = nil -- Function to check the state of a pressed key asynchronously on Windows
if love.system and love.system.getOS() == "Windows" then
    local ffi = require("ffi")
    ffi.cdef[[
        short GetAsyncKeyState(int vKey);
    ]]
    getAsyncKeyState = ffi.C.GetAsyncKeyState
end


--- Limits a value to the range from zero to one.
local function clampUnit(value)
    return max(0, min(1, value))
end


--- Draws the restrained grid and corner details behind the loading interface.
local function drawBackdrop(width, height)
    lg.clear(BACKGROUND_COLOR)

    lg.setColor(PANEL_COLOR)
    lg.rectangle("fill", 0, 0, width, height * 0.26)
    lg.rectangle("fill", 0, height * 0.74, width, height * 0.26)

    lg.setColor(GRID_COLOR)
    local gridSize = max(48, floor(height / 15))
    for x = 0, width, gridSize do
        lg.line(x, 0, x, height)
    end
    for y = 0, height, gridSize do
        lg.line(0, y, width, y)
    end

    local margin = max(28, floor(min(width, height) * 0.045))
    local corner = max(24, floor(margin * 1.25))
    local lineWidth = max(1, floor(height / 720))
    lg.setLineWidth(lineWidth)
    lg.setColor(BORDER_COLOR)
    lg.line(margin, margin + corner, margin, margin, margin + corner, margin)
    lg.line(width - margin - corner, margin, width - margin, margin, width - margin, margin + corner)
    lg.line(margin, height - margin - corner, margin, height - margin, margin + corner, height - margin)
    lg.line(width - margin - corner, height - margin, width - margin, height - margin, width - margin, height - margin - corner)
end


--- Draws the loading title and current file counter at the screen centre.
local function drawStatus(width, height, status, detail, progress)
    local centerY = height * 0.5
    local markerWidth = max(30, floor(width * 0.028))
    local markerHeight = max(3, floor(height / 240))

    lg.setColor(ACCENT_COLOR)
    lg.rectangle("fill", (width - markerWidth) / 2, centerY - 50, markerWidth, markerHeight)

    lg.setFont(font_iosevkaCharon32)
    lg.setColor(TEXT_COLOR)
    lg.printf(get_localized(t.loading), 0, centerY - 24, width, "center")

    lg.setColor(MUTED_COLOR)
    lg.printf(status, 0, centerY + 30, width, "center")

    local detailWidth = min(width * 0.76, 960)
    lg.setColor(BORDER_COLOR)
    lg.printf(detail, (width - detailWidth) / 2, centerY + 80, detailWidth, "center")

    local segmentCount = 5
    local segmentSize = max(3, floor(height / 240))
    local segmentGap = segmentSize * 2
    local segmentGroupWidth = segmentCount * segmentSize + (segmentCount - 1) * segmentGap
    local segmentX = (width - segmentGroupWidth) / 2
    local litSegments = ceil(progress * segmentCount)
    for i = 1, segmentCount do
        if i <= litSegments and progress > 0 then
            lg.setColor(i == litSegments and SECONDARY_COLOR or BORDER_COLOR)
        else
            lg.setColor(0.16, 0.20, 0.20, 0.70)
        end
        lg.rectangle("fill", segmentX + (i - 1) * (segmentSize + segmentGap), centerY + 76, segmentSize, segmentSize)
    end
end


--- Draws a segmented progress bar with its stage label and percentage.
local function drawProgress(width, height, phase, progress)
    local barWidth = min(width * 0.72, 960)
    local barHeight = max(6, floor(height / 120))
    local barX = (width - barWidth) / 2
    local barY = height - max(60, floor(height * 0.09))
    local completedWidth = floor((barWidth - 2) * progress)

    lg.setFont(font_iosevkaCharon32)
    lg.setColor(MUTED_COLOR)
    local phaseLabel = type(phase) == "table" and get_localized(phase) or phase
    lg.print(phaseLabel, barX, barY - 40)
    lg.printf(floor(progress * 100 + 0.5) .. "%", barX, barY - 40, barWidth, "right")

    lg.setColor(TRACK_COLOR)
    lg.rectangle("fill", barX, barY, barWidth, barHeight)

    if completedWidth > 0 then
        lg.setColor(SECONDARY_COLOR)
        lg.rectangle("fill", barX + 1, barY + 1, completedWidth, barHeight - 2)
    end

    lg.setLineWidth(1)
    lg.setColor(BORDER_COLOR)
    lg.rectangle("line", barX, barY, barWidth, barHeight)

    lg.setColor(BACKGROUND_COLOR)
    for segment = 1, 7 do
        local x = barX + floor(barWidth * segment / 8)
        lg.rectangle("fill", x, barY, 1, barHeight)
    end

    lg.setColor(ACCENT_COLOR)
    lg.rectangle("fill", barX, barY, 3, barHeight)
    if progress >= 1 then
        lg.rectangle("fill", barX + barWidth - 3, barY, 3, barHeight)
    end
end


--- Returns the loading status text exposed by FileHandler progress callbacks.
local function formatStatus(current, total)
    return get_localized(t.loading_progress, current,total)
end


--- Polls keyboard state and requests an immediate exit for Alt+F4.
function LoadingScreen:pollKeyboardExit()
    local altDown = lk.isDown("lalt", "ralt")
    local f4Down = lk.isDown("f4")

    if getAsyncKeyState then
        altDown = getAsyncKeyState(0x12) < 0 or altDown
        f4Down = getAsyncKeyState(0x73) < 0 or f4Down
    end

    if altDown and f4Down then
        if not self.shouldQuit then
            self.shouldQuit = true
            love.event.quit()
        end

        return true
    end

    return false
end


--- Resets the loading display and presents its initial state immediately.
function LoadingScreen:begin()
    self.phase = t.loading
    self.status = formatStatus(0, 0)
    self.detail = get_localized(t.preparing_module_list)
    self.progress = 0
    self.shouldQuit = false
    self.requireCurrent = 0
    self.requireTotal = 0
    self.initCurrent = 0
    self.initTotal = 0
    return self:present()
end


--- Updates progress while FileHandler requires source files.
function LoadingScreen:fileLoaded(current, total, path, finalTotal)
    self.requireCurrent = current
    self.requireTotal = total
    self.phase = t.loading

    if finalTotal and finalTotal >= total then
        self.initTotal = finalTotal - total
    end

    local combinedCurrent = self.requireCurrent + self.initCurrent
    local combinedTotal = self.requireTotal + self.initTotal
    if combinedTotal > 0 then
        self.status = formatStatus(combinedCurrent, combinedTotal)
        self.progress = clampUnit(combinedCurrent / combinedTotal)
    else
        self.status = formatStatus(0, 0)
        self.progress = 0
    end

    self.detail = path or get_localized(t.preparing_module_list)
    return self:present()
end


--- Adds the initialization stage to the same loading progress.
function LoadingScreen:prepareInit(total)
    self.initCurrent = 0
    self.initTotal = total
    self.phase = t.loading

    local combinedTotal = self.requireTotal + self.initTotal
    local combinedCurrent = self.requireCurrent + self.initCurrent
    self.status = formatStatus(combinedCurrent, combinedTotal)

    if combinedTotal > 0 then
        self.progress = clampUnit(combinedCurrent / combinedTotal)
    else
        self.progress = 1
    end

    self.detail = get_localized(t.preparing_game_systems)
    return self:present()
end


--- Updates and presents the loading screen immediately before a script initializes.
function LoadingScreen:beforeScriptInit(current, total, path)
    self.initCurrent = current
    self.initTotal = total
    self.phase = t.loading

    local combinedCurrent = self.requireCurrent + self.initCurrent
    local combinedTotal = self.requireTotal + self.initTotal
    self.status = formatStatus(combinedCurrent, combinedTotal)
    self.progress = combinedTotal > 0 and clampUnit(combinedCurrent / combinedTotal) or 1
    self.detail = path or get_localized(t.preparing_game_systems)
    return self:present()
end


--- Updates progress while FileHandler initializes systems and loads assets.
function LoadingScreen:scriptInitialized(current, total, path)
    self.initCurrent = current
    self.initTotal = total
    self.phase = t.loading

    local combinedCurrent = self.requireCurrent + self.initCurrent
    local combinedTotal = self.requireTotal + self.initTotal
    self.status = formatStatus(combinedCurrent, combinedTotal)
    self.progress = combinedTotal > 0 and clampUnit(combinedCurrent / combinedTotal) or 1
    self.detail = path or get_localized(t.preparing_game_systems)
    return self:present()
end


--- Draws a complete loading frame into the active window and presents it manually.
function LoadingScreen:present()
    if self:pollKeyboardExit() then
        return false
    end

    local previousFont = lg.getFont()
    local windowWidth, windowHeight = lg.getDimensions()
    local width, height = base_res_x,base_res_y

    lg.push()
        lg.origin()
        lg.setCanvas()
        lg.setShader()
        lg.setScissor()
        lg.setDepthMode()
        lg.setBlendMode("alpha", "alphamultiply")
        lg.scale(windowWidth / width, windowHeight / height)

        drawBackdrop(width, height)
        drawStatus(width, height, self.status, self.detail, self.progress)
        drawProgress(width, height, self.phase, self.progress)

        lg.present()
    lg.pop()
    lg.setFont(previousFont)

    return true
end


return LoadingScreen
