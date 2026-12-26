-- Reads the phrases used by the addon and the translations in locales.lua. Used by run.lua and export_locale.lua.

local HERE = arg[0]:match("(.-)[/\\][^/\\]+$") or "."
local ROOT = HERE .. "/.."

local M = {}

M.LANGUAGES = {"deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW"}

-- phrases that only the TOC uses
M.TOC_PHRASES = {
    TITLE = "BattleInfo",
    TOC_NOTES = "Shows team sizes, a resurrection countdown, win rates and more in battlegrounds. Feedback: farmer1992@gmail.com",
}

function M.TocFiles()
    local files = {}
    for line in io.lines(ROOT .. "/BattleInfo.toc") do
        line = line:gsub("%s+$", "")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            table.insert(files, (line:gsub("\\", "/")))
        end
    end
    return files
end

-- all phrases with their English text
function M.English()
    local phrases = {}
    for phrase, text in pairs(M.TOC_PHRASES) do
        phrases[phrase] = text
    end
    for _, file in ipairs(M.TocFiles()) do
        if file ~= "locales.lua" and not file:match("^tests/") then
            for line in io.lines(ROOT .. "/" .. file) do
                if not line:match("^%s*%-%-") then
                    for phrase in line:gmatch('L%["(.-)"%]') do
                        phrases[phrase] = phrase
                    end
                end
            end
        end
    end
    return phrases
end

-- the translations in locales.lua, without the English fallback
function M.Load(language)
    local addon = {}
    local chunk = assert(loadfile(ROOT .. "/locales.lua"))
    setfenv(chunk, setmetatable({GetLocale = function() return language end}, {__index = _G}))
    chunk("BattleInfo", addon)

    local phrases = {}
    for phrase, text in next, addon.L do
        phrases[phrase] = text
    end
    return phrases
end

return M
