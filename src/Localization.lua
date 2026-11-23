-- Localization module for Maga-Dur game

-- Translations table: [1] = English, [2] = Russian
t = {
    language = {
        [1] = "Language",
        [2] = "Язык",
    },
    language_name = {
        [1] = "English",
        [2] = "Русский",
    },
    master_volume = {
        [1] = "Master volume",
        [2] = "Общая громкость",
    },
    music_volume = {
        [1] = "Music volume",
        [2] = "Громкость музыки",
    },
    full_screen = {
        [1] = "Full screen",
        [2] = "Полный экран",
    },
    max_fps = {
        [1] = "Maximum FPS",
        [2] = "Максимум FPS",
    },
    anti_aliasing = {
        [1] = "Anti-aliasing (nearest)",
        [2] = "Сглаживание (nearest)",
    },
    back = {
        [1] = "Back",
        [2] = "Назад",
    },
    help = {
        [1] = "Help",
        [2] = "Помощь",
    },
    start_game = {
        [1] = "Start Game",
        [2] = "Начать игру",
    },
    settings = {
        [1] = "Settings",
        [2] = "Настройки",
    },
    about = {
        [1] = "About",
        [2] = "Об игре",
    },
    how_to_play = {
        [1] = "How to play",
        [2] = "Как здесь играть",
    },
    exit = {
        [1] = "Exit",
        [2] = "Выход",
    },
    continue = {
        [1] = "Continue",
        [2] = "Продолжить",
    },
    game_over = {
        [1] = "Game Over",
        [2] = "Конец игры",
    },
    loading = {
        [1] = "Loading...",
        [2] = "Загрузка...",
    },
}


-- Get localized text by key from table 't' with language keys
-- accepts optional arguments for string formatting with % placeholders
--- @param key table # key table from 't' containing translations
--- @param ... any # optional arguments for string formatting
--- @return string # localized text
function get_localized(key, ...)
    local text = key[language]
    assert(text, "Missing translation for key: " .. tostring(key) .. " in language: " .. language)

    if select("#", ...) == 0 then
        return text
    end

    local ok, formatted_text = pcall(string.format, text, ...)
    assert(ok, "Failed to format localized text: " .. tostring(formatted_text))
    return formatted_text
end
