-- Prints one language in the format of the WowAce localization import.
--
-- lua5.1 ci/export_locale.lua zhCN

local HERE = arg[0]:match("(.-)[/\\][^/\\]+$") or "."
local locales = dofile(HERE .. "/locales.lua")

local language = assert(arg[1], "usage: export_locale.lua <language>")
local phrases = language == "enUS" and locales.English() or locales.Load(language)

local lines = {}
for phrase, text in pairs(phrases) do
    table.insert(lines, ("L[%q] = %q"):format(phrase, text))
end
assert(#lines > 0, "no phrases for " .. language)
table.sort(lines)
print(table.concat(lines, "\n"))
