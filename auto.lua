local _, ADDONSELF = ...
local RegEvent = ADDONSELF.regevent
local RegisterKeyChangedCallback = ADDONSELF.RegisterKeyChangedCallback 

local autoleavetime = 120

RegisterKeyChangedCallback("auto_leave_bg_time", function(v)
    autoleavetime = v
end)

local timetoleave = 0
ADDONSELF.regbattlestatus(function()
    if GetBattlefieldWinner() and timetoleave == 0 then
        timetoleave = time() + autoleavetime
    end
end)

RegEvent("PLAYER_ENTERING_WORLD", function()
    timetoleave = 0
end)

-- local function AnyPennyLeft()
--     if not BattleZoneHelper:IsInAlterac() then
--         return false
--     end

--     local data = BattleZoneHelper:GetAlteracPOI()

--     return (data[BattleZoneHelper.POI_HORDE_TOWER_HALF] or 0) > 0 or
--            (data[BattleZoneHelper.POI_ALLIANCE_TOWER_HALF] or 0) > 0 

-- end

ADDONSELF.UpdateAutoLeave = function(leaveButton)
    if timetoleave == 0 then
        return
    end

    -- if AnyPennyLeft() then
    --     ADDONSELF.Print(L["Waiting for Bunker/Tower to be destroyed, stopping auto-leave"])
    --     timetoleave = 0
    --     return
    -- end

    local left = math.max(0, timetoleave - time())

    if left == 0 then
        timetoleave = 0
        LeaveBattlefield()
    end

    leaveButton:SetText(LEAVE_BATTLEGROUND .. GREEN_FONT_COLOR:WrapTextInColorCode("(" .. left .. ")"))
end

RegEvent("ADDON_LOADED", function()
    local leaveButton = WorldStateScoreFrameLeaveButton
    local updater = leaveButton
    if PVPMatchResults then
        -- PVPMatchResults rewrites the button text in its own OnUpdate, so run after it
        leaveButton = PVPMatchResults.buttonContainer.leaveButton
        updater = PVPMatchResults
    end

    if not leaveButton then
        return
    end

    updater:HookScript("OnUpdate", function()
        ADDONSELF.UpdateAutoLeave(leaveButton)
    end)
end)