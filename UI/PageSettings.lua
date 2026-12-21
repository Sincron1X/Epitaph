local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

-- Two columns. Left: alerts, guild, rules. Right: display, map, banner, data.
local RIGHT_X = 356

ns:RegisterPage("settings", L.TAB_SETTINGS, 6, function(f)
    local s = function() return ns.db.settings end
    local checks = {}

    local function Section(text, anchor, x)
        local t = W.Text(f, "GameFontNormal")
        if anchor then
            t:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -20)
        else
            t:SetPoint("TOPLEFT", x or 0, -2)
        end
        t:SetText(text)
        Skin:Track(function() t:SetTextColor(Skin:Accent()) end)
        return t
    end

    local function Check(label, key, anchor, gap, onSet)
        local c = W.Check(f, label, function() return s()[key] end, function(v)
            s()[key] = v
            if onSet then onSet(v) end
            ns:Fire("SETTINGS_CHANGED")
        end)
        c:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -(gap or 2))
        checks[#checks + 1] = c
        return c
    end

    local function Buttons(anchor, a, b)
        a:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
        if b then b:SetPoint("LEFT", a, "RIGHT", 8, 0) end
        return a
    end

    -- Left: alerts --------------------------------------------------------------
    local alerts = Section(L.SECTION_ALERTS)
    local c = Check(L.OPT_BANNER, "banner", alerts, 8)
    c = Check(L.OPT_SOUND, "sound", c)
    local scopeLabel = W.Text(f, "GameFontHighlight")
    scopeLabel:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -8)
    scopeLabel:SetText(L.OPT_SCOPE)
    local scopeChips, prev = {}, nil
    for _, opt in ipairs({ { "nearby", L.SCOPE_NEARBY }, { "guild", L.SCOPE_GUILD }, { "all", L.SCOPE_ALL } }) do
        local value = opt[1]
        local chip = W.Chip(f, opt[2], function() return (s().alertScope or "nearby") == value end,
            function()
                s().alertScope = value
                for _, ch in ipairs(scopeChips) do ch.Refresh() end
                ns:Fire("SETTINGS_CHANGED")
            end, 100)
        if prev then chip:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        else chip:SetPoint("TOPLEFT", scopeLabel, "BOTTOMLEFT", 0, -6) end
        prev = chip
        scopeChips[#scopeChips + 1] = chip
    end
    c = scopeChips[1]
    local minLevel = W.Stepper(f, L.OPT_MINLEVEL, 1, 60,
        function() return s().minLevel or 1 end,
        function(v) s().minLevel = v end)
    minLevel:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 0, -10)
    c = Check(L.OPT_ASKEPITAPH, "askEpitaph", minLevel, 6)
    c = Check(L.OPT_SCREENSHOT, "deathScreenshot", c)

    -- Left: guild ---------------------------------------------------------------
    local guildTitle = Section(L.SECTION_GUILD, c)
    c = Check(L.OPT_GUILDTOASTS, "guildToasts", guildTitle, 8)
    c = Check(L.OPT_MILESTONES, "milestones", c)
    local cChat = Check(L.OPT_GUILDCHAT, "guildChat", c)
    local chatNote = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    chatNote:SetPoint("TOPLEFT", cChat, "BOTTOMLEFT", 24, -2)
    chatNote:SetWidth(310)
    chatNote:SetWordWrap(true)
    chatNote:SetText(L.OPT_GUILDCHAT_NOTE)

    -- Left: rules ---------------------------------------------------------------
    local rulesTitle = Section(L.SECTION_RULES, chatNote)
    rulesTitle:SetPoint("TOPLEFT", chatNote, "BOTTOMLEFT", -24, -20)
    Check(L.OPT_ENFORCE, "enforceRules", rulesTitle, 8)

    -- Right: display ------------------------------------------------------------
    local display = Section(L.SECTION_DISPLAY, nil, RIGHT_X)
    c = Check(L.OPT_BADGE, "badge", display, 8)
    c = Check(L.OPT_MOBTOOLTIP, "mobTooltip", c)
    c = Check(L.OPT_RESPECTS, "respects", c)
    c = Check(L.OPT_RADAR, "radar", c)
    c = Check(L.OPT_GRAVES, "graves", c)

    -- Right: world map ----------------------------------------------------------
    local mapTitle = Section(L.SECTION_MAP, c)
    c = Check(L.OPT_HEATMAP, "heatmap", mapTitle, 8, function(v) ns:SetHeatmap(v) end)
    local heatReset = W.Button(f, L.BTN_CLEAR_HEAT, 160, 24)
    Buttons(c, heatReset)
    heatReset:SetScript("OnClick", function()
        W.Confirm(L.CONFIRM_CLEAR_HEAT, function() ns:ClearHeat() end)
    end)

    -- Right: banner and badge ---------------------------------------------------
    local bannerTitle = Section(L.SECTION_BANNER, heatReset)
    local moveBtn = W.Button(f, L.BTN_MOVE, 160, 24)
    local resetBtn = W.Button(f, L.BTN_RESETPOS, 160, 24)
    Buttons(bannerTitle, moveBtn, resetBtn)
    moveBtn:SetScript("OnClick", function()
        if ns:IsBannerUnlocked() then ns:LockBanner() else ns:UnlockBanner() end
    end)
    resetBtn:SetScript("OnClick", function() ns:ResetBannerPosition() end)
    local testBtn = W.Button(f, L.BTN_TEST, 160, 24)
    Buttons(moveBtn, testBtn)
    testBtn:SetScript("OnClick", function() ns:ShowTestBanner() end)

    -- Right: data -----------------------------------------------------------------
    local dataTitle = Section(L.SECTION_DATA, testBtn)
    c = Check(L.OPT_SYNC, "historySync", dataTitle, 8)
    local syncBtn = W.Button(f, L.BTN_SYNC, 160, 24)
    local clearBtn = W.Button(f, L.BTN_CLEAR, 160, 24)
    Buttons(c, syncBtn, clearBtn)
    local lastManualSync = 0
    syncBtn:SetScript("OnClick", function()
        if GetTime() - lastManualSync < 60 then ns:Print(L.SYNC_WAIT) return end
        lastManualSync = GetTime()
        ns:RequestHistory()
        ns:Print(L.SYNC_STARTED)
    end)
    clearBtn:SetScript("OnClick", function()
        W.Confirm(L.CONFIRM_CLEAR, function() ns:ClearDeaths(); ns:Print(L.LOG_CLEARED) end)
    end)
    local graveBtn = W.Button(f, L.BTN_CLEAR_GRAVE, 160, 24)
    graveBtn:SetPoint("TOPLEFT", syncBtn, "BOTTOMLEFT", 0, -6)
    graveBtn:SetScript("OnClick", function()
        W.Confirm(L.CONFIRM_CLEAR_GRAVE, function() ns:ClearGraveyard(); ns:Print(L.GRAVE_CLEARED) end)
    end)

    -- Footer: which style is active
    local style = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    style:SetPoint("BOTTOMLEFT", 0, 0)

    local function Refresh()
        for _, ch in ipairs(checks) do ch:Refresh() end
        for _, ch in ipairs(scopeChips) do ch.Refresh() end
        minLevel:Refresh()
        moveBtn:SetLabel(ns:IsBannerUnlocked() and L.BTN_LOCK or L.BTN_MOVE)
        style:SetText(Skin:IsEUI() and L.STYLE_EUI or L.STYLE_FLAT)
    end
    return Refresh
end)
