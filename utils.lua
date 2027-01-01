-- Useful utility functions

local ffi = require("ffi")

local ffi_null = ffi.cast("void*", 0) -- null pointer

-- Windows API helpers
ffi.cdef([[
    typedef void* HANDLE;
    typedef unsigned int UINT;
    typedef unsigned short WORD;
    typedef unsigned long DWORD;
    typedef unsigned __int64 SIZE_T;
    typedef long LONG;
    typedef int BOOL;
    typedef struct {
        DWORD biSize;
        LONG biWidth;
        LONG biHeight;
        WORD biPlanes;
        WORD biBitCount;
        DWORD biCompression;
        DWORD biSizeImage;
        LONG biXPelsPerMeter;
        LONG biYPelsPerMeter;
        DWORD biClrUsed;
        DWORD biClrImportant;
    } BITMAPINFOHEADER;
    typedef struct {
        DWORD cb;
        DWORD PageFaultCount;
        SIZE_T PeakWorkingSetSize;
        SIZE_T WorkingSetSize;
        SIZE_T QuotaPeakPagedPoolUsage;
        SIZE_T QuotaPagedPoolUsage;
        SIZE_T QuotaPeakNonPagedPoolUsage;
        SIZE_T QuotaNonPagedPoolUsage;
        SIZE_T PagefileUsage;
        SIZE_T PeakPagefileUsage;
    } PROCESS_MEMORY_COUNTERS;
    HANDLE GetCurrentProcess(void);
    BOOL K32GetProcessMemoryInfo(
        HANDLE hProcess,
        PROCESS_MEMORY_COUNTERS *ppsmemCounters,
        DWORD cb
    );
    int MultiByteToWideChar(unsigned int CodePage, unsigned long dwFlags,
        const char* lpMultiByteStr, int cbMultiByte, WORD* lpWideCharStr, int cchWideChar);
    int WideCharToMultiByte(unsigned int CodePage, unsigned long dwFlags,
        const WORD* lpWideCharStr, int cchWideChar, char* lpMultiByteStr, int cbMultiByte,
        const char* lpDefaultChar, int* lpUsedDefaultChar);
    BOOL OpenClipboard(HANDLE hWndNewOwner);
    BOOL CloseClipboard(void);
    BOOL EmptyClipboard(void);
    HANDLE SetClipboardData(UINT uFormat, HANDLE hMem);
    HANDLE GlobalAlloc(UINT uFlags, size_t dwBytes);
    void* GlobalLock(HANDLE hMem);
    BOOL GlobalUnlock(HANDLE hMem);
    HANDLE GlobalFree(HANDLE hMem);
    typedef struct {
        WORD wYear;
        WORD wMonth;
        WORD wDayOfWeek;
        WORD wDay;
        WORD wHour;
        WORD wMinute;
        WORD wSecond;
        WORD wMilliseconds;
    } SYSTEMTIME;
    void GetLocalTime(SYSTEMTIME* lpSystemTime);
    BOOL CreateDirectoryW(const WORD* lpPathName, void* lpSecurityAttributes);

    WORD SetThreadUILanguage(WORD LangId);
    WORD GetThreadUILanguage(void);
]])


--- sets the Windows UI language for the current thread
--- @param lang integer|nil # the language ID to set (default is 0x0409 for English - United States)
--- @return integer # the previous UI language ID
function set_UI_language(lang)
    lang = lang or 0x0409 -- default to English (United States) if not specified
    print("Windows default UI language: " .. tostring(ffi.C.GetThreadUILanguage()))
    local prev = ffi.C.SetThreadUILanguage(lang)
    print("SetThreadUILanguage returned: " .. tostring(prev))
    print("Current UI language: " .. tostring(ffi.C.GetThreadUILanguage()))
    return prev
end


--  Substring function which gets a substring of `str` from character indices `start` to `stop`
function utf8.sub(str, start, stop)
    local str_length = utf8.len(str)
    start = math.min(start or 1, str_length)
    start = utf8.offset(str, start)
    stop = stop or str_length
    stop = math.min(stop, str_length)
    if stop == -1 then
        stop = str_length
    else
        stop = utf8.offset(str, stop + 1) - 1
    end
    return string.sub(str, start, stop)
end


-- Convert string between code pages (used for readable console output on Windows)
--- @param str any the string to convert
--- @param from_cp integer source code page (e.g. 1251 for Windows-1251)
--- @param to_cp integer target code page (e.g. 65001 for UTF-8)
--- @return string converted string, or original string if conversion fails
function codepage2codepage(str, from_cp, to_cp)
    str = tostring(str) -- ensure str is a string
    if not str then return str end
    local len = #str
    if len == 0 then return str end
    if ffi == nil then return str end

    local wchars = ffi.C.MultiByteToWideChar(from_cp, 0, str, len, nil, 0)
    if wchars == 0 then return str end
    local wbuf = ffi.new("WORD[?]", wchars + 1)
    ffi.C.MultiByteToWideChar(from_cp, 0, str, len, wbuf, wchars + 1)

    local newlen = ffi.C.WideCharToMultiByte(to_cp, 0, wbuf, wchars, nil, 0, nil, nil)
    if newlen == 0 then return str end
    local ubuf = ffi.new("char[?]", newlen + 1)
    ffi.C.WideCharToMultiByte(to_cp, 0, wbuf, wchars, ubuf, newlen + 1, nil, nil)
    return ffi.string(ubuf, newlen)
end


--- Converts a UTF-8 string to the UTF-16 buffer
--- @param text string # UTF-8 encoded string to convert.
--- @return userdata # UTF-16 wide-character buffer
function utf8_to_wide(text)
    local required_chars = ffi.C.MultiByteToWideChar(65001, 0, text, -1, nil, 0)
    if required_chars == 0 then
        error("Failed to convert UTF-8 path to UTF-16", 2)
    end

    local wide_chars = ffi.new("WORD[?]", required_chars)
    local written_chars = ffi.C.MultiByteToWideChar(65001, 0, text, -1, wide_chars, required_chars)
    if written_chars == 0 then
        error("Failed to write UTF-16 string", 2)
    end

    return wide_chars
end


-- Copies Love2D ImageData to Windows clipboard as CF_DIB.
function set_clipboard_image(image_data)
    local CF_DIB = 8 -- clipboard format for device-independent bitmap (DIB)
    local BI_RGB = 0 -- no compression for DIB
    local GMEM_MOVEABLE = 0x0002 -- memory can be moved (required for clipboard)

    if not image_data then
        return false, "missing ImageData"
    end

    if ffi == nil or love.system.getOS() ~= "Windows" then
        return false, "clipboard image copy is only implemented for Windows"
    end

    local width = image_data:getWidth()
    local height = image_data:getHeight()
    local rgba_bytes = image_data:getString()
    local row_stride = width * 4
    local pixel_bytes = row_stride * height
    local header_size = assert(ffi.sizeof("BITMAPINFOHEADER"))
    local total_bytes = header_size + pixel_bytes
    local global_mem = ffi.C.GlobalAlloc(GMEM_MOVEABLE, total_bytes)

    if global_mem == nil or global_mem == ffi_null then
        return false, "GlobalAlloc failed"
    end

    local locked_mem = ffi.C.GlobalLock(global_mem)
    if locked_mem == nil or locked_mem == ffi_null then
        ffi.C.GlobalFree(global_mem)
        return false, "GlobalLock failed"
    end

    local header = ffi.new("BITMAPINFOHEADER[1]")
    header[0].biSize = header_size
    header[0].biWidth = width
    header[0].biHeight = height
    header[0].biPlanes = 1
    header[0].biBitCount = 32
    header[0].biCompression = BI_RGB
    header[0].biSizeImage = pixel_bytes
    header[0].biXPelsPerMeter = 0
    header[0].biYPelsPerMeter = 0
    header[0].biClrUsed = 0
    header[0].biClrImportant = 0
    ffi.copy(locked_mem, header, header_size)

    local src = ffi.cast("const uint8_t*", rgba_bytes)
    local dst = ffi.cast("uint8_t*", locked_mem) + header_size

    for y = 0, height - 1 do
        local src_row = (height - 1 - y) * row_stride
        local dst_row = y * row_stride
        for x = 0, row_stride - 1, 4 do
            local src_px = src_row + x
            local dst_px = dst_row + x
            dst[dst_px] = src[src_px + 2]
            dst[dst_px + 1] = src[src_px + 1]
            dst[dst_px + 2] = src[src_px]
            dst[dst_px + 3] = src[src_px + 3]
        end
    end

    ffi.C.GlobalUnlock(global_mem)

    if ffi.C.OpenClipboard(nil) == 0 then
        ffi.C.GlobalFree(global_mem)
        return false, "OpenClipboard failed"
    end

    if ffi.C.EmptyClipboard() == 0 then
        ffi.C.CloseClipboard()
        ffi.C.GlobalFree(global_mem)
        return false, "EmptyClipboard failed"
    end

    local clipboard_mem = ffi.C.SetClipboardData(CF_DIB, global_mem)
    ffi.C.CloseClipboard()

    if clipboard_mem == nil or clipboard_mem == ffi_null then
        ffi.C.GlobalFree(global_mem)
        return false, "SetClipboardData failed"
    end

    return true
end


--- Takes a screenshot and saves it to the clipboard or to a file.
--- @param file_name string|nil # name of the PNG file
function take_screenshot(file_name)
    local function imagedata_to_clipboard(image_data)
        local ok, err = set_clipboard_image(image_data)
        if ok then
            print_log("Screenshot copied to clipboard: " ..
                image_data:getWidth() .. "x" .. image_data:getHeight())
        else
            print_log("Screenshot captured, clipboard copy failed: " .. tostring(err))
        end
    end

    if file_name then
        love.graphics.captureScreenshot(file_name)
        print_log("Screenshot saved to file: " .. file_name)
    else
        love.graphics.captureScreenshot(imagedata_to_clipboard)
    end
end


-- clamps value v between min and max
--- @param v number # value to clamp
--- @param min number # minimum value
--- @param max number # maximum value
--- @return number # clamped value
function math.clamp(v, min, max)
    if v < min then return min end
    if v > max then return max end
    return v
end


-- rounds number to specified decimal places (default 0)
function math.round(number, decimal_places)
    local factor = 1
    if decimal_places ~= nil then
        factor = 10^decimal_places
    end
    return math.floor(number * factor + 0.5) / factor
end


-- checks if a number is an integer
function math.is_integer(number)
    return number % 1 == 0
end


--- Bitwise XOR
function math.bit_xor(a, b)
    local p, c = 1, 0

    while a > 0 and b > 0 do
        local ra, rb = a % 2, b % 2
        if ra ~= rb then c = c + p end
        a = (a - ra) / 2
        b = (b - rb) / 2
        p = p * 2
    end
    if a < b then a = b end
    while a > 0 do
        local ra = a % 2
        if ra > 0 then c = c + p end
        a = (a - ra) / 2
        p = p * 2
    end
    return c
end


-- Returns a random value from a table
---@param t table the table to get a random value from
---@return any element - random value from the table, or nil if the table is empty
function math.random_table(t)
    if #t > 0 then
        return t[math.random(#t)]
    else
        return nil
    end
end


-- Linear interpolation between two values
function math.lerp(from, to, smoothness)
    return from + (to - from) * smoothness
end


-- Exponential interpolation between two values
function math.elerp(from, to, smoothness)
    return from + (to - from) * (1 - math.exp(-smoothness))
end


-- checks if obj is an instance of a class (has a 'class' field)
function is_instance(obj)
    return type(obj) == "table" and obj.class ~= nil
end


--- Decreases a timer value without allowing it to become negative.
--- @param value number
--- @param dt number
--- @return number
function decrease_timer(value, dt)
    return math.max(0, value - dt)
end


-- loads image from 'assets/pics/''
--- @param path string relative path to the image file inside assets/pics/ (e.g. "characters/hero.png")
--- @return love.Image loaded image object
function pic(path)
    return love.graphics.newImage("assets/pics/" .. path)
end


-- loads webp images
--- @param path string path to the image file
--- @return love.Image loaded image object
function pic_webp(path)
    local file_data = love.filesystem.newFileData(path)
    if not file_data then
        error("Failed to load WebP image: " .. path)
    end
    local image_data = Webp.loadImage(file_data)
    if not image_data then
        error("Failed to decode WebP image: " .. path)
    end
    return love.graphics.newImage(image_data)
end


-- loads sound from 'assets/sounds/'
--- @param path string # relative path to the sound file inside assets/sounds/ (e.g. "effects/explosion.wav")
--- @param type string|nil # type of the sound source ("static" or "stream")
--- @param full_path boolean|nil # if true, 'path' is treated as a full path instead of relative to assets/sounds/
--- @return love.Source # loaded sound source
function snd(path, type, full_path)
    if full_path then
        return love.audio.newSource(path, type or "static")
    end
    return love.audio.newSource("assets/sounds/" .. path, type or "static")
end


--- Loads all sounds from a directory and returns them as a table
--- @param path string # relative path to the directory inside assets/sounds/ (e.g. "effects")
--- @param volume number|nil # volume to set for each sound source
--- @param type string|nil # type of the sound source ("static" or "stream")
--- @param full_path boolean|nil # if true, 'path' is treated as a full path instead of relative to assets/sounds/
--- @return table # table of loaded sound sources
function snd_dir(path, volume, type, full_path)
    local Sounds = {}
    local files
    if full_path then
        files = love.filesystem.getDirectoryItems(path)
    else
        files = love.filesystem.getDirectoryItems("assets/sounds/" .. path)
    end
    for _, file in ipairs(files) do
        if file:match("%.wav$") or file:match("%.ogg$") or file:match("%.mp3$") then
            Sounds[#Sounds + 1] = snd(path .. "/" .. file, type or "static", full_path)
            if volume then
                Sounds[#Sounds]:setVolume(volume)
            end
        end
    end
    assert(#Sounds > 0, "No sounds found in directory: " .. path)
    return Sounds
end


-- Play a sound with optional pitch shift
--- If pitch is a table, a random value from the table will be used for the pitch shift
--- clone parameter determines whether to clone the sound source before playing (useful for overlapping sounds)
function play_sound(sound, pitch, volume, clone)
    if pitch and type(pitch) == "table" then
        pitch = pitch[math.random(#pitch)]
    end

    if type(sound) == "table" then
        sound = sound[math.random(#sound)]
    end

    sound:setPitch(pitch or 1)

    if type(sound) == "userdata" then
        if clone then
            local sound_clone = sound:clone()
            if volume ~= nil then
                sound_clone:setVolume(volume)
            end
            sound_clone:play()
            return sound_clone
        else
            if volume ~= nil then
                sound:setVolume(volume)
            end
            sound:play()
            return sound
        end
    end
end


-- forced garbage collection
function collect_garbage()
    local mem_count = math.floor(collectgarbage("count"))
    collectgarbage("collect")
    love.timer.sleep(0.02) -- small delay to allow GC to complete
    love.event.pump() -- process events to prevent "not responding" state during reset
    collectgarbage("collect")
    if DEBUG then
        print_log("Memory used before garbage collection: " .. mem_count .. " KB. After: " ..
                math.floor(collectgarbage("count")) .. " KB")
    end
end


--- Returns the current process memory usage in megabytes.
--- @return number|nil working_set # the working set size in MB, or nil if failed
--- @return number|nil commit_size # the commit size in MB, or nil if failed
--- @return number|nil peak_working_set # the peak working set size in MB, or nil if failed
function get_memory_usage()
    local pmc = ffi.new("PROCESS_MEMORY_COUNTERS[1]")
    pmc[0].cb = ffi.sizeof("PROCESS_MEMORY_COUNTERS")

    local success = ffi.C.K32GetProcessMemoryInfo(ffi.C.GetCurrentProcess(), pmc,
            ffi.sizeof("PROCESS_MEMORY_COUNTERS"))
    if success ~= 0 then
        local working_set = tonumber(pmc[0].WorkingSetSize) / 1024 / 1024
        local commit_size = tonumber(pmc[0].PagefileUsage) / 1024 / 1024
        local peak_working_set = tonumber(pmc[0].PeakWorkingSetSize) / 1024 / 1024
        return working_set, commit_size, peak_working_set
    end

    return nil, nil, nil
end


--- Returns a table containing system information
function get_system_info()
    print_log("Gathering system information...")
    local info = {
        os = love.system.getOS(),
        cpu_count = love.system.getProcessorCount(),
        gpus = {}
    }

    local function run_command(command)
        local pipe = io.popen(command, "r")
        if not pipe then return "" end
        local output = pipe:read("*a")
        pipe:close()
        return output
    end

    if info.os == "Windows" then
        local cpu_output = run_command([[powershell.exe -NoProfile -NonInteractive -Command "(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1).Name"]])
        info.cpu_name = cpu_output:gsub("^[\r\n]+", "")
        if info.cpu_name then
            info.cpu_name = info.cpu_name:gsub("^%s+", "")
            info.cpu_name = info.cpu_name:gsub("%s+$", "")
        end

        local gpu_output = run_command([[powershell.exe -NoProfile -NonInteractive -Command "Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + '|' + [string][int64]$_.AdapterRAM }"]])
        for gpu_name, vram in gpu_output:gmatch("([^\r\n|]+)|([0-9]+)") do
            local gpu = {
                name = gpu_name:gsub("^%s+", ""):gsub("%s+$", ""),
                vram_bytes = tonumber(vram) or 0
            }
            gpu.vram_mb = math.floor(gpu.vram_bytes / 1048576)
            info.gpus[#info.gpus + 1] = gpu
            if #info.gpus > 0 then
                info.gpu_name = info.gpus[1].name
                info.gpu_vram_mb = info.gpus[1].vram_mb
            end
        end

        local ram_output = run_command([[powershell.exe -NoProfile -NonInteractive -Command "$r=Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue; $m=Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue; $a=Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction SilentlyContinue | Select-Object -First 1; $available=0; if($a){$available=[int64]$a.AvailableMBytes*1048576}; if($available-le-0){$available=[int64]$m.FreePhysicalMemory*1024}; $r.TotalPhysicalMemory.ToString()+'|'+$available.ToString()"]])
        local ram_total, ram_available = ram_output:match("([0-9]+)|([0-9]+)")
        if ram_total then
            info.ram_total_mb = math.floor(tonumber(ram_total) / 1048576)
            info.ram_available_mb = math.floor(tonumber(ram_available) / 1048576)
        end
    end
    return info
end


local print_table_was_run_times = 0
-- prints contents of a table (for debugging)
--- @param t table table to print
--- @param run_times integer|nil # limits number of times the function can be
-- run (to avoid very big output or infinite loops with recursive tables)
function print_table(t, run_times)
    if run_times ~= nil then
        if print_table_was_run_times >= run_times then
            return
        end
        print_table_was_run_times = print_table_was_run_times + 1
    end

    local print_r_cache = {}

    local function sub_print_r(txt, indent)
        if print_r_cache[tostring(txt)] then
            print_log(indent .. "*" .. tostring(txt))
        else
            print_r_cache[tostring(txt)]=true
            if type(txt) == "table" then
                for pos, val in pairs(txt) do
                    if type(val) == "table" then
                        print_log(indent .. "[" .. pos .. "] => " .. tostring(txt) .. " {")
                        sub_print_r(val, indent .. string.rep(" ", string.len(pos) + 8))
                        print_log(indent .. string.rep(" ", string.len(pos) + 6) .. "}")
                    elseif type(val) == "string" then
                        print_log(indent .. "[" .. pos .. '] => "' .. val .. '"')
                    else
                        print_log(indent .. "[" .. pos .. "] => " .. tostring(val))
                    end
                end
            else
                print_log(indent .. tostring(txt))
            end
        end
    end
    if type(t) == "table" then
        print_log(tostring(t) .. " {")
        sub_print_r(t, " ")
        print_log("}")
    else
        sub_print_r(t,"  ")
    end
    print_log("")
end


local print_to_screen_lines = {} -- table to store printed lines for scrolling

-- Print text to the screen in a console-like manner
--- @param text string text to print
--- @param not_print_to_console boolean|nil if true, the text will not be printed to the console
function print_to_screen(text, not_print_to_console)
    text = tostring(text) -- ensure text is a string
    if not_print_to_console ~= true then
        print(text)
    end

    print_to_screen_lines[#print_to_screen_lines + 1] = text
    lg.setFont(font_iosevkaCharon16)
    lg.setColor(0.75, 0.75, 0.75, 1)

    local w, h = lg.getDimensions()
    local line_height = font_iosevkaCharon16:getHeight()
    local max_lines = math.floor(h / line_height)
    if #print_to_screen_lines >= max_lines then
        table.remove(print_to_screen_lines, 1) -- remove oldest line if exceeding max_lines
    end

    local i = 1
    for _, line in ipairs(print_to_screen_lines) do
        lg.print(line, 10, i * line_height)
        i = i + 1
    end
    lg.present() -- update the screen immediately
end


local log_file_handle = nil
local log_file_mode = nil

--- Prints text to the console and, unless console_only is true, appends it to a timestamped log file.
--- The log file starts with its creation date and time, and each logged line is prefixed with time only.
--- @param text any # Text to log and print.
--- @param console_only boolean|nil # When true, skips writing to the log file.
--- @param debug boolean|nil # When true, writes to _output; when false, writes to the Love2D save-directory logs folder.
function print_log(text, console_only, debug)
    text = tostring(text)
    print(text)

    if text == "" or console_only then return end

    if debug == nil then
        debug = DEBUG
    end

    local log_mode = debug == true and "debug" or "release"

    if log_file_handle ~= nil and log_file_mode ~= log_mode then
        log_file_handle:close()
        log_file_handle = nil
        log_file_mode = nil
    end

    local system_time = ffi.new("SYSTEMTIME[1]")
    ffi.C.GetLocalTime(system_time)
    local timestamp_parts = system_time[0]
    if log_file_handle == nil then
        local separator = package.config:sub(1, 1)
        local log_dir
        local log_directory

        if log_mode == "debug" then
            log_dir = love.filesystem.getSource()
            local source_lower = log_dir:lower()
            if log_dir == "" or source_lower:match("%.love$") or source_lower:match("%.exe$") then
                log_dir = love.filesystem.getSourceBaseDirectory()
                if log_dir == "" then
                    log_dir = love.filesystem.getSaveDirectory()
                end
            end
            log_dir = log_dir:gsub("\\", "/"):gsub("/+$", "")
            log_dir = log_dir .. "/_output"
            log_directory = "_output"

            if love.system.getOS() == "Windows" then
                local output_dir_wide = utf8_to_wide(log_dir)
                ffi.C.CreateDirectoryW(output_dir_wide, nil)
            else
                love.filesystem.createDirectory(log_directory)
            end
        else
            log_dir = love.filesystem.getSaveDirectory() .. separator .. "logs"
            log_directory = "logs"
            love.filesystem.createDirectory("logs")
        end

        local filename_timestamp = string.format("%04d%02d%02d-%02d%02d%02d",
            timestamp_parts.wYear, timestamp_parts.wMonth, timestamp_parts.wDay, timestamp_parts.wHour,
            timestamp_parts.wMinute, timestamp_parts.wSecond)
        local log_path = log_dir .. separator .. filename_timestamp .. ".log"
        local handle, err = io.open(log_path, "a")
        if not handle then
            print("[LOG] Failed to create log file: " .. tostring(err))
            return
        end
        -- delete oldest log files if more than 10 exist
        local log_files = {}
        local directory_ok, directory_items = pcall(love.filesystem.getDirectoryItems, log_directory)
        if directory_ok then
            for _, name in ipairs(directory_items) do
                if name:match("%.log$") then log_files[#log_files + 1] = name end
            end
        end
        table.sort(log_files)
        while #log_files > 10 do
            os.remove(log_dir .. separator .. table.remove(log_files, 1))
        end

        log_file_handle = handle
        log_file_mode = log_mode
        local creation_timestamp = string.format("%04d.%02d.%02d at %02d:%02d:%02d.%03d",
            timestamp_parts.wYear, timestamp_parts.wMonth, timestamp_parts.wDay, timestamp_parts.wHour,
            timestamp_parts.wMinute, timestamp_parts.wSecond, timestamp_parts.wMilliseconds)
        log_file_handle:write("Log created on " .. creation_timestamp .. "\n")
    end

    local time_prefix = string.format("%02d:%02d:%02d.%03d ", timestamp_parts.wHour,
        timestamp_parts.wMinute, timestamp_parts.wSecond, timestamp_parts.wMilliseconds) .. " "
    local logged_text = time_prefix .. text .. "\n"

    log_file_handle:write(logged_text)
    log_file_handle:flush()
end


-- Format large numbers with "к" suffix (thousands)
---- Numbers >= 100000 are rounded to whole number with "k"
---- Numbers 1000-99999 are formatted with 1 decimal place with "k"
---- Numbers < 1000 are displayed as-is
function format_number_with_k(num)
    if num >= 100000 then
        return math.round(num / 1000, 0) .. "k"
    elseif num >= 1000 then
        return math.round(num / 1000, 1) .. "k"
    else
        return tostring(math.floor(num))
    end
end


--- Creates a deep copy of a table (recursive copy of all nested tables).
--- Primitive values are returned as-is.
--- @param original table|any table to copy or value to return
--- @return table|any deep_copy copy of the table or the original value
function deep_copy(original)
    if type(original) == 'table' then
        local copy = {}
        for key, value in pairs(original) do
            copy[deep_copy(key)] = deep_copy(value)
        end
        return copy
    else
        return original
    end
end


--- Cuts a part from a source image into a new Canvas object.
--- @param source love.Image # image to cut from
--- @param width number # width of the new ImageData
--- @param height number # height of the new ImageData
--- @return love.Image # new Image object containing the cut portion of the image
function cut_image(source, width, height)
    local drawable_width, drawable_height = source:getDimensions()
    if width > drawable_width or height > drawable_height then
        error("Width and height must be less then the drawable's dimensions")
    end
    local canvas = love.graphics.newCanvas(width, height)
    love.graphics.setCanvas(canvas)
        love.graphics.clear()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(source, 0, 0)
    love.graphics.setCanvas()
    return love.graphics.newImage(canvas:newImageData())
end


--- Scales a source image into a new Canvas object.
--- @param source love.Image # image to scale
--- @param width number # width of the new ImageData
--- @param height number # height of the new ImageData
--- @param filter string|nil # filter for scaling ("linear" for realistic, or "nearest" for pixelart)
--- @return love.Image # new Image object containing the scaled image
function scale_image(source, width, height, filter)
    local global_filter = love.graphics.getDefaultFilter()
    love.graphics.setDefaultFilter(filter or "linear", filter or "linear")

    local drawable_width, drawable_height = source:getDimensions()
    local canvas = love.graphics.newCanvas(width, height)
    love.graphics.setCanvas(canvas)
        love.graphics.clear()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(source, 0, 0, 0, width / drawable_width, height / drawable_height)
    love.graphics.setCanvas()

    love.graphics.setDefaultFilter(global_filter)
    return love.graphics.newImage(canvas:newImageData())
end


--- Embed an image into another image at a specified position.
--- @param target love.Image # image to embed into
--- @param source love.Image # image to embed into the target image
--- @param x number # x position to embed the image
--- @param y number # y position to embed the image
--- @return love.Image # new Image object containing the embedded image
function embed_image(target, source, x, y)
    local drawable_width, drawable_height = target:getDimensions()
    local canvas = love.graphics.newCanvas(drawable_width, drawable_height)
    love.graphics.setCanvas(canvas)
        love.graphics.clear()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(target, 0, 0)
        love.graphics.draw(source, x, y)
    love.graphics.setCanvas()
    return love.graphics.newImage(canvas:newImageData())
end

