-- Optional: when the Debugolem addon is enabled, lets it run the tests and records what happens in a battleground.
-- Loaded only through the packager debug block in BattleInfo.toc.
local _, ADDONSELF = ...
local BattleZoneHelper = ADDONSELF.BattleZoneHelper
local RegEvent = ADDONSELF.regevent

local dbg
local battle

local function CopyStat(bgid)
    local stat = BatteInfoStat[bgid] or {}
    return {win = stat.win or 0, total = stat.total or 0}
end

local function Snapshot()
    local bar = ADDONSELF.widgetbar
    return {
        shown = bar:IsShown(),
        alliance = bar.num.alliance:GetText(),
        horde = bar.num.horde:GetText(),
        elapsed = bar.elapselabel:GetText(),
        spirit = bar.spiritlabel:GetText(),
        seconds = ADDONSELF.GetBattleSeconds(),
        state = C_PvP and C_PvP.GetActiveMatchState and C_PvP.GetActiveMatchState(),
        ghost = UnitIsGhost("player"),
        nameCells = battle.cells,
    }
end

local function Tick()
    local bgid = ADDONSELF.InBattleground()
    if not bgid then
        if battle then
            dbg:Log("battle left", {before = battle.before, after = CopyStat(battle.bgid), nameCells = battle.cells})
            battle = nil
        end
        return
    end

    if not battle then
        battle = {bgid = bgid, before = CopyStat(bgid), cells = {right = 0, wrong = 0}, ghosts = 0, snapshots = 0, ticks = 0}
        dbg:Log("battle entered", {zone = GetRealZoneText(), before = battle.before})
    end

    battle.ticks = battle.ticks + 1

    -- waits for the gates to open, but reports in any case after a while
    local ready = ADDONSELF.widgetbar:IsShown() and ADDONSELF.GetBattleSeconds() > 0
    if not battle.tested and battle.ticks >= 10 and (ready or battle.ticks >= 180) then
        battle.tested = true
        dbg:Log("live tests", ADDONSELF.RunTests())
    end

    if battle.ticks % 60 == 15 and battle.snapshots < 15 then
        battle.snapshots = battle.snapshots + 1
        dbg:Log("snapshot", Snapshot())
    end

    if UnitIsGhost("player") and battle.ghosts < 10 then
        battle.ghosts = battle.ghosts + 1
        dbg:Log("ghost", {spirit = ADDONSELF.widgetbar.spiritlabel:GetText(), healerTime = GetAreaSpiritHealerTime()})
    end
end

local function OnBattleStatus()
    local winner = GetBattlefieldWinner()
    if not battle or battle.ended or not winner then
        return
    end

    battle.ended = true
    dbg:Log("battle ended", {
        winner = winner,
        faction = UnitFactionGroup("player"),
        before = battle.before,
        after = CopyStat(battle.bgid),
        autoLeaveTime = BatteInfoSettings.auto_leave_bg_time,
        snapshot = Snapshot(),
    })
end

RegEvent("PLAYER_LOGIN", function()
    dbg = Debugolem and Debugolem:New("BattleInfo")
    if not dbg then
        return
    end

    dbg:Command("test", {
        desc = "Run the in game tests of BattleInfo",
        args = {},
        run = function()
            return ADDONSELF.RunTests()
        end,
    })

    dbg:Watch("stats", function()
        local stats = {}
        for name, bgid in pairs(BattleZoneHelper.MAPNAME_BGID_MAP) do
            stats[name] = CopyStat(bgid)
        end
        return stats
    end)

    ADDONSELF.regbattlestatus(OnBattleStatus)
    C_Timer.NewTicker(1, Tick)

    hooksecurefunc("LeaveBattlefield", function()
        dbg:Log("LeaveBattlefield called")
    end)

    if PVPMatchResults then
        local lastText
        PVPMatchResults:HookScript("OnUpdate", function()
            local text = PVPMatchResults.buttonContainer.leaveButton:GetText()
            if battle and text ~= lastText then
                lastText = text
                dbg:Log("leave button", text)
            end
        end)
    end

    if PVPCellNameMixin then
        hooksecurefunc(PVPCellNameMixin, "Populate", function(cell, rowData)
            local color = battle and rowData.classToken and GetClassColorObj(rowData.classToken)
            if color then
                local r, g, b = cell.text:GetVertexColor()
                local er, eg, eb = color:GetRGB()
                local right = math.abs(r - er) + math.abs(g - eg) + math.abs(b - eb) < 0.02
                local key = right and "right" or "wrong"
                battle.cells[key] = battle.cells[key] + 1
            end
        end)
    end

    ADDONSELF.Print("test recorder ready")
end)
