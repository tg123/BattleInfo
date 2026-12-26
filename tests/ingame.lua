-- Tests of the addon, run with /battleinfotest in game and by ci/run.lua offline.
-- Loaded only through the packager debug block in BattleInfo.toc, so the released package never has them.
local _, ADDONSELF = ...
local BattleZoneHelper = ADDONSELF.BattleZoneHelper

local HORDE = 0
local ALLIANCE = 1

local tests = {}

-- where: "any", "world" (simulations, never inside a battleground) or "battleground" (live data)
local function Test(where, name, fn)
    table.insert(tests, {where = where, name = name, fn = fn})
end

local function Check(cond, msg)
    if not cond then
        error(msg, 2)
    end
end

local SKIP = {}
local function Skip(reason)
    error({skip = SKIP, reason = reason}, 0)
end

-- time and score widgets are missing while the players wait for the gates to open
local function SkipBeforeStart()
    if C_PvP and C_PvP.GetActiveMatchState and C_PvP.GetActiveMatchState() < Enum.PvPMatchState.Engaged then
        Skip("the battle has not started")
    end
end

local enteredAt = 0
ADDONSELF.regevent("PLAYER_ENTERING_WORLD", function()
    enteredAt = GetTime()
end)

-- the labels get their position with the first scores, which take a moment to arrive after a reload
local function NeedScores()
    if ADDONSELF.widgetbar.num.stat then
        return
    end
    if GetTime() - enteredAt < 5 then
        Skip("no scores received yet")
    end
    error("no scores received", 0)
end

local function Equal(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Runs body while fns see stubs instead of the real globals. Globals of the game are never modified.
local function WithGlobals(stubs, fns, body)
    local env = setmetatable(stubs, {__index = _G})
    local saved = {}
    for i, fn in ipairs(fns) do
        saved[i] = getfenv(fn)
        setfenv(fn, env)
    end

    local ok, err = pcall(body)

    for i, fn in ipairs(fns) do
        setfenv(fn, saved[i])
    end

    if not ok then
        error(err, 0)
    end
end

local function WithFields(fields, body)
    local saved = {}
    for k, v in pairs(fields) do
        saved[k] = ADDONSELF[k]
        ADDONSELF[k] = v
    end

    local ok, err = pcall(body)

    for k in pairs(fields) do
        ADDONSELF[k] = saved[k]
    end

    if not ok then
        error(err, 0)
    end
end

local function Fire(event)
    for _, cb in ipairs(ADDONSELF.events[event]) do
        cb()
    end
end

-- text as a label shows it, the client expands sequences such as |4Sec:Secs;
local scratch
local function Shown(text)
    scratch = scratch or UIParent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    scratch:SetText(text)
    local shown = scratch:GetText()
    scratch:SetText("")
    return shown
end

local function FakeButton()
    return {
        SetText = function(self, text)
            self.text = text
        end,
    }
end

----------------------------------------------------------------- real client

Test("any", "localized class names", function()
    for _, class in ipairs({"WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID"}) do
        local name = ADDONSELF.CLASS_LOC[class]
        Check(type(name) == "string" and name ~= "", "no name for " .. class)
        Check(GetClassColorObj(class), "no color for " .. class)
    end
end)

Test("any", "battleground names", function()
    for _, key in ipairs({"ALTERAC", "WARSONG", "ARATHI"}) do
        local name = BattleZoneHelper["MAPNAME_" .. key]
        Check(name and name ~= "", "no map name for " .. key)
        Equal(BattleZoneHelper.MAPNAME_BGID_MAP[name], BattleZoneHelper["BGID_" .. key], name)
    end

    if ADDONSELF.IsMainlineUI then
        Equal(BattleZoneHelper.MAPNAME_BGID_MAP[C_Map.GetMapInfo(2524).name], 7, "Darkspear Islands")
    end
    Equal(BattleZoneHelper.MAPNAME_BGID_MAP[""], nil, "a map that the client does not have")
end)

Test("any", "battlefield functions exist", function()
    for _, name in ipairs({"GetBattlefieldWinner", "GetAreaSpiritHealerTime", "GetBattlefieldPortExpiration", "LeaveBattlefield", "RequestBattlefieldScoreData"}) do
        Equal(type(_G[name]), "function", name)
    end

    -- must not raise, whatever the state is
    ADDONSELF.GetPlayerScore(1)
    local horde = ADDONSELF.GetTeamSize(HORDE)
    local alliance = ADDONSELF.GetTeamSize(ALLIANCE)
    local seconds = ADDONSELF.GetBattleSeconds()

    if ADDONSELF.IsMainlineUI then
        Equal(type(horde), "number", "horde size")
        Equal(type(alliance), "number", "alliance size")
        Equal(type(seconds), "number", "battle seconds")
    end
end)

Test("any", "rank names", function()
    if not ADDONSELF.IsMainlineUI then
        -- ranks ended with Classic Era, later clients may not have them
        if select(4, GetBuildInfo()) < 20000 then
            Equal(select(2, ADDONSELF.GetRankInfo(5, ALLIANCE)), 1, "rank number")
        else
            ADDONSELF.GetRankInfo(5, ALLIANCE)
        end
        return
    end

    Equal(ADDONSELF.GetRankInfo(0, ALLIANCE), nil, "unranked")
    for _, faction in ipairs({HORDE, ALLIANCE}) do
        for rank = 1, 14 do
            local name, number = ADDONSELF.GetRankInfo(rank, faction)
            Check(type(name) == "string" and name ~= "", ("no name for rank %d of faction %d"):format(rank, faction))
            Equal(number, rank, "rank number")
        end
    end
end)

Test("any", "blizzard frames to hook exist", function()
    if ADDONSELF.IsMainlineUI then
        Check(PVPMatchResults.buttonContainer.leaveButton, "no leave button")
        Check(PVPCellNameMixin.Populate, "no name cell")
        Check(ADDONSELF.events.PVP_MATCH_COMPLETE, "PVP_MATCH_COMPLETE is not registered")
        for _, name in ipairs({"PVPScoreboardTab2", "PVPScoreboardTab3", "PVPScoreFrameTab2", "PVPScoreFrameTab3"}) do
            Check(_G[name], "no " .. name)
        end
    else
        for _, name in ipairs({"WorldStateScoreFrameLeaveButton", "WorldStateScoreFrame_Update", "WorldStateScoreFrameTab2", "WorldStateScoreFrameTab3"}) do
            Check(_G[name], "no " .. name)
        end
    end
end)

Test("any", "win rate panel is attached", function()
    local parent = ADDONSELF.statpanel:GetParent()
    Check(parent, "no parent")
    -- TBC and Wrath have both of the first two, but only open PVPFrame
    Equal(parent, PVPFrame or HonorFrame or PVPRankFrame, "parent")

    Check(ADDONSELF.statpanel.NineSlice, "no border of the client")
    Check((ADDONSELF.statpanel.TitleContainer.TitleText:GetText() or "") ~= "", "no title")
end)

Test("any", "win rate panel has no large hole", function()
    -- battlegrounds, most rows, expected rows, expected columns
    for _, case in ipairs({{3, 4, 3, 1}, {4, 4, 4, 1}, {6, 4, 3, 2}}) do
        local rows, columns = ADDONSELF.GetStatGrid(case[1], case[2])
        Equal(rows, case[3], case[1] .. " battlegrounds, rows")
        Equal(columns, case[4], case[1] .. " battlegrounds, columns")
    end

    if ADDONSELF.statpanel:GetParent() == PVPRankFrame then
        Equal(math.floor(ADDONSELF.statpanel:GetHeight() + 0.5), CHARACTER_FRAME_HEIGHT, "height")
    end
end)

Test("any", "enter countdown is attached", function()
    local countdown = ADDONSELF.readycountdown
    Check(countdown, "no countdown")
    Equal(countdown:GetParent(), PVPReadyDialog, "parent")
    Equal(countdown:IsShown(), BatteInfoSettings.show_enter_countdown, "shown")
    -- must not raise while nothing is queued
    countdown.Update()
end)

Test("any", "bar follows the UI scale", function()
    local actual = ADDONSELF.widgetbar:GetEffectiveScale()
    local expected = UIWidgetTopCenterContainerFrame:GetEffectiveScale()
    Check(math.abs(actual - expected) < 0.001, ("scale %.3f, score widgets have %.3f"):format(actual, expected))
end)

------------------------------------------------------------------ simulation

Test("world", "player score, mainline API", function()
    local stubs = {
        C_PvP = {
            GetScoreInfo = function(index)
                if index == 1 then
                    return {name = "Al-Smith", faction = ALLIANCE, honorLevel = 3, classToken = "MAGE"}
                end
            end,
            GetTeamInfo = function(faction)
                if faction == ALLIANCE then
                    return {size = 7}
                end
            end,
            GetActiveMatchDuration = function()
                return 125
            end,
        },
    }

    WithFields({IsMainlineUI = true}, function()
        WithGlobals(stubs, {ADDONSELF.GetPlayerScore, ADDONSELF.GetTeamSize, ADDONSELF.GetBattleSeconds}, function()
            local name, faction, rank, class = ADDONSELF.GetPlayerScore(1)
            Equal(name, "Al-Smith", "name")
            Equal(faction, ALLIANCE, "faction")
            Equal(rank, 3, "rank")
            Equal(class, "MAGE", "class")
            Equal(ADDONSELF.GetPlayerScore(2), nil, "missing player")
            Equal(ADDONSELF.GetTeamSize(ALLIANCE), 7, "team size")
            Equal(ADDONSELF.GetTeamSize(HORDE), 0, "missing team")
            Equal(ADDONSELF.GetBattleSeconds(), 125, "seconds")
        end)
    end)
end)

Test("world", "player score, classic API", function()
    local stubs = {
        GetBattlefieldScore = function()
            return "Al-Realm", 1, 2, 3, 4, ALLIANCE, 7, "Human", "Mage", "MAGE"
        end,
        GetBattlefieldTeamInfo = function()
            return "", 0, 0, 0, 9
        end,
        GetBattlefieldInstanceRunTime = function()
            return 125000
        end,
    }

    WithFields({IsMainlineUI = false}, function()
        WithGlobals(stubs, {ADDONSELF.GetPlayerScore, ADDONSELF.GetTeamSize, ADDONSELF.GetBattleSeconds}, function()
            local name, faction, rank, class = ADDONSELF.GetPlayerScore(1)
            Equal(name, "Al-Realm", "name")
            Equal(faction, ALLIANCE, "faction")
            Equal(rank, 7, "rank")
            Equal(class, "MAGE", "class")
            Equal(ADDONSELF.GetTeamSize(ALLIANCE), 9, "team size")
            Equal(ADDONSELF.GetBattleSeconds(), 125, "seconds")
        end)
    end)
end)

Test("world", "realm of a player", function()
    local unique = false
    local stubs = {
        RegionalUniqueNamesEnabled = function()
            return unique
        end,
        GetRealmName = function()
            return "Home"
        end,
    }

    WithGlobals(stubs, {ADDONSELF.GetPlayerRealm}, function()
        Equal(ADDONSELF.GetPlayerRealm("Al-Other"), "Other", "other realm")
        Equal(ADDONSELF.GetPlayerRealm("Al"), "Home", "own realm")
        unique = true
        Equal(ADDONSELF.GetPlayerRealm("Al-Smith"), nil, "surname")
    end)
end)

Test("world", "enter countdown", function()
    local countdown = ADDONSELF.readycountdown
    local left = {[2] = 75}
    local stubs = {
        GetBattlefieldPortExpiration = function(index)
            return left[index] or 0
        end,
    }

    WithGlobals(stubs, {ADDONSELF.GetEnterCountdown}, function()
        Equal(ADDONSELF.GetEnterCountdown(2), 75, "seconds")
        Equal(ADDONSELF.GetEnterCountdown(1), nil, "another queue")
        Equal(ADDONSELF.GetEnterCountdown(nil), nil, "no queue")

        WithGlobals({PVPReadyDialog = {activeIndex = 2}}, {countdown.Update}, function()
            countdown.Update()
            Equal(countdown.label:GetText(), Shown(SecondsToTime(75)), "label")
            left[2] = 0
            countdown.Update()
            Equal(countdown.label:GetText() or "", "", "label after the time is up")
        end)
    end)
end)

Test("world", "send to team", function()
    local locked, box = false, nil
    local sent, inserted, printed = {}, {}, 0
    local stubs = {
        C_ChatInfo = {
            InChatMessagingLockdown = function()
                return locked
            end,
            SendChatMessage = function(text, chatType)
                table.insert(sent, chatType .. " " .. text)
            end,
        },
        ChatFrameUtil = {
            GetActiveWindow = function()
                return box
            end,
        },
    }
    local fields = {
        Print = function()
            printed = printed + 1
        end,
    }

    WithFields(fields, function()
        WithGlobals(stubs, {ADDONSELF.SendToTeam}, function()
            ADDONSELF.SendToTeam("hi")
            Equal(sent[1], "INSTANCE_CHAT hi", "message")

            locked = true
            ADDONSELF.SendToTeam("hi")
            Check(printed > 0, "nothing is shown to the player")

            box = {
                Insert = function(_, text)
                    table.insert(inserted, text)
                end,
            }
            ADDONSELF.SendToTeam("hi")
            Equal(inserted[1], "hi", "text in the open chat box")
            Equal(#sent, 1, "messages sent, the last two are not allowed")
        end)
    end)
end)

Test("world", "team numbers and composition", function()
    local players = {
        {"Al-One", ALLIANCE, 2, "MAGE"},
        {"Bo-One", ALLIANCE, 4, "MAGE"},
        {"Cy-Two", ALLIANCE, 3, "ROGUE"},
        {"Di-Two", HORDE, 1, "SHAMAN"},
    }
    local fields = {
        GetPlayerScore = function(index)
            return unpack(players[index] or {})
        end,
        GetTeamSize = function(faction)
            return faction == ALLIANCE and 3 or 1
        end,
        GetPlayerRealm = function(name)
            return (select(2, strsplit("-", name)))
        end,
    }

    WithFields(fields, function()
        Fire("UPDATE_BATTLEFIELD_SCORE")

        local num = ADDONSELF.widgetbar.num
        Equal(tonumber(num.alliance:GetText()), 3, "alliance label")
        Equal(tonumber(num.horde:GetText()), 1, "horde label")

        local stat = num.stat[ALLIANCE]
        Equal(stat.class.MAGE, 2, "mages")
        Equal(stat.class.ROGUE, 1, "rogues")
        Equal(stat.rank, 9, "rank sum")
        Equal(stat.maxrealm, "One", "largest realm")
        Equal(stat.maxrealmc, 2, "largest realm size")
        Equal(num.stat[HORDE].class.SHAMAN, 1, "shamans")

        -- the tooltip has to build from real class names, colors and ranks
        for _, area in ipairs({num:GetChildren()}) do
            area:GetScript("OnEnter")(area)
            area:GetScript("OnLeave")(area)
        end
    end)
end)

Test("world", "elapsed time label", function()
    local bar = ADDONSELF.widgetbar
    local widgetShown = true
    local widget = {
        IsShown = function()
            return widgetShown
        end,
    }
    local stubs = {
        UIWidgetTopCenterContainerFrame = {
            GetChildren = function()
                return widget
            end,
        },
        RequestBattlefieldScoreData = function() end,
    }
    local inBattle = true
    local fields = {
        InBattleground = function()
            return inBattle
        end,
        GetBattleSeconds = function()
            return 125
        end,
    }

    WithFields(fields, function()
        WithGlobals(stubs, {bar.Update}, function()
            bar.Update()
            Check(bar:IsShown(), "hidden in a battleground")
            Equal(bar.elapselabel:GetText(), Shown(SecondsToTime(125)), "elapsed label")
            Check((bar.spiritlabel:GetText() or "") ~= "", "no spirit healer text")

            widgetShown = false
            bar.Update()
            Check(not bar:IsShown(), "shown while the score widgets are hidden")

            widgetShown = true
            inBattle = false
            bar.Update()
            Check(not bar:IsShown(), "shown outside of a battleground")
        end)
    end)
end)

Test("world", "spirit timer starts with the battleground", function()
    local bar = ADDONSELF.widgetbar
    local elapsed = 0
    local bgid = BattleZoneHelper.BGID_ALTERAC
    local fields = {
        InBattleground = function()
            return bgid
        end,
        GetBattleSeconds = function()
            return elapsed
        end,
    }
    local stubs = {
        GetAreaSpiritHealerTime = function()
            return 0
        end,
        UIWidgetTopCenterContainerFrame = {
            GetChildren = function()
                return {IsShown = function() return true end}
            end,
        },
        RequestBattlefieldScoreData = function() end,
    }

    WithFields(fields, function()
        WithGlobals(stubs, {bar.Update}, function()
            Fire("PLAYER_ENTERING_WORLD")
            bar.Update()
            Equal(bar.spiritlabel:GetText(), ADDONSELF.L["Next resurrection: unknown"], "timer before start")

            elapsed = 3
            bar.Update()
            local alterac = ADDONSELF.L["Next resurrection in %s sec"]:format(GREEN_FONT_COLOR:WrapTextInColorCode("29"))
            Equal(bar.spiritlabel:GetText(), Shown(alterac), "Alterac Valley countdown")

            Fire("PLAYER_ENTERING_WORLD")
            bgid = BattleZoneHelper.BGID_WARSONG
            bar.Update()
            local warsong = ADDONSELF.L["Next resurrection in %s sec"]:format(GREEN_FONT_COLOR:WrapTextInColorCode("24"))
            Equal(bar.spiritlabel:GetText(), Shown(warsong), "Warsong Gulch countdown")
        end)
    end)
end)

Test("world", "auto leave", function()
    local now, winner, left = 1000, nil, 0
    local stubs = {
        time = function()
            return now
        end,
        GetBattlefieldWinner = function()
            return winner
        end,
        LeaveBattlefield = function()
            left = left + 1
        end,
        -- keep the win rate callbacks away from the saved data
        BatteInfoStat = {},
        GetRealZoneText = function()
            return "not a battleground"
        end,
    }
    local fns = {ADDONSELF.UpdateAutoLeave}
    for _, cb in ipairs(ADDONSELF.events.UPDATE_BATTLEFIELD_STATUS) do
        table.insert(fns, cb)
    end

    local delay = math.ceil(BatteInfoSettings.auto_leave_bg_time)
    local button = FakeButton()

    WithGlobals(stubs, fns, function()
        Fire("UPDATE_BATTLEFIELD_STATUS")
        ADDONSELF.UpdateAutoLeave(button)
        Equal(button.text, nil, "button text before the end")

        winner = ALLIANCE
        Fire("UPDATE_BATTLEFIELD_STATUS")
        ADDONSELF.UpdateAutoLeave(button)
        Check(button.text and button.text:find("(", 1, true), "no count down on the button")
        Equal(left, 0, "left too early")

        now = now + delay
        ADDONSELF.UpdateAutoLeave(button)
        Equal(left, 1, "times left")

        now = now + 10
        ADDONSELF.UpdateAutoLeave(button)
        Equal(left, 1, "times left after leaving")
    end)
end)

Test("world", "win rate record", function()
    local mine = UnitFactionGroup("player") == "Alliance" and ALLIANCE or HORDE
    local bgid = BattleZoneHelper.BGID_WARSONG
    local winner
    local stubs = {
        BatteInfoStat = {},
        GetBattlefieldWinner = function()
            return winner
        end,
        GetRealZoneText = function()
            return BattleZoneHelper.MAPNAME_WARSONG
        end,
    }
    local saved = BatteInfoStat[bgid].total

    WithGlobals(stubs, ADDONSELF.events.UPDATE_BATTLEFIELD_STATUS, function()
        Fire("UPDATE_BATTLEFIELD_STATUS")
        Equal(stubs.BatteInfoStat[bgid], nil, "record before the end")

        winner = mine
        Fire("UPDATE_BATTLEFIELD_STATUS")
        Fire("UPDATE_BATTLEFIELD_STATUS")
        Equal(stubs.BatteInfoStat[bgid].total, 1, "total after a win")
        Equal(stubs.BatteInfoStat[bgid].win, 1, "wins after a win")

        Fire("PLAYER_ENTERING_WORLD")
        winner = 1 - mine
        Fire("UPDATE_BATTLEFIELD_STATUS")
        Equal(stubs.BatteInfoStat[bgid].total, 2, "total after a loss")
        Equal(stubs.BatteInfoStat[bgid].win, 1, "wins after a loss")
    end)

    Equal(BatteInfoStat[bgid].total, saved, "saved data")
end)

local nameText
Test("world", "class color on the score board", function()
    if not PVPCellNameMixin then
        return
    end

    nameText = nameText or UIParent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    local row = {name = "Al", guid = UnitGUID("player"), faction = ALLIANCE, classToken = "MAGE"}
    PVPCellNameMixin.Populate({text = nameText}, row)

    local r, g, b = nameText:GetVertexColor()
    local er, eg, eb = GetClassColorObj("MAGE"):GetRGB()
    local colored = math.abs(r - er) + math.abs(g - eg) + math.abs(b - eb) < 0.02
    nameText:SetText("")
    Equal(colored, BatteInfoSettings.wsp_unit_color and true or false, "class color")
end)

----------------------------------------------------------- live battleground

Test("battleground", "live team sizes and time", function()
    Check(ADDONSELF.GetTeamSize(HORDE) + ADDONSELF.GetTeamSize(ALLIANCE) > 0, "both teams are empty")
    SkipBeforeStart()
    Check(ADDONSELF.GetBattleSeconds() > 0, "no elapsed time")
end)

Test("battleground", "live player scores", function()
    local count = 0
    for i = 1, 80 do
        local name, faction, rank, class = ADDONSELF.GetPlayerScore(i)
        if class then
            count = count + 1
            Equal(type(name), "string", "name")
            Equal(type(rank), "number", "rank")
            Check(faction == HORDE or faction == ALLIANCE, "faction " .. tostring(faction))
            Check(ADDONSELF.CLASS_LOC[class], "unknown class " .. class)
        end
    end
    Check(count > 0, "no players")
end)

Test("battleground", "live labels", function()
    SkipBeforeStart()
    NeedScores()
    local bar = ADDONSELF.widgetbar
    Check(bar:IsShown(), "bar is hidden")
    Check((bar.elapselabel:GetText() or "") ~= "", "no elapsed time")
    Equal(tonumber(bar.num.alliance:GetText()), bar.num.stat[ALLIANCE].count, "alliance label")
    Equal(tonumber(bar.num.horde:GetText()), bar.num.stat[HORDE].count, "horde label")
end)

Test("battleground", "live layout", function()
    SkipBeforeStart()
    NeedScores()
    local bar = ADDONSELF.widgetbar
    Check(bar:IsShown(), "bar is hidden")

    if bar.spiritlabel:IsShown() then
        Check(bar.spiritlabel:GetTop() <= UIParent:GetTop() + 1, "spirit healer text is above the screen")
    end

    local rows = {}
    for _, widget in ipairs({UIWidgetTopCenterContainerFrame:GetChildren()}) do
        if widget.Icon and widget:IsShown() then
            table.insert(rows, widget)
        end
    end
    if #rows ~= 2 then
        Skip("needs exactly one score widget per team")
    end

    table.sort(rows, function(a, b)
        return a:GetTop() > b:GetTop()
    end)
    for i, label in ipairs({bar.num.alliance, bar.num.horde}) do
        local _, labelY = label:GetCenter()
        local _, rowY = rows[i]:GetCenter()
        Check(math.abs(labelY - rowY) < 10, ("number %d is %.1f away from its score"):format(i, labelY - rowY))
    end
end)

--------------------------------------------------------------------- runner

ADDONSELF.RunTests = function()
    local here = ADDONSELF.InBattleground() and "battleground" or "world"
    local wasShown = ADDONSELF.widgetbar:IsShown()
    local result = {where = here, passed = {}, failed = {}, skipped = {}}

    for _, test in ipairs(tests) do
        if test.where ~= "any" and test.where ~= here then
            table.insert(result.skipped, test.name)
        else
            local ok, err = pcall(test.fn)

            if test.where == "world" then
                -- resets the count down, the recorded flag and the numbers left by a simulation
                Fire("PLAYER_ENTERING_WORLD")
                ADDONSELF.widgetbar:SetShown(wasShown)
            end

            if ok then
                table.insert(result.passed, test.name)
            elseif type(err) == "table" and err.skip == SKIP then
                table.insert(result.skipped, test.name .. ": " .. err.reason)
            else
                table.insert(result.failed, {name = test.name, error = tostring(err)})
                ADDONSELF.Print(RED_FONT_COLOR:WrapTextInColorCode("FAIL ") .. test.name .. ": " .. tostring(err))
            end
        end
    end

    ADDONSELF.Print(("tests in %s: %d passed, %d failed, %d skipped"):format(here, #result.passed, #result.failed, #result.skipped))

    return result
end

SLASH_BATTLEINFOTEST1 = "/battleinfotest"
SlashCmdList["BATTLEINFOTEST"] = function()
    ADDONSELF.RunTests()
end
