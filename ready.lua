local _, ADDONSELF = ...
local RegEvent = ADDONSELF.regevent
local RegisterKeyChangedCallback = ADDONSELF.RegisterKeyChangedCallback

-- seconds left to enter the battleground of a queue slot, nil when unknown
ADDONSELF.GetEnterCountdown = function(index)
    local seconds = index and GetBattlefieldPortExpiration and GetBattlefieldPortExpiration(index) or 0
    if seconds > 0 then
        return seconds
    end
end

RegEvent("ADDON_LOADED", function()
    if not PVPReadyDialog then
        return
    end

    -- Below the window, because its layout differs between clients. The buttons of Blizzard stay untouched,
    -- entering is a protected action.
    local f = CreateFrame("Frame", nil, PVPReadyDialog)
    f:SetPoint("TOP", PVPReadyDialog, "BOTTOM", 0, -4)
    f:SetSize(100, 24)
    ADDONSELF.readycountdown = f

    local l = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    l:SetPoint("CENTER")
    f.label = l

    f.Update = function()
        local seconds = ADDONSELF.GetEnterCountdown(PVPReadyDialog.activeIndex)
        l:SetText(seconds and SecondsToTime(seconds) or "")
    end
    f:SetScript("OnUpdate", f.Update)

    RegisterKeyChangedCallback("show_enter_countdown", function(v)
        f:SetShown(v)
    end)
end)
