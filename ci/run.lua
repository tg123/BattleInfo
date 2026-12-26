-- Loads the addon into fake clients, runs the tests and plays a whole battleground.
-- Exits with an error when anything fails.
--
-- Run from anywhere: lua5.1 ci/run.lua, or luajit ci/run.lua

local HERE = arg[0]:match("(.-)[/\\][^/\\]+$") or "."
local ROOT = HERE .. "/.."
local NewClient = dofile(HERE .. "/wow_stubs.lua")
local locales = dofile(HERE .. "/locales.lua")

local failures = 0

local function Expect(cond, what)
    if not cond then
        failures = failures + 1
        print("    FAIL " .. what)
    end
end

-- every language needs every phrase, with the same placeholders
local function CheckLocales()
    print("translations")
    local english = locales.English()
    local toc = locales.TocFields()
    for _, name in ipairs({"Title", "Notes"}) do
        Expect((toc[name] or "") ~= "", "the TOC misses: " .. name)
    end
    for _, language in ipairs(locales.LANGUAGES) do
        local translated = locales.Load(language)
        for phrase, text in pairs(english) do
            local other = translated[phrase]
            Expect(other, language .. " misses: " .. phrase)
            Expect(not other or select(2, other:gsub("%%s", "")) == select(2, text:gsub("%%s", "")), language .. " has other placeholders: " .. phrase)
        end
        for phrase in pairs(translated) do
            Expect(english[phrase], language .. " translates an unused phrase: " .. phrase)
        end
        for _, name in ipairs({"Title-", "Notes-"}) do
            Expect((toc[name .. language] or "") ~= "", "the TOC misses: " .. name .. language)
        end
    end
end

local function Start(client, zone, debugolem)
    local G, state = NewClient(client)
    G.Debugolem = debugolem
    state.zone = zone == "battleground" and state.BATTLEGROUND or state.zone

    local addon = {}
    for _, file in ipairs(locales.TocFiles()) do
        local chunk = assert(loadfile(ROOT .. "/" .. file))
        setfenv(chunk, G)
        local ok, err = pcall(chunk, "BattleInfo", addon)
        Expect(ok, "loading " .. file .. ": " .. tostring(err))
    end

    state.Fire = function(event, ...)
        for i = 1, #state.frames do
            local frame = state.frames[i]
            if frame.events[event] then
                local ok, err = pcall(frame.Run, frame, "OnEvent", event, ...)
                Expect(ok, event .. ": " .. tostring(err))
            end
        end
    end
    state.Update = function(frame)
        local ok, err = pcall(frame.Run, frame, "OnUpdate", 0.1)
        Expect(ok, "OnUpdate: " .. tostring(err))
    end
    state.Tick = function()
        for _, fn in ipairs(state.tickers) do
            local ok, err = pcall(fn)
            Expect(ok, "ticker: " .. tostring(err))
        end
    end

    state.Fire("ADDON_LOADED", "BattleInfo")
    state.Fire("PLAYER_LOGIN")
    state.Fire("PLAYER_ENTERING_WORLD")
    if zone == "battleground" then
        state.Fire("UPDATE_BATTLEFIELD_SCORE")
    end
    state.Update(G.UIWidgetTopCenterContainerFrame)

    return G, state, addon
end

local function RunTests(client, zone)
    print(client .. ", tests in " .. zone)
    local _, state, addon = Start(client, zone)
    if not addon.RunTests then
        Expect(false, "the tests are not loaded")
        return
    end

    local result = addon.RunTests()
    failures = failures + #result.failed
    Expect(#result.passed > 0, "no test ran")
    Expect(state.left == 0, "the tests left the battleground")
end

local function ReloadInBattle(client)
    print(client .. ", reload in a battleground")
    local _, state, addon = Start(client, "battleground")
    state.Fire("PLAYER_ENTERING_WORLD")
    Expect(#addon.RunTests().failed == 0, "tests failed right after the reload")
    print("    the next two failures are expected")
    state.now = state.now + 10
    Expect(#addon.RunTests().failed == 2, "missing scores were not noticed")
end

local function ClosePanel(client)
    print(client .. ", close the win rate panel")
    local G, _, addon = Start(client, "world")
    local panel, window = addon.statpanel, G.PVPFrame or G.HonorFrame or G.PVPRankFrame
    Expect(panel:IsShown(), "the panel is hidden at first")

    if client ~= "forever" then
        panel.close:Run("OnClick")
        Expect(not panel:IsShown(), "the close button does nothing")
    end

    window:Run("OnShow")
    Expect(panel:IsShown(), "the panel does not come back")

    addon.SetConfig("stat_window", false)
    window:Run("OnShow")
    Expect(not panel:IsShown(), "the panel comes back although the option is off")
end

-- from entering to leaving, with the optional Debugolem recorder
local function PlayBattle(client)
    print(client .. ", whole battleground")
    local logs = {}
    local debugolem = {
        New = function()
            return {
                Command = function() end,
                Watch = function() end,
                Log = function(_, event) logs[event] = (logs[event] or 0) + 1 end,
            }
        end,
    }
    local G, state = Start(client, "battleground", debugolem)

    for _ = 1, 16 do
        state.Tick()
    end

    local stat = G.BatteInfoStat[2]
    Expect(not stat.total, "result recorded before the end")
    state.Update(state.resultFrame)
    Expect(not state.leaveButton:GetText(), "count down before the end")

    state.winner = 1
    state.Fire(state.endEvent)
    Expect(stat.total == 1 and stat.win == 1, "win is not recorded")

    for i = 1, 5 do
        state.Update(state.resultFrame)
        Expect(state.left == (i > 3 and 1 or 0), "times left after " .. (i - 1) .. " seconds: " .. state.left)
        state.now = state.now + 1
    end
    Expect((state.leaveButton:GetText() or ""):find("(0)", 1, true), "no count down on the button")

    state.zone = "Darkshore"
    state.Tick()
    for _, event in ipairs({"battle entered", "live tests", "snapshot", "battle ended", "LeaveBattlefield called", "battle left"}) do
        Expect(logs[event] == 1, "recorder: " .. event .. " was logged " .. (logs[event] or 0) .. " times")
    end
end

-- Forever colors and marks the group on the map itself, the addon must not touch it there
local function OpenMap(client)
    print(client .. ", battlefield map")
    local G, state = Start(client, "world")
    local fields = {}
    local pin = {
        UpdateAppearanceData = function() end,
        SetPinTexture = function(_, unit, texture) fields[unit .. " texture"] = texture end,
        SetAppearanceField = function(_, unit, name, value) fields[unit .. " " .. name] = value end,
    }
    G.BattlefieldMapFrame = {EnumerateAllPins = function() return pairs({[pin] = true}) end}
    state.Fire("ADDON_LOADED", "Blizzard_BattlefieldMap")

    if client == "forever" then
        Expect(next(fields) == nil, "the map was changed")
    else
        Expect(fields["raid useClassColor"] == true and fields["raid texture"], "no class colors on the map")
    end
end

CheckLocales()

for _, client in ipairs({"forever", "classic", "tbc"}) do
    OpenMap(client)
    ClosePanel(client)
    ReloadInBattle(client)
    RunTests(client, "world")
    RunTests(client, "battleground")
    PlayBattle(client)
end

print(failures == 0 and "OK" or failures .. " failure(s)")
os.exit(failures == 0 and 0 or 1)
