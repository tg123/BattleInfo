local _, ADDONSELF = ...
local L = ADDONSELF.L
local RegEvent = ADDONSELF.regevent
local BattleZoneHelper = ADDONSELF.BattleZoneHelper
local RegisterKeyChangedCallback = ADDONSELF.RegisterKeyChangedCallback 


if HONOR_THISWEEK == nil then HONOR_THISWEEK = L["This Week"] end
if HONOR_LASTWEEK == nil then HONOR_LASTWEEK = L["Last Week"] end

local winratestats = {
    HONOR_TODAY, 
    HONOR_YESTERDAY, 
    HONOR_THISWEEK, 
    HONOR_LASTWEEK, 
    HONOR_LIFETIME,
}

-- The panel looks like a part of the window next to it and has the same height.
-- TBC and Wrath also have HonorFrame, but never open it. PVPRankFrame is the PvP tab of Forever.
local honorFrame = PVPFrame or HonorFrame or PVPRankFrame

local COLUMN_WIDTH, MAX_ROWS = 212, 4
local LEFT, TOP, RIGHT, BOTTOM = 10, 28, 8, 8
local PANEL_HEIGHT, LINE_ALPHA
local f

if honorFrame and honorFrame == PVPRankFrame then
    PANEL_HEIGHT, LINE_ALPHA = 484, 1

    f = CreateFrame("Frame", nil, honorFrame, "DefaultPanelBaseTemplate")
    -- the side tabs start 30 below the top of the character frame, this puts both title bars on one line
    f:SetPoint("TOPLEFT", CharacterFrameModeTabs, "TOPRIGHT", 0, 30)

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAtlas("UI-Character-Info-Stat-BG")
    bg:SetPoint("TOPLEFT", 8, -20)
    bg:SetPoint("BOTTOMRIGHT", -2, 2)
else
    -- the old windows have a transparent margin around their art
    PANEL_HEIGHT, LINE_ALPHA = 428, 0.3

    f = CreateFrame("Frame", nil, honorFrame, "DefaultPanelTemplate")
    f:SetPoint("TOPLEFT", honorFrame, "TOPRIGHT", -32, -13)

    -- this border has a socket for a close button
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", 4, 5)
    close:SetFrameLevel(510)
    close:SetScript("OnClick", function()
        f:Hide()
    end)
    f.close = close
end
f:SetTitle(L["Win Rate"])

ADDONSELF.statpanel = f

-- rows and columns for a number of battlegrounds, a second column only when they do not fit into one
ADDONSELF.GetStatGrid = function(count, maxRows)
    local columns = count > maxRows and 2 or 1
    return math.ceil(count / columns), columns
end

local function Today()
    return math.floor((time() + time(date("*t", time())) - time(date("!*t", time()))) / 86400) 
end

local labels = {}

-- a title bar with one line per period
local function DrawStat(bgid, row, column, height)
    local barHeight = height < 110 and 25 or 32
    local lineHeight = math.min(19, math.floor((height - barHeight) / #winratestats))

    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", f, LEFT + COLUMN_WIDTH * column, -TOP - height * row)
    p:SetSize(COLUMN_WIDTH, height)

    local bar = p:CreateTexture(nil, "BACKGROUND")
    bar:SetAtlas("UI-Character-Info-Title")
    bar:SetSize(196, barHeight - 2)
    bar:SetPoint("TOP", 0, -2)

    local title = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    title:SetPoint("CENTER", bar, "CENTER", 0, 1)
    title:SetText(BattleZoneHelper.BGID_MAPNAME_MAP[bgid])

    labels[bgid] = {}
    for idx, n in ipairs(winratestats) do
        local y = -barHeight - (idx - 1) * lineHeight

        if idx % 2 == 0 then
            local line = p:CreateTexture(nil, "BACKGROUND")
            line:SetAtlas("UI-Character-Info-Line-Bounce")
            line:SetAlpha(LINE_ALPHA)
            line:SetSize(190, lineHeight)
            line:SetPoint("TOP", 0, y)
        end

        local name = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        name:SetPoint("LEFT", p, "TOPLEFT", 18, y - lineHeight / 2)
        name:SetText(n .. ":")

        local value = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        value:SetPoint("RIGHT", p, "TOPRIGHT", -18, y - lineHeight / 2)
        labels[bgid][n] = value
    end
end
local function UpdateStatLabel(l, win, total)
    win = win or 0
    total = total or 0

    local rate = ""
    if total > 0 then
        rate = "= " .. NORMAL_FONT_COLOR:WrapTextInColorCode((math.floor(win / total * 10000) / 100) .. "%")
    end
    l:SetText(string.format("%s/%s %s", GREEN_FONT_COLOR:WrapTextInColorCode(win), YELLOW_FONT_COLOR:WrapTextInColorCode(total), rate))
end

local function UpdateStatLabels()
    local today = Today()

    for bgid, ls in pairs(labels) do
        local stat = {}
        for _, n in pairs(winratestats) do
            stat[n] = {}
        end

        stat[HONOR_TODAY].win = (BatteInfoStat[bgid][today] or {}).win
        stat[HONOR_TODAY].total = (BatteInfoStat[bgid][today] or {}).total

        stat[HONOR_YESTERDAY].win = (BatteInfoStat[bgid][today - 1] or {}).win
        stat[HONOR_YESTERDAY].total = (BatteInfoStat[bgid][today - 1] or {}).total

        stat[HONOR_LIFETIME].win = (BatteInfoStat[bgid] or {}).win
        stat[HONOR_LIFETIME].total = (BatteInfoStat[bgid] or {}).total

        -- this week
        do
            local s = {}
            s.win = 0
            s.total = 0

            for i = 0, 6 do
                s.win = s.win + ((BatteInfoStat[bgid][today - i] or {}).win or 0)
                s.total = s.total + ((BatteInfoStat[bgid][today - i] or {}).total or 0)
            end

            stat[HONOR_THISWEEK] = s
        end

        -- last week
        do
            local s = {}
            s.win = 0
            s.total = 0

            for i = 7, 13 do
                s.win = s.win + ((BatteInfoStat[bgid][today - i] or {}).win or 0)
                s.total = s.total + ((BatteInfoStat[bgid][today - i] or {}).total or 0)
            end

            stat[HONOR_LASTWEEK] = s
        end

        for n, l in pairs(ls) do
            UpdateStatLabel(l, stat[n].win, stat[n].total)
        end

        -- local stat = BatteInfoStat[bgid]
    end
end


local FACTION_HORDE = 0
local FACTION_ALLIANCE = 1

local function PlayerFaction() 
    local factionGroup = UnitFactionGroup("player");
    if ( factionGroup == "Alliance" ) then
        return FACTION_ALLIANCE
    else
        return FACTION_HORDE
    end
end

local scorerecorded = false
RegEvent("PLAYER_ENTERING_WORLD", function()
    scorerecorded = false
end)

ADDONSELF.regbattlestatus(function()
    if scorerecorded then
        return
    end

    local battlefieldWinner = GetBattlefieldWinner()

    if battlefieldWinner then
        local battleGroundID = BattleZoneHelper.MAPNAME_BGID_MAP[GetRealZoneText()]
        local win = battlefieldWinner == PlayerFaction()
        if battleGroundID then
            local today = Today()
            BatteInfoStat[battleGroundID] = BatteInfoStat[battleGroundID] or {}
            BatteInfoStat[battleGroundID][today] = BatteInfoStat[battleGroundID][today] or {}

            local stats = {BatteInfoStat[battleGroundID], BatteInfoStat[battleGroundID][today]}

            for _, stat in pairs(stats) do
                stat.win = stat.win or 0
                stat.total = stat.total or 0

                stat.total = stat.total + 1

                if win then
                    stat.win = stat.win + 1
                end
            end

            scorerecorded = true

        end
        
        UpdateStatLabels()
    end
end)

RegEvent("ADDON_LOADED", function()
    BatteInfoStat = BatteInfoStat or {}

    local bgids = {}
    for _, id in pairs(BattleZoneHelper.MAPNAME_BGID_MAP) do
        BatteInfoStat[id] = BatteInfoStat[id] or {
            start = time(),
        }
        table.insert(bgids, id)
    end
    table.sort(bgids)

    local rows, columns = ADDONSELF.GetStatGrid(#bgids, MAX_ROWS)
    local height = math.floor((PANEL_HEIGHT - TOP - BOTTOM) / rows)
    for i, id in ipairs(bgids) do
        DrawStat(id, (i - 1) % rows, math.floor((i - 1) / rows), height)
    end

    f:SetSize(LEFT + COLUMN_WIDTH * columns + RIGHT, PANEL_HEIGHT)

    UpdateStatLabels()

    local enabled = true
    RegisterKeyChangedCallback("stat_window", function(v)
        enabled = v
        -- without a frame to attach to it would float on the screen
        f:SetShown(v and honorFrame ~= nil)
    end)

    if honorFrame then
        -- the close button only hides the panel until the window is opened again
        honorFrame:HookScript("OnShow", function()
            f:SetShown(enabled)
        end)
    end   
    
end)
