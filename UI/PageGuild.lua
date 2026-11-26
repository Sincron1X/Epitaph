local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

local ROW_H = 26
local ROWS = 14
local HEADER_H = 22

local COLS = {
    { key = "name",   label = "COL_CHAR",   x = 10,  w = 140 },
    { key = "status", label = "COL_STATUS", x = 154, w = 90 },
    { key = "level",  label = "COL_LVL",    x = 248, w = 34 },
    { key = "rules",  label = "COL_RULES",  x = 286, w = 110 },
    { key = "time",   label = "COL_TIME",   x = 400, w = 140 },
    { key = "seen",   label = "COL_SEEN",   x = 544, w = 130 },
}

local GREEN = { 0.40, 0.85, 0.45 }
local RED   = { 0.90, 0.25, 0.25 }

ns:RegisterPage("guild", L.TAB_GUILD, 4, function(f)
    local offset, data, guildName = 0, {}, nil
    local Render

    local title = W.Text(f, "GameFontNormal")
    title:SetPoint("TOPLEFT", 0, -2)
    Skin:Track(function() title:SetTextColor(Skin:Accent()) end)

    local count = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    count:SetPoint("TOPRIGHT", 0, -4)
    count:SetJustifyH("RIGHT")

    local list = CreateFrame("Frame", nil, f, "BackdropTemplate")
    list:SetPoint("TOPLEFT", 0, -26)
    list:SetPoint("BOTTOMRIGHT", 0, 22)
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
    empty:SetWidth(520)
    empty:SetWordWrap(true)

    local footer = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    footer:SetPoint("BOTTOMLEFT", 0, 0)
    footer:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    footer:SetText(L.GUILD_FOOTER)

    local rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, list)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 1, -(HEADER_H + 1 + (i - 1) * ROW_H))
        row:SetPoint("TOPRIGHT", -1, -(HEADER_H + 1 + (i - 1) * ROW_H))
        local stripe = row:CreateTexture(nil, "BACKGROUND")
        stripe:SetAllPoints()
        stripe:SetTexture(Skin.WHITE)
        stripe:SetVertexColor(1, 1, 1, (i % 2 == 0) and 0.025 or 0)
        row.cells = {}
        for _, col in ipairs(COLS) do
            local c = W.Cell(row, col.w)
            c:SetPoint("LEFT", col.x - 1, 0)
            row.cells[col.key] = c
        end
        rows[i] = row
    end

    local function FillRow(row, e)
        local c = row.cells
        local name = ns.ClassColored(e.name, e.class)
        if e.name == ns.PlayerName() then name = name .. " |cff888888(" .. L.YOU .. ")|r" end
        c.name:SetText(name)
        if e.status == "alive" then
            c.status:SetText(L.STATUS_ALIVE); c.status:SetTextColor(unpack(GREEN))
        elseif e.status == "dead" then
            c.status:SetText(L.STATUS_DEAD); c.status:SetTextColor(unpack(RED))
        else
            c.status:SetText(L.STATUS_ABANDONED); c.status:SetTextColor(unpack(W.TEXT_DIM))
        end
        c.level:SetText(tostring(e.level or "?"))
        if not e.rules or e.rules == "" then
            c.rules:SetText("-"); c.rules:SetTextColor(unpack(W.TEXT_DIM))
        elseif (e.violations or 0) > 0 then
            c.rules:SetText(L.GUILD_RULES_BROKEN:format(e.rules)); c.rules:SetTextColor(unpack(RED))
        else
            c.rules:SetText(L.GUILD_RULES_CLEAN:format(e.rules)); c.rules:SetTextColor(unpack(GREEN))
        end
        local started = e.startedAt
        if started then
            local finish = (e.status == "alive") and time() or (e.endedAt or time())
            c.time:SetText(SecondsToTime(math.max(0, finish - started), true))
        else
            c.time:SetText("-")
        end
        c.seen:SetText(date("%d/%m %H:%M", e.seen or time()))
        c.seen:SetTextColor(unpack(W.TEXT_DIM))
        row:Show()
    end

    Render = function()
        data, guildName = ns:GuildRoster()
        title:SetText(guildName and ("<" .. guildName .. ">") or "")
        local alive = 0
        for _, e in ipairs(data) do if e.status == "alive" then alive = alive + 1 end end
        count:SetText(#data > 0 and L.GUILD_COUNT:format(alive, #data) or "")

        local maxOffset = math.max(0, #data - ROWS)
        offset = math.max(0, math.min(offset, maxOffset))
        for i = 1, ROWS do
            local e = data[offset + i]
            if e then FillRow(rows[i], e) else rows[i]:Hide() end
        end
        if not IsInGuild() then
            empty:SetText(L.GUILD_NOGUILD)
        else
            empty:SetText(L.GUILD_EMPTY)
        end
        empty:SetShown(#data == 0)
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * 3
        Render()
    end)

    return Render
end)
