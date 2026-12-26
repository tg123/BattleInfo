-- Builds the globals of a fake WoW client for ci/run.lua.
-- A function that a client does not have must stay missing here, so that calling it fails like in game.

local CLASSES = {
    WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
}

local MAPS = {[1459] = "Alterac Valley", [1460] = "Warsong Gulch", [1461] = "Arathi Basin"}

local PLAYERS = {
    {name = "Al-One", faction = 1, rank = 2, class = "MAGE"},
    {name = "Bo-Two", faction = 0, rank = 3, class = "ROGUE"},
}

local Frame = {}

local function NewFrame(parent)
    local frame = {scripts = {}, hooks = {}, events = {}, children = {}, shown = true, parent = parent}
    if parent then
        table.insert(parent.children, frame)
    end

    return setmetatable(frame, {__index = function(self, key)
        if Frame[key] then
            return Frame[key]
        end

        -- regions of OptionsSliderTemplate
        if key == "Low" or key == "High" or key == "Text" then
            self[key] = NewFrame()
            return self[key]
        end

        -- layout methods do nothing
        if type(key) == "string" and key:match("^[A-Z]") and key ~= "Icon" then
            return function() end
        end
    end})
end

function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:GetScript(name) return self.scripts[name] end
function Frame:HookScript(name, fn) table.insert(self.hooks, {name = name, fn = fn}) end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:SetText(text)
    -- the client expands plurals such as "5 |4Sec:Secs;"
    self.text = text ~= nil and tostring(text):gsub("|4([^:;]*):([^;]*);", "%2") or nil
end
function Frame:GetText() return self.text end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:SetShown(shown) self.shown = shown and true or false end
function Frame:IsShown() return self.shown end
function Frame:GetParent() return self.parent end
function Frame:GetEffectiveScale() return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1) end
function Frame:GetChildren() return unpack(self.children) end
function Frame:GetPoint() return "TOP", nil, "TOP", 0, 0 end
function Frame:GetStringWidth() return 10 end
function Frame:GetTop() return 0 end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:GetHeight() return self.height end
function Frame:CreateFontString() return NewFrame() end
function Frame:CreateTexture() return NewFrame() end
function Frame:SetVertexColor(r, g, b) self.color = {r, g, b} end
function Frame:GetVertexColor() return unpack(self.color or {1, 1, 1}) end

function Frame:Run(name, ...)
    if self.scripts[name] then
        self.scripts[name](self, ...)
    end
    for _, hook in ipairs(self.hooks) do
        if hook.name == name then
            hook.fn(self, ...)
        end
    end
end

local function Color(value)
    return {
        WrapTextInColorCode = function(_, text) return tostring(text) end,
        GetRGB = function() return value, value, value end,
    }
end

local function AddForever(G, state)
    G.LocalizedClassList = function() return CLASSES end
    G.RegionalUniqueNamesEnabled = function() return true end
    G.C_ChatInfo = {}
    G.Enum = {PvPMatchState = {Engaged = 3}}
    G.C_PvP = {
        GetScoreInfo = function(index)
            local player = state.zone == MAPS[1460] and PLAYERS[index]
            if player then
                return {name = player.name, faction = player.faction, honorLevel = player.rank, classToken = player.class}
            end
        end,
        GetTeamInfo = function()
            if state.zone == MAPS[1460] then
                return {size = 1}
            end
        end,
        GetActiveMatchDuration = function() return state.zone == MAPS[1460] and state.started and 90 or 0 end,
        GetActiveMatchState = function() return state.started and 3 or 2 end,
    }
    for rank = 5, 18 do
        G["PVP_RANK_" .. rank .. "_0"] = "Horde rank " .. rank
        G["PVP_RANK_" .. rank .. "_1"] = "Alliance rank " .. rank
    end

    G.PVPRankFrame = NewFrame()
    G.CHARACTER_FRAME_HEIGHT = 484
    G.CharacterFrameModeTabs = NewFrame()
    G.PVPMatchResults = NewFrame()
    G.PVPMatchResults.buttonContainer = {leaveButton = NewFrame()}
    G.PVPCellNameMixin = {Populate = function(cell) cell.text:SetVertexColor(1, 0, 0) end}
    for _, name in ipairs({"PVPScoreboardTab2", "PVPScoreboardTab3", "PVPScoreFrameTab2", "PVPScoreFrameTab3"}) do
        G[name] = NewFrame()
    end

    state.endEvent = "PVP_MATCH_COMPLETE"
    state.leaveButton = G.PVPMatchResults.buttonContainer.leaveButton
    state.resultFrame = G.PVPMatchResults
end

local function AddClassic(G, state)
    G.FillLocalizedClassList = function(list)
        for token, name in pairs(CLASSES) do
            list[token] = name
        end
    end
    G.C_ChatInfo = {}
    G.C_PvP = {}
    G.GetPVPRankInfo = function(rank) return "Rank " .. rank, rank - 4 end
    G.GetBattlefieldScore = function(index)
        local player = state.zone == MAPS[1460] and PLAYERS[index]
        if player then
            return player.name, 0, 0, 0, 0, player.faction, player.rank + 4, "", "", player.class
        end
    end
    G.GetBattlefieldTeamInfo = function()
        if state.zone == MAPS[1460] then
            return "", 0, 0, 0, 1
        end
    end
    G.GetBattlefieldInstanceRunTime = function() return state.zone == MAPS[1460] and 90000 or 0 end

    G.HonorFrame = NewFrame()
    G.WorldStateScoreFrame_Update = function() end
    for _, name in ipairs({"WorldStateScoreFrameLeaveButton", "WorldStateScoreFrameTab2", "WorldStateScoreFrameTab3"}) do
        G[name] = NewFrame()
    end

    state.endEvent = "UPDATE_BATTLEFIELD_STATUS"
    state.leaveButton = G.WorldStateScoreFrameLeaveButton
    state.resultFrame = G.WorldStateScoreFrameLeaveButton
end

-- client: "forever", "classic" (Era) or "tbc" (also stands for Wrath). Returns the globals and the state that run.lua changes and reads.
return function(client)
    local state = {zone = "Darkshore", started = true, now = 100000, left = 0, frames = {}, tickers = {}, BATTLEGROUND = MAPS[1460], NewFrame = NewFrame}
    local G = {}

    for _, name in ipairs({
        "error", "getfenv", "ipairs", "math", "next", "pairs", "pcall", "select", "setfenv", "setmetatable",
        "string", "table", "tonumber", "tostring", "type", "unpack",
    }) do
        G[name] = _G[name]
    end

    G._G = G
    G.mod = math.fmod
    G.floor = math.floor
    G.random = math.random
    G.date = os.date
    G.time = function(t) return t and os.time(t) or state.now end
    G.GetTime = function() return state.now end
    G.strsplit = function(_, text)
        local head, tail = text:match("^(.-)%-(.*)$")
        return head or text, tail
    end
    G.hooksecurefunc = function(target, name, fn)
        if type(target) == "string" then
            target, name, fn = G, target, name
        end
        local original = assert(target[name], "hooksecurefunc: no function " .. tostring(name))
        target[name] = function(...)
            original(...)
            fn(...)
        end
    end

    G.UIParent = NewFrame()
    G.UIParent.scale = 0.64
    G.CreateFrame = function(_, _, parent, template)
        local frame = NewFrame(parent)
        if template == "DefaultPanelBaseTemplate" or template == "DefaultPanelTemplate" then
            frame.NineSlice = NewFrame(frame)
            frame.TitleContainer = {TitleText = NewFrame()}
            frame.SetTitle = function(_, text) frame.TitleContainer.TitleText:SetText(text) end
        end
        table.insert(state.frames, frame)
        return frame
    end
    G.C_Timer = {NewTicker = function(_, fn) table.insert(state.tickers, fn) end}
    G.BackdropTemplateMixin = {}
    G.SlashCmdList = {}
    G.DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) print("    " .. text:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end}
    G.Settings = {RegisterCanvasLayoutCategory = function() return NewFrame() end, RegisterAddOnCategory = function() end}
    G.C_UI = {}
    G.C_CreatureInfo = {GetFactionInfo = function(id) return {name = id == 1 and "Alliance" or "Horde"} end}
    G.C_EventUtils = {IsEventValid = function(event) return client == "forever" or event ~= "PVP_MATCH_COMPLETE" end}
    G.C_Map = {GetMapInfo = function(id)
        local name = MAPS[id] or (client == "forever" and id == 2524 and "Darkspear Islands")
        return name and {name = name}
    end}

    G.NORMAL_FONT_COLOR = Color(1)
    G.GREEN_FONT_COLOR = Color(1)
    G.YELLOW_FONT_COLOR = Color(1)
    G.RED_FONT_COLOR = Color(1)
    G.HONOR_TODAY = "Today"
    G.HONOR_YESTERDAY = "Yesterday"
    G.HONOR_LIFETIME = "Lifetime"
    G.LEAVE_BATTLEGROUND = "Leave Battleground"

    G.GetLocale = function() return "enUS" end
    G.GetBuildInfo = function() return "", "", "", ({forever = 16001, classic = 11509, tbc = 20506})[client] end
    G.GetRealmName = function() return "Home" end
    G.GetRealZoneText = function() return state.zone end
    G.SecondsToTime = function(seconds) return seconds .. " |4Sec:Secs;" end
    G.GetClassColorObj = function(class) return CLASSES[class] and Color(class == "MAGE" and 0.3 or 0.6) end
    G.UnitFactionGroup = function() return "Alliance" end
    G.UnitGUID = function() return "Player-1" end
    G.UnitIsGhost = function() return false end
    G.GetAreaSpiritHealerTime = function() return 0 end
    G.RequestBattlefieldScoreData = function() end
    G.GetBattlefieldWinner = function() return state.winner end
    G.GetBattlefieldPortExpiration = function(index) return index == 1 and 80 or 0 end
    G.PVPReadyDialog = NewFrame(G.UIParent)
    G.LeaveBattlefield = function() state.left = state.left + 1 end

    local widget = NewFrame()
    widget.Icon = NewFrame()
    G.UIWidgetTopCenterContainerFrame = NewFrame(G.UIParent)
    G.UIWidgetTopCenterContainerFrame.GetChildren = function() return widget end

    if client == "forever" then
        AddForever(G, state)
    else
        AddClassic(G, state)
        if client == "tbc" then
            -- HonorFrame exists as well, but the client never opens it
            G.PVPFrame = NewFrame()
            G.GetPVPRankInfo = nil
        end
    end

    return G, state
end
