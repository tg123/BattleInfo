local _, ADDONSELF = ...
local L = ADDONSELF.L
local RegEvent = ADDONSELF.regevent
local BattleZoneHelper = ADDONSELF.BattleZoneHelper
local RegisterKeyChangedCallback = ADDONSELF.RegisterKeyChangedCallback 

-- without the parent the UI scale does not apply and the labels drift away from the score widgets
local f = CreateFrame("Frame", nil, UIParent)
f:SetAllPoints(UIWidgetTopCenterContainerFrame)
ADDONSELF.widgetbar = f

-- do
--     local av = CreateFrame("Frame", nil, f)
--     av:SetAllPoints()
--     f.av = av
--     av.forcehide = false
--     av.nums = {}

--     RegisterKeyChangedCallback("show_alterac", function(v)
--         av.forcehide = not v
--     end)
-- end

local spirittime
local resurrectionInterval = 31515
local resurrectionStartOffsets = {
    [BattleZoneHelper.BGID_WARSONG] = 5,
}

local function GetSpiritHealerText()
	if spirittime then
		local x = mod(resurrectionInterval - mod((( GetTime() - spirittime)) * 1000, resurrectionInterval), resurrectionInterval) / 1000 + 1
		if x > 30 then
			return L["Resurrecting..."]
        end
		return L["Next resurrection in %s sec"]:format(GREEN_FONT_COLOR:WrapTextInColorCode(floor(x)))
	else
		return L["Next resurrection: unknown"]
	end
end

local function UpdatepiritHealerText()
    local spiritHealerTime = GetAreaSpiritHealerTime()
    if spiritHealerTime > 0 then
        spirittime = GetTime() + spiritHealerTime
    elseif not spirittime then
        local bgid = ADDONSELF.InBattleground()
        local elapsed = ADDONSELF.GetBattleSeconds()
        if bgid and elapsed > 0 then
            local offset = resurrectionStartOffsets[bgid] or 0
            local phase = mod((elapsed + offset) * 1000, resurrectionInterval)
            spirittime = GetTime() + (resurrectionInterval - phase) / 1000
        end
    end

    f.spiritlabel:SetText(GetSpiritHealerText())
end


-- local function CreateAlteracStatus()

--     local av = f.av
    
--     if av.created then
--         return
--     end

--     local poiequal = function(poi1, poi2)
--         local arr1 = {GetPOITextureCoords(poi1)}
--         local arr2 = {GetPOITextureCoords(poi2)}

--         for i = 1, 4 do
--             if arr1[i] ~= arr2[i] then
--                 return false
--             end
--         end

--         return true
--     end

--     -- this is tricky, cause during login, poi is not available. retry later
--     if poiequal(BattleZoneHelper.POI_ALLIANCE_TOWER, BattleZoneHelper.POI_ALLIANCE_GRAVEYARD) then
--         return
--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetAtlas("alliance_icon_horde_flag-icon")
--         t:SetWidth(42)
--         t:SetHeight(42)
--         t:SetPoint("TOP", av, "TOP", -3, 0)

--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetPoint("TOP", av, "TOP", 15, -5)
--         t:SetWidth(16)
--         t:SetHeight(16)
--         t:SetTexture("Interface/Minimap/POIIcons")
        
--         local x1, x2, y1, y2 = GetPOITextureCoords(BattleZoneHelper.POI_ALLIANCE_TOWER) -- Alliance Tower
--         t:SetTexCoord(x1, x2, y1, y2)

--         local l = av:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
--         l:SetPoint("TOPLEFT", t, "TOPLEFT", 20, -3)
--         l:SetText("?")
--         av.nums[10] = l
--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetPoint("TOP", av, "TOP", 50, -5)
--         t:SetWidth(16)
--         t:SetHeight(16)
--         t:SetTexture("Interface/Minimap/POIIcons")
        
--         local x1, x2, y1, y2 = GetPOITextureCoords(BattleZoneHelper.POI_ALLIANCE_GRAVEYARD) -- Alliance Graveyard 
--         t:SetTexCoord(x1, x2, y1, y2)

--         local l = av:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
--         l:SetPoint("TOPLEFT", t, "TOPLEFT", 20, -3)
--         l:SetText("?")
--         av.nums[14] = l
--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetAtlas("horde_icon_alliance_flag-icon")
--         t:SetWidth(42)
--         t:SetHeight(42)
--         t:SetPoint("TOP", av, "TOP", -3, -25)
--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetPoint("TOP", av, "TOP", 15, -27)
--         t:SetWidth(16)
--         t:SetHeight(16)
--         t:SetTexture("Interface/Minimap/POIIcons")
        
--         local x1, x2, y1, y2 = GetPOITextureCoords(BattleZoneHelper.POI_HORDE_TOWER) -- Horde Tower
--         t:SetTexCoord(x1, x2, y1, y2)

--         local l = av:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
--         l:SetPoint("TOPLEFT", t, "TOPLEFT", 20, -3)
--         l:SetText("?")
--         av.nums[9] = l
--     end

--     do
--         local t = av:CreateTexture(nil, "BACKGROUND")
--         t:SetPoint("TOP", av, "TOP", 50, -27)
--         t:SetWidth(16)
--         t:SetHeight(16)
--         t:SetTexture("Interface/Minimap/POIIcons")
        
--         local x1, x2, y1, y2 = GetPOITextureCoords(BattleZoneHelper.POI_HORDE_GRAVEYARD) -- Horde Graveyard 
--         t:SetTexCoord(x1, x2, y1, y2)

--         local l = av:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
--         l:SetPoint("TOPLEFT", t, "TOPLEFT", 20, -3)
--         l:SetText("?")
--         av.nums[12] = l
--     end        

--     av.created = true
-- end

-- local function UpdateAlteracNumbers()
--     if not BattleZoneHelper:IsInAlterac() then
--         return
--     end

--     CreateAlteracStatus()

--     local data = BattleZoneHelper:GetAlteracPOI()
--     for _, l in pairs(f.av.nums) do
--         l:SetText("0")
--     end
    
--     for t, n in pairs(data) do
--         if f.av.nums[t] then
--             f.av.nums[t]:SetText(n)
--         end
--     end
-- end

local function HideAll()
    f:Hide()
end

local function ShowAll()
    f:Show()
end

local function OnUpdate()
    if not ADDONSELF.InBattleground() or not UIWidgetTopCenterContainerFrame:GetChildren() then
        HideAll()
        return
    end

    -- enter av from other bg while UIWidgetTopCenterContainerFrame is not clean
    for _, w in pairs({UIWidgetTopCenterContainerFrame:GetChildren()}) do
        if not w:IsShown() then
            HideAll()
            return
        end
    end

    ShowAll()
    UpdatepiritHealerText()

    f.elapselabel:SetText(SecondsToTime(ADDONSELF.GetBattleSeconds()))

    RequestBattlefieldScoreData()
end
f.Update = OnUpdate

-- RegEvent("AREA_POIS_UPDATED", function()
--     UpdateAlteracNumbers()
-- end)

RegEvent("PLAYER_ENTERING_WORLD", function()
    spirittime = nil
    
    f.num.alliance:SetText("")
    f.num.horde:SetText("")
    f.num.stat = nil
    f.num:ClearAllPoints()
    f.num:Hide()

    -- UpdateAlteracNumbers()

end)

local FACTION_HORDE = 0
local FACTION_ALLIANCE = 1

RegEvent("UPDATE_BATTLEFIELD_SCORE", function()

    local stat = {}
    stat[FACTION_ALLIANCE] = {
        class = {},
        realm = {},
        maxrealm = "",
        maxrealmc = 0,
        rank = 0,
    }
    stat[FACTION_HORDE] = {
        class = {},
        realm = {},
        maxrealm = "",
        maxrealmc = 0,
        rank = 0,
    }

    for i = 1, 80 do
        local playerName, faction, rank, filename = ADDONSELF.GetPlayerScore(i)

        if filename then
            if not stat[faction].class[filename] then
                stat[faction].class[filename] = 0
            end

            stat[faction].class[filename] = stat[faction].class[filename] + 1

            local realm = ADDONSELF.GetPlayerRealm(playerName)

            if realm then
                stat[faction].realm[realm] = (stat[faction].realm[realm] or 0) + 1

                if stat[faction].maxrealmc < stat[faction].realm[realm] then
                    stat[faction].maxrealmc = stat[faction].realm[realm]
                    stat[faction].maxrealm  = realm
                end
            end

            stat[faction].rank = stat[faction].rank + rank
        end
    end

    local numHorde = ADDONSELF.GetTeamSize(FACTION_HORDE)
    local numAlliance = ADDONSELF.GetTeamSize(FACTION_ALLIANCE)
    
    stat[FACTION_HORDE].count = numHorde
    stat[FACTION_ALLIANCE].count = numAlliance

    f.num.alliance:SetText(numAlliance)
    f.num.horde:SetText(numHorde)

    f.num.stat = stat

    -- if BattleZoneHelper:IsInAlterac() then
    --     f.num:SetPoint("TOPLEFT", f, -35, 0)    
    -- else

        -- calibrate num pos
        local r = f
        for _, w in pairs({UIWidgetTopCenterContainerFrame:GetChildren()}) do
            if w.Icon then

                local _, _, p = w:GetPoint()
                if p == "TOP" then
                    r = w.Icon
                    break
                end
            end
        end

        f.num:SetPoint("TOPLEFT", r, -15, 2)    
    -- end    

    if f.num.showing then
        f.num:Show()
    else
        f.num:Hide()
    end
end)

RegEvent("ADDON_LOADED", function()

    -- do
    --     local setID = C_UIWidgetManager.GetTopCenterWidgetSetID()
    --     if setID then
    --         hooksecurefunc(UIWidgetManager.registeredWidgetSetContainers[setID], "layoutFunc", function()
    --             print(11)
    --         end)
    --     end
    -- end
   
    local setFontSize = function(l)
        RegisterKeyChangedCallback("label_size", function(v)
            if v > 0 then
                l:SetTextHeight(v)
            end
        end)
    end


    do
        local tooltip = CreateFrame("GameTooltip", "BattleInfoNumber" .. random(10000), UIParent, "GameTooltipTemplate")

        UIWidgetTopCenterContainerFrame:SetMovable(true)
        local dragStart = function()
            tooltip:Hide()

            if IsAltKeyDown() then
                UIWidgetTopCenterContainerFrame:StartMoving()
            end
        end

        local dragStop = function()
            UIWidgetTopCenterContainerFrame:StopMovingOrSizing()
        end

        local hideTooltip = function()
            tooltip:Hide()
            tooltip:SetOwner(UIParent, "ANCHOR_NONE")
        end

        local num = CreateFrame("Frame", nil, f)
        num:SetSize(35, 42)

        num:SetScript("OnLeave", hideTooltip)

        f.num = num

        local factionLoc = {}
        factionLoc[FACTION_ALLIANCE] = C_CreatureInfo.GetFactionInfo(1).name
        factionLoc[FACTION_HORDE] = C_CreatureInfo.GetFactionInfo(2).name

        local showTooltip = function(faction, clickable)
            if not num.stat then
                return
            end
            if #num.stat == 0 then
                return
            end

            local stat = num.stat[faction]

            tooltip:SetOwner(num, "ANCHOR_LEFT")
            tooltip:SetText(factionLoc[faction])
            tooltip:AddLine(" ")

            if stat.maxrealmc / stat.count  > 0.15 and stat.maxrealmc > 1 then
                tooltip:AddDoubleLine(stat.maxrealm, string.format("%d/%d", stat.maxrealmc, stat.count))
                tooltip:AddLine(" ")
            end

            if stat.rank > 0 then
                local rank = math.floor(stat.rank / stat.count)
                local rankName, rankNumber = ADDONSELF.GetRankInfo(rank, faction)
                if rankName and rankNumber then
                    tooltip:AddDoubleLine(L["Average rank"], rankName .. " (R" .. rankNumber .. ")")
                    tooltip:AddLine(" ")
                end
            end

            for c, n in pairs(stat.class) do
                local color = GetClassColorObj(c)
                tooltip:AddDoubleLine(color:WrapTextInColorCode(ADDONSELF.CLASS_LOC[c]), n)
            end

            if clickable then
                tooltip:AddLine(" ")
                tooltip:AddLine(GREEN_FONT_COLOR:WrapTextInColorCode(L["Click to announce to your team"]))
            end

            tooltip:Show()
        end

        local yellComposition = function(faction)
            if not num.stat then
                return
            end
            if #num.stat == 0 then
                return
            end

            local stat = num.stat[faction]
            local text = factionLoc[faction]

            for c, n in pairs(stat.class) do
                text = text .. " " .. ADDONSELF.CLASS_LOC[c] .. ":" .. n
            end

            if stat.maxrealmc / stat.count  > 0.15 and stat.maxrealmc > 1 then
                text = text .. " " .. stat.maxrealm .. ":" .. string.format("%d/%d", stat.maxrealmc, stat.count)
            end

            if stat.rank > 0 then
                local rank = math.floor(stat.rank / stat.count)
                local rankName, rankNumber = ADDONSELF.GetRankInfo(rank, faction)
                if rankName and rankNumber then
                    text = text .. " " .. L["Average rank"] .. ":" .. rankName .. " (R" .. rankNumber .. ")"
                end
            end            

            ADDONSELF.SendToTeam(text)
        end

        -- faction tabs of the score board, which one exists depends on the client
        local hookScoreTabs = function(id, faction)
            for _, prefix in ipairs({"WorldStateScoreFrameTab", "PVPScoreboardTab", "PVPScoreFrameTab"}) do
                local tab = _G[prefix .. id]
                if tab then
                    tab:HookScript("OnEnter", function()
                        showTooltip(faction)
                    end)
                    tab:HookScript("OnLeave", hideTooltip)
                end
            end
        end


        do
            local t =  CreateFrame("Frame", nil, num)
            t:SetPoint("TOPLEFT", num, 0, -7)
            t:SetSize(35, 10)
            t:SetScript("OnMouseUp", function()
                yellComposition(FACTION_ALLIANCE)
            end)
            t:SetScript("OnEnter", function()
                showTooltip(FACTION_ALLIANCE, true)
            end)
            t:SetScript("OnLeave", hideTooltip)
            hookScoreTabs(2, FACTION_ALLIANCE)
            t:RegisterForDrag("LeftButton")
            t:SetScript("OnDragStart", dragStart)
            t:SetScript("OnDragStop", dragStop)

            local l = t:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            l:SetPoint("TOPLEFT", num, 0, -7)
            f.num.alliance = l
            setFontSize(l)
            -- l:SetText("10")
        end

        do
            local t =  CreateFrame("Frame", nil, num)
            t:SetPoint("TOPLEFT", num, 0, -33)
            t:SetSize(35, 21)
            t:SetScript("OnMouseUp", function()
                yellComposition(FACTION_HORDE)
            end)
            t:SetScript("OnEnter", function()
                showTooltip(FACTION_HORDE, true)
            end)
            t:SetScript("OnLeave", hideTooltip)
            hookScoreTabs(3, FACTION_HORDE)
            t:RegisterForDrag("LeftButton")
            t:SetScript("OnDragStart", dragStart)
            t:SetScript("OnDragStop", dragStop)

            local l = t:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
            l:SetPoint("TOPLEFT", num, 0, -33)
            f.num.horde = l
            setFontSize(l)
            -- l:SetText("20")
        end

        RegisterKeyChangedCallback("show_number", function(v)
            if v then
                f.num:Show()
                f.num.showing = true
            else
                f.num:Hide()
                f.num.showing = false
            end
        end)
    end

    do
        local l = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        l:SetPoint("TOPLEFT", f.num, 42, -50)
        setFontSize(l)
        f.elapselabel = l
        RegisterKeyChangedCallback("show_time_elapsed", function(v)
            if v then
                l:Show()
            else
                l:Hide()
            end
        end)
    end

    do
        local l = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        l:SetPoint("TOPLEFT", f.num, 42, 12)
        setFontSize(l)

        f.spiritlabel = l
        RegisterKeyChangedCallback("show_spirit_heal", function(v)
            if v then
                l:Show()
            else
                l:Hide()
            end
        end)
    end

    UIWidgetTopCenterContainerFrame:HookScript("OnUpdate", OnUpdate)

    do
        local MAX_SCORE_BUTTONS = 22
        local color = true

        RegisterKeyChangedCallback("wsp_unit_color", function(v)
            color = v
            pcall(WorldStateScoreFrame_Update)
        end)   

        if PVPCellNameMixin then
            hooksecurefunc(PVPCellNameMixin, "Populate", function(cell, rowData)
                local classColor = color and rowData.classToken and GetClassColorObj(rowData.classToken)
                if classColor then
                    cell.text:SetVertexColor(classColor:GetRGB())
                end
            end)
        end

        if not WorldStateScoreFrame_Update then
            return
        end

        hooksecurefunc("WorldStateScoreFrame_Update", function() 
            if not color then
                return
            end

            for i = 1, MAX_SCORE_BUTTONS do
                local scoreButton = _G["WorldStateScoreButton"..i]

                if scoreButton and scoreButton.index then
                    local _, _, _, _, _, _, _, _, _, filename = GetBattlefieldScore(scoreButton.index)

                    local text = scoreButton.name.text:GetText()

                    if text and filename then
                        local classColor = GetClassColorObj(filename)
                        scoreButton.name.text:SetText(classColor:WrapTextInColorCode(text))
                    end
                end
            end
        end)
    end
end)