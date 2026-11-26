local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- Graveyard: my fallen (and abandoned) characters, each with its gravestone.
------------------------------------------------------------------------------
local ROW_H = 34
local LIST_W = 236

ns:RegisterPage("graveyard", L.TAB_GRAVEYARD, 3, function(f)
    local entries, selected, offset = {}, nil, 0
    local Render

    local list = CreateFrame("Frame", nil, f, "BackdropTemplate")
    list:SetPoint("TOPLEFT", 0, 0)
    list:SetPoint("BOTTOMLEFT", 0, 0)
    list:SetWidth(LIST_W)
    Skin:Panel(list)

    local title = W.Text(list, "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetText(L.GRAVE_TITLE)
    Skin:Track(function() title:SetTextColor(Skin:Accent()) end)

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
        del:SetScript("OnClick", function()
            local e = row.entry
            if not e then return end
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

    local empty = W.Text(area, "GameFontHighlight", W.TEXT_DIM)
    empty:SetPoint("CENTER")
    empty:SetJustifyH("CENTER")
    empty:SetWidth(360)
    empty:SetWordWrap(true)
    empty:SetText(L.GRAVE_EMPTY)

    Render = function()
        entries = ns:FallenRuns()
        offset = math.max(0, math.min(offset, #entries - rowsCount))
        local found = false
        for _, e in ipairs(entries) do if e == selected then found = true end end
        if not found then selected = entries[1] end

        for i = 1, rowsCount do
            local row, e = rows[i], entries[offset + i]
            if e then
                row.entry = e
                row.name:SetText(ns.ClassColored(e.name or L.UNKNOWN, e.class))
                local fate = e.status == "abandoned" and L.GRAVE_ROW_ABANDONED or L.GRAVE_ROW_FELL
                row.info:SetText(fate:format(e.level or 0, e.endedAt and date("%d/%m/%Y", e.endedAt) or "?"))
                row.sel:SetShown(e == selected)
                row:Show()
            else
                row.entry = nil
                row:Hide()
            end
        end

        local has = selected ~= nil
        card:SetShown(has)
        shareBtn:SetShown(has)
        empty:SetShown(not has)
        if has then card:SetEntry(selected) end
    end

    return Render
end)
