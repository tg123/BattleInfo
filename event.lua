local ADDONNAME, ADDONSELF = ...

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")

local m = {}
local a = {}
ADDONSELF.events = m

f:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local name = select(1, ...)

        local cbs = a[name]
        if cbs then
            for _, cb in pairs(cbs) do
                cb(...)
            end
        end

        if ADDONNAME ~= name then
            return
        end
    end

    local cbs = m[event]
    if cbs then
        for _, cb in pairs(cbs) do
            cb(...)
        end
    end
end)

ADDONSELF.regevent = function(event, cb)
    if not m[event] then
        m[event] = {}
    end

    f:RegisterEvent(event)
    table.insert(m[event] , cb)
end

ADDONSELF.regbattlestatus = function(cb)
    ADDONSELF.regevent("UPDATE_BATTLEFIELD_STATUS", cb)

    if C_EventUtils and C_EventUtils.IsEventValid("PVP_MATCH_COMPLETE") then
        ADDONSELF.regevent("PVP_MATCH_COMPLETE", cb)
    end
end

ADDONSELF.regaddonloaded = function(addon, cb)
    if not a[addon] then
        a[addon] = {}
    end

    table.insert(a[addon] , cb)
end