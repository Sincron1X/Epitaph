local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- Graveyard: my fallen (and abandoned) characters, each with its gravestone,
-- and the Hall of the Undying: everyone who reached the level cap alive.
------------------------------------------------------------------------------
local GOLD = { 1, 0.82, 0 }
local ROW_H = 34
local LIST_W = 236

ns:RegisterPage("graveyard", L.TAB_GRAVEYARD, 3, function(f)
    local entries, selected, offset = {}, nil, 0
    local mode = "fallen" -- or "undying"
    local Render

    local list = CreateFrame("Frame", nil, f, "BackdropTemplate")
    list:SetPoint("TOPLEFT", 0, 0)
    list:SetPoint("BOTTOMLEFT", 0, 0)
    list:SetWidth(LIST_W)
    Skin:Panel(list)

    local chipW = math.floor((LIST_W - 28) / 3)
    local fallenChip = W.Chip(list, L.HALL_FALLEN, function() return mode == "fallen" end,
        function() mode = "fallen"; selected = nil; offset = 0; Render() end, chipW)
    fallenChip:SetPoint("TOPLEFT", 8, -3)
    local undyingChip = W.Chip(list, L.HALL_UNDYING, function() return mode == "undying" end,
        function() mode = "undying"; selected = nil; offset = 0; Render() end, chipW)
    undyingChip:SetPoint("LEFT", fallenChip, "RIGHT", 6, 0)
    local duelsChip = W.Chip(list, L.HALL_DUELS, function() return mode == "duels" end,
        function() mode = "duels"; selected = nil; offset = 0; Render() end, chipW)
    duelsChip:SetPoint("LEFT", undyingChip, "RIGHT", 6, 0)

    local rowsCount = 11
    local rows = {}
    for i = 1, rowsCount do
        local row = CreateFrame("Button", nil, list)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 1, -(30 + (i - 1) * ROW_H))
        row:SetPoint("TOPRIGHT", -1, -(30 + (i - 1) * ROW_H))
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture(Skin.WHITE)
        local sel = row:CreateTexture(nil, "BACKGROUND")
        sel:SetAllPoints()
        sel:SetTexture(Skin.WHITE)
        row.sel = sel
        Skin:Track(function()
            local r, g, b = Skin:Accent()
            hl:SetVertexColor(r, g, b, 0.10)
            sel:SetVertexColor(r, g, b, 0.22)
        end)
        row.name = W.Cell(row, LIST_W - 40, "GameFontHighlight")
        row.name:SetPoint("TOPLEFT", 10, -4)
        row.info = W.Cell(row, LIST_W - 40, "GameFontHighlightSmall", W.TEXT_DIM)
        row.info:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
        row:SetScript("OnClick", function()
            selected = row.entry
            Render()
        end)
        local del = W.GlyphButton(row, "x", 18)
        del:SetPoint("RIGHT", -4, 0)
        row.del = del
        del:SetScript("OnClick", function()
            local e = row.entry
            if not e or mode ~= "fallen" then return end
            W.Confirm(L.CONFIRM_REMOVE_GRAVE:format(e.name or L.UNKNOWN), function()
                ns:RemoveGravestone(e.guid)
                ns:Print(L.GRAVE_REMOVED)
            end)
        end)
        rows[i] = row
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        Render()
    end)

    -- Card area
    local area = CreateFrame("Frame", nil, f)
    area:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
    area:SetPoint("BOTTOMRIGHT", 0, 0)

    local card = ns:CreateGravestone(area)
    card:SetPoint("TOP", 0, -4)

    local shareBtn = W.Button(area, L.BTN_FULLSCREEN, 180, 26, true)
    shareBtn:SetPoint("TOP", card, "BOTTOM", 0, -16)
    shareBtn:SetScript("OnClick", function() if selected then ns:ShowGravestoneFullscreen(selected) end end)

    -- Honour plaque for the Undying view
    local plaque = CreateFrame("Frame", nil, area, "BackdropTemplate")
    plaque:SetSize(300, 300)
    plaque:SetPoint("TOP", 0, -4)
    Skin:Panel(plaque)
    plaque:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
    local pLines = {}
    local function PLine(font, color, gap)
        local fs = W.Text(plaque, font, color)
        fs:SetWidth(270)
        fs:SetJustifyH("CENTER")
        fs:SetWordWrap(true)
        if #pLines == 0 then fs:SetPoint("TOP", 0, -26) else fs:SetPoint("TOP", pLines[#pLines], "BOTTOM", 0, -(gap or 8)) end
        pLines[#pLines + 1] = fs
        return fs
    end
    local pTitle = PLine("GameFontNormalLarge", GOLD)
    local pName = PLine("GameFontHighlightLarge", nil, 14)
    local pClass = PLine("GameFontHighlight", W.TEXT_DIM)
    local pGuild = PLine("GameFontHighlightSmall", W.TEXT_DIM, 4)
    local pReached = PLine("GameFontHighlight", nil, 18)
    local pPlayed = PLine("GameFontHighlight", nil)
    local pDays = PLine("GameFontHighlightSmall", W.TEXT_DIM, 4)
    local pRules = PLine("GameFontHighlightSmall", W.TEXT_DIM, 14)
    local pDate = PLine("GameFontHighlightSmall", W.TEXT_DIM, 4)
    local pYou = PLine("GameFontNormal", GOLD, 14)
    pTitle:SetText(L.HALL_TITLE:upper())

    local function FillDuels(w)
        pTitle:SetText(L.DUELS_TITLE)
        pName:SetText(w.name or L.UNKNOWN)
        pClass:SetText(L.DUELS_WINS:format(w.wins))
        pGuild:SetText("")
        local lines = {}
        for i = 1, math.min(5, #w.victims) do
            local d = w.victims[i]
            lines[#lines + 1] = L.DUELS_VICTIM:format(d.loser or "?", d.loserLevel or 0, date("%d/%m/%Y", d.at or 0))
        end
        pReached:SetText(table.concat(lines, "\n"))
        pPlayed:SetText(""); pDays:SetText(""); pRules:SetText(""); pDate:SetText(""); pYou:SetText("")
    end

    local function FillPlaque(e)
        pName:SetText(ns.ClassColored(e.name or L.UNKNOWN, e.class))
        pClass:SetText(L.LEVEL_CLASS:format(e.level or 0, ns.ClassName(e.class)))
        pGuild:SetText(e.guild and L.HALL_GUILD:format(e.guild) or "")
        pTitle:SetText(e.official and ns:UndyingTitle(e):upper() or L.HALL_TITLE:upper())
        local mode = e.official and (e.selfFound and (L.HALL_OFFICIAL .. "  -  " .. L.HALL_SELF_FOUND) or L.HALL_OFFICIAL) or nil
        pReached:SetText(L.HALL_REACHED:format(e.level or 0) .. (mode and ("\n" .. mode) or ""))
        pPlayed:SetText(e.played and L.HALL_PLAYED:format(SecondsToTime(e.played, true)) or "")
        pDays:SetText(e.runSeconds and L.HALL_DAYS:format(SecondsToTime(e.runSeconds, true)) or "")
        local rules = e.rules ~= nil and e.rules ~= "" and ((e.violations or 0) > 0 and L.HALL_RULES_BROKEN or L.HALL_RULES_CLEAN) or ""
        if e.late then rules = (rules ~= "" and (rules .. "  -  ") or "") .. L.HALL_LATE end
        pRules:SetText(rules)
        pDate:SetText(e.at and date("%d/%m/%Y", e.at) or "")
        pYou:SetText(e.own and L.HALL_YOU or "")
    end

    local empty = W.Text(area, "GameFontHighlight", W.TEXT_DIM)
    empty:SetPoint("CENTER")
    empty:SetJustifyH("CENTER")
    empty:SetWidth(360)
    empty:SetWordWrap(true)
    empty:SetText(L.GRAVE_EMPTY)

    Render = function()
        fallenChip:Refresh()
        undyingChip:Refresh()
        duelsChip:Refresh()
        local duels = mode == "duels"
        local hall = mode == "undying" or duels
        entries = duels and ns:DuelRanking() or (mode == "undying" and ns:UndyingList()) or ns:FallenRuns()
        offset = math.max(0, math.min(offset, #entries - rowsCount))
        local found = false
        for _, e in ipairs(entries) do
            -- duel rankings are rebuilt on each render: match them by winner name
            if e == selected or (duels and selected and selected.name == e.name) then
                selected = e; found = true
            end
        end
        if not found then selected = entries[1] end

        for i = 1, rowsCount do
            local row, e = rows[i], entries[offset + i]
            if e then
                row.entry = e
                row.name:SetText(ns.ClassColored(e.name or L.UNKNOWN, e.class))
                if duels then
                    row.info:SetText(L.DUELS_ROW:format(e.wins, date("%d/%m/%Y", e.last or 0)))
                elseif hall then
                    row.info:SetText(L.HALL_ROW:format(e.level or 0, e.at and date("%d/%m/%Y", e.at) or "?"))
                else
                    local fate = e.status == "abandoned" and L.GRAVE_ROW_ABANDONED or L.GRAVE_ROW_FELL
                    row.info:SetText(fate:format(e.level or 0, e.endedAt and date("%d/%m/%Y", e.endedAt) or "?"))
                end
                row.del:SetShown(not hall)
                row.sel:SetShown(e == selected)
                row:Show()
            else
                row.entry = nil
                row:Hide()
            end
        end

        local has = selected ~= nil
        card:SetShown(has and not hall)
        shareBtn:SetShown(has and not hall)
        plaque:SetShown(has and hall)
        empty:SetText(duels and L.DUELS_EMPTY or (hall and L.HALL_EMPTY) or L.GRAVE_EMPTY)
        empty:SetShown(not has)
        if has then
            if duels then FillDuels(selected)
            elseif hall then FillPlaque(selected)
            else card:SetEntry(selected) end
        end
    end

    return Render
end)
