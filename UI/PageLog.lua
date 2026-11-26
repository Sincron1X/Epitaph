local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

local ROW_H = 26
local ROWS = 15
local HEADER_H = 22

-- Column layout: key, label, x offset, width
local COLS = {
    { key = "date",   label = "COL_DATE",   x = 10,  w = 78 },
    { key = "name",   label = "COL_CHAR",   x = 92,  w = 128 },
    { key = "level",  label = "COL_LVL",    x = 224, w = 34 },
    { key = "killer", label = "COL_KILLER", x = 262, w = 170 },
    { key = "zone",   label = "COL_ZONE",   x = 436, w = 150 },
    { key = "status", label = "COL_STATUS", x = 590, w = 76 },
}

ns:RegisterPage("log", L.TAB_LOG, 2, function(f)
    local filter = "all"
    local offset = 0
    local data = {}
    local Render

    -- Filter tabs + counter
    local filterAll, filterMine
    local function SetFilter(v)
        filter = v
        offset = 0
        filterAll:SetSelected(v == "all")
        filterMine:SetSelected(v == "mine")
        Render()
    end
    filterAll = W.Tab(f, L.FILTER_ALL, function() SetFilter("all") end)
    filterAll:SetPoint("TOPLEFT", -6, 4)
    filterMine = W.Tab(f, L.FILTER_MINE, function() SetFilter("mine") end)
    filterMine:SetPoint("LEFT", filterAll, "RIGHT", 2, 0)
    filterAll:SetSelected(true)

    local count = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    count:SetPoint("TOPRIGHT", 0, -4)
    count:SetJustifyH("RIGHT")

    -- List panel
    local list = CreateFrame("Frame", nil, f, "BackdropTemplate")
    list:SetPoint("TOPLEFT", 0, -32)
    list:SetPoint("BOTTOMRIGHT", 0, 0)
    Skin:Panel(list)

    for _, col in ipairs(COLS) do
        local h = W.Cell(list, col.w, "GameFontNormalSmall", W.TEXT_DIM)
        h:SetPoint("TOPLEFT", col.x, -6)
        h:SetText(L[col.label])
    end
    local headerLine = W.Line(list)
    headerLine:SetPoint("TOPLEFT", 1, -HEADER_H)
    headerLine:SetPoint("TOPRIGHT", -1, -HEADER_H)

    local empty = W.Text(list, "GameFontHighlight", W.TEXT_DIM)
    empty:SetPoint("CENTER")
    empty:SetJustifyH("CENTER")
    empty:SetText(L.LOG_EMPTY)

    -- Scroll indicator
    local track = list:CreateTexture(nil, "ARTWORK")
    track:SetTexture(Skin.WHITE)
    track:SetVertexColor(1, 1, 1, 0.04)
    track:SetWidth(3)
    track:SetPoint("TOPRIGHT", -3, -(HEADER_H + 4))
    track:SetPoint("BOTTOMRIGHT", -3, 4)
    local thumb = list:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(Skin.WHITE)
    thumb:SetWidth(3)
    Skin:Track(function() local r, g, b = Skin:Accent(); thumb:SetVertexColor(r, g, b, 0.8) end)

    -- Rows
    local rows = {}
    local function RowTooltip(row)
        local rec = row.rec
        if not rec then return end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.ClassColored(rec.name or L.UNKNOWN, rec.class))
        GameTooltip:AddLine(L.LEVEL_CLASS:format(rec.level or 0, ns.ClassName(rec.class)), 1, 1, 1)
        if rec.killer then
            GameTooltip:AddLine(L.KILLED_BY:format(rec.killer), 1, 0.4, 0.4)
            if rec.spell then GameTooltip:AddLine(L.TT_SPELL:format(rec.spell), 0.8, 0.8, 0.8) end
        end
        local where = rec.zone
        if where and rec.subzone and rec.subzone ~= rec.zone then where = rec.subzone .. ", " .. where end
        if where then GameTooltip:AddLine(where, 0.8, 0.8, 0.8) end
        if rec.alive and rec.alive > 0 then GameTooltip:AddLine(L.TT_ALIVE:format(SecondsToTime(rec.alive)), 0.8, 0.8, 0.8) end
        if not rec.own then
            GameTooltip:AddLine(L.TT_WITNESSES:format(math.max(ns:WitnessCount(rec), rec.claimedWitnesses or 0)), 0.8, 0.8, 0.8)
        end
        if rec.relayed then GameTooltip:AddLine(L.TT_RELAYED:format(rec.via or "?"), 0.6, 0.6, 0.6) end
        local respects = ns.RespectCount(rec)
        if respects > 0 then GameTooltip:AddLine(L.TT_RESPECTS:format(respects), 0.85, 0.7, 0.42) end
        if rec.epitaph or rec.lastWords then GameTooltip:AddLine(" ") end
        if rec.epitaph then
            GameTooltip:AddLine(L.TT_EPITAPH, 0.85, 0.7, 0.42)
            GameTooltip:AddLine(L.EPITAPH_QUOTE:format(rec.epitaph), 0.85, 0.7, 0.42, true)
        end
        if rec.lastWords then
            GameTooltip:AddLine(L.TT_LASTWORDS, 0.65, 0.65, 0.65)
            GameTooltip:AddLine(L.LAST_WORDS:format(rec.lastWords), 0.65, 0.65, 0.65, true)
        end
        GameTooltip:Show()
    end

    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, list)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 1, -(HEADER_H + 1 + (i - 1) * ROW_H))
        row:SetPoint("TOPRIGHT", -10, -(HEADER_H + 1 + (i - 1) * ROW_H))

        local stripe = row:CreateTexture(nil, "BACKGROUND")
        stripe:SetAllPoints()
        stripe:SetTexture(Skin.WHITE)
        stripe:SetVertexColor(1, 1, 1, (i % 2 == 0) and 0.025 or 0)

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture(Skin.WHITE)
        Skin:Track(function() local r, g, b = Skin:Accent(); hl:SetVertexColor(r, g, b, 0.12) end)

        row.cells = {}
        for _, col in ipairs(COLS) do
            local c = W.Cell(row, col.w)
            c:SetPoint("LEFT", col.x - 1, 0)
            row.cells[col.key] = c
        end

        local del = W.GlyphButton(row, "x", 18)
        del:SetPoint("RIGHT", -2, 0)
        del:SetScript("OnClick", function()
            local rec = row.rec
            if not rec then return end
            W.Confirm(L.CONFIRM_DELETE, function() ns:DeleteDeath(rec.id) end)
        end)

        row:SetScript("OnEnter", RowTooltip)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rows[i] = row
    end

    local function Collect()
        wipe(data)
        local all = ns:SortedDeaths()
        for i = #all, 1, -1 do -- newest first
            local rec = all[i]
            if filter == "all" or rec.own then data[#data + 1] = rec end
        end
    end

    local function FillRow(row, rec)
        row.rec = rec
        local c = row.cells
        c.date:SetText(date("%d/%m %H:%M", rec.ts or time()))
        c.date:SetTextColor(unpack(W.TEXT_DIM))
        c.name:SetText(ns.ClassColored(rec.name or L.UNKNOWN, rec.class))
        c.level:SetText(tostring(rec.level or "?"))
        c.killer:SetText(rec.killer or "-")
        c.zone:SetText(rec.zone or "-")
        if rec.own then
            c.status:SetText(L.STATUS_OWN)
            c.status:SetTextColor(Skin:Accent())
        elseif ns:IsConfirmed(rec) then
            c.status:SetText(L.STATUS_CONFIRMED)
            c.status:SetTextColor(0.40, 0.85, 0.45)
        else
            c.status:SetText(L.STATUS_UNCONFIRMED)
            c.status:SetTextColor(unpack(W.TEXT_DIM))
        end
        row:Show()
    end

    Render = function()
        Collect()
        local maxOffset = math.max(0, #data - ROWS)
        offset = math.max(0, math.min(offset, maxOffset))
        for i = 1, ROWS do
            local rec = data[offset + i]
            if rec then FillRow(rows[i], rec) else rows[i].rec = nil; rows[i]:Hide() end
        end
        empty:SetShown(#data == 0)
        count:SetText(L.LOG_COUNT:format(#data))

        -- scroll thumb
        if #data > ROWS then
            local trackH = list:GetHeight() - HEADER_H - 8
            local h = math.max(20, trackH * ROWS / #data)
            local y = (trackH - h) * (offset / maxOffset)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", -3, -(HEADER_H + 4 + y))
            thumb:SetHeight(h)
            thumb:Show()
            track:Show()
        else
            thumb:Hide()
            track:Hide()
        end
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * 3
        Render()
    end)

    return Render
end)
