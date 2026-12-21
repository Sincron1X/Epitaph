local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

local GREEN = { 0.40, 0.85, 0.45 }
local RED   = { 0.90, 0.25, 0.25 }
local GOLD  = { 1.00, 0.82, 0.00 }

ns:RegisterPage("run", L.TAB_RUN, 1, function(f)
    -- Character portrait (3D, live)
    local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
    box:SetSize(128, 128)
    box:SetPoint("TOPLEFT", 0, -4)
    Skin:Panel(box)

    local model = CreateFrame("PlayerModel", nil, box)
    model:SetPoint("TOPLEFT", 1, -1)
    model:SetPoint("BOTTOMRIGHT", -1, 1)

    local tag = W.Text(f, "GameFontNormalSmall")
    tag:SetPoint("TOPLEFT", box, "TOPRIGHT", 20, -4)
    tag:SetText("HARDCORE")
    Skin:Track(function() tag:SetTextColor(Skin:Accent()) end)

    local status = W.Text(f, "GameFontNormalHuge")
    status:SetPoint("TOPLEFT", tag, "BOTTOMLEFT", 0, -6)

    local line1 = W.Text(f, "GameFontHighlight")
    line1:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -12)
    local line2 = W.Text(f, "GameFontHighlight", W.TEXT_DIM)
    line2:SetPoint("TOPLEFT", line1, "BOTTOMLEFT", 0, -6)
    local line3 = W.Text(f, "GameFontHighlight", W.TEXT_DIM)
    line3:SetPoint("TOPLEFT", line2, "BOTTOMLEFT", 0, -6)
    line3:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    line3:SetWordWrap(true)

    local startBtn = W.Button(f, L.BTN_START, 200, 30, true)
    startBtn:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -14)
    startBtn:SetScript("OnClick", function() ns:StartRun() end)

    local abandonBtn = W.Button(f, L.BTN_ABANDON, 160, 26)
    abandonBtn:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -14)
    abandonBtn:SetScript("OnClick", function()
        W.Confirm(L.CONFIRM_ABANDON, function() ns:AbandonRun() end)
    end)

    local function SectionTitle(text, y)
        local t = W.Text(f, "GameFontNormalSmall")
        t:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, y)
        t:SetText(text)
        Skin:Track(function() t:SetTextColor(Skin:Accent()) end)
        return t
    end

    -- Rules ------------------------------------------------------------------
    local rulesTitle = SectionTitle(L.RULES_LABEL, -60)
    local rulesHint = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    rulesHint:SetPoint("LEFT", rulesTitle, "RIGHT", 10, 0)
    local chips = {}
    local prevChip
    for _, rule in ipairs(ns.RULES) do
        local key = rule.key
        local chip = W.Chip(f, L[rule.label], function() return ns:HasRule(key) end,
            function(v) ns:SetRule(key, v) end, 128)
        if prevChip then chip:SetPoint("LEFT", prevChip, "RIGHT", 6, 0)
        else chip:SetPoint("TOPLEFT", rulesTitle, "BOTTOMLEFT", 0, -6) end
        prevChip = chip
        chips[#chips + 1] = chip
    end
    local rulesState = W.Text(f, "GameFontHighlightSmall")
    rulesState:SetPoint("LEFT", prevChip, "RIGHT", 12, 0)

    local function RefreshRules(run)
        local official = run ~= nil and ns:IsOfficial(run)
        if official then
            -- Self-Found replaces Epitaph's run rules: the game enforces them.
            rulesTitle:Show(); rulesHint:Hide(); rulesState:Show()
            rulesTitle:SetText(L.RULESET_LABEL)
            for _, c in ipairs(chips) do c:Hide() end
            rulesState:ClearAllPoints()
            rulesState:SetPoint("TOPLEFT", rulesTitle, "BOTTOMLEFT", 0, -10)
            local sf = ns:IsSelfFound()
            if sf then
                rulesState:SetText(L.RULESET_SELF_FOUND); rulesState:SetTextColor(unpack(GOLD))
            else
                rulesState:SetText(L.RULESET_HARDCORE); rulesState:SetTextColor(unpack(GREEN))
            end
            return
        end
        rulesTitle:SetText(L.RULES_LABEL)
        rulesState:ClearAllPoints()
        rulesState:SetPoint("LEFT", prevChip, "RIGHT", 12, 0)
        local show = run ~= nil
        rulesTitle:SetShown(show); rulesHint:SetShown(show); rulesState:SetShown(show)
        local editable = ns:CanEditRules()
        for _, c in ipairs(chips) do
            c:SetShown(show)
            c:SetEnabled(editable)
            c.Refresh()
        end
        if not show then return end
        rulesHint:SetText(editable and L.RULES_HINT or L.RULES_LOCKED)
        local state = ns:RulesState(run)
        if state == "clean" then
            rulesState:SetText(L.RULES_CLEAN); rulesState:SetTextColor(unpack(GREEN))
        elseif state == "broken" then
            rulesState:SetText(L.RULES_BROKEN:format(run.violations or 0)); rulesState:SetTextColor(unpack(RED))
        else
            rulesState:SetText(L.RULES_NONE); rulesState:SetTextColor(unpack(W.TEXT_DIM))
        end
    end

    -- Epitaph ---------------------------------------------------------------
    local epTitle = SectionTitle(L.EPITAPH_LABEL, -118)
    epTitle:SetText(L.EPITAPH_LABEL)
    Skin:Track(function() epTitle:SetTextColor(Skin:Accent()) end)

    local epHint = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    epHint:SetPoint("LEFT", epTitle, "RIGHT", 10, 0)
    epHint:SetText(L.EPITAPH_HINT)

    local epBox = W.EditBox(f, 440, ns.EPITAPH_MAX, L.EPITAPH_PLACEHOLDER)
    epBox:SetPoint("TOPLEFT", epTitle, "BOTTOMLEFT", 0, -8)
    local epSave = W.Button(f, L.BTN_SAVE, 100, 26)
    epSave:SetPoint("LEFT", epBox, "RIGHT", 8, 0)
    local function SaveEpitaph()
        local text = epBox:GetText()
        local run = ns:GetRun()
        local final = run and run.status ~= "alive"
        local function Do()
            if ns:SetEpitaph(text) then epBox:ClearFocus() end
        end
        if final and ns:CleanEpitaph(text) then
            W.Confirm(L.CONFIRM_EPITAPH_FINAL, Do) -- after death it cannot be changed
        else
            Do()
        end
    end
    epSave:SetScript("OnClick", SaveEpitaph)
    epBox:SetScript("OnEnterPressed", SaveEpitaph)

    local epText = W.Text(f, "GameFontHighlightLarge")
    epText:SetPoint("TOPLEFT", epTitle, "BOTTOMLEFT", 0, -10)
    epText:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    epText:SetWordWrap(true)
    epText:SetTextColor(0.85, 0.7, 0.42)

    local function RefreshEpitaph(run)
        local show = run ~= nil
        epTitle:SetShown(show)
        if not show then
            epHint:Hide(); epBox:Hide(); epSave:Hide(); epText:Hide()
            return
        end
        local editable = ns:CanEditEpitaph()
        epBox:SetShown(editable)
        epSave:SetShown(editable)
        epText:SetShown(not editable)
        epHint:SetShown(editable)
        if editable then
            epHint:SetText(run.status == "alive" and L.EPITAPH_HINT or L.EPITAPH_HINT_DEAD)
            if not epBox:HasFocus() then epBox:SetText(run.epitaph or ""); epBox.Paint() end
        else
            epText:SetText(run.epitaph and L.EPITAPH_QUOTE:format(run.epitaph) or L.EPITAPH_NONE)
        end
    end

    -- Timeline ---------------------------------------------------------------
    local tlTitle = SectionTitle(L.TIMELINE_LABEL, -178)
    local tlInfo = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    tlInfo:SetPoint("LEFT", tlTitle, "RIGHT", 10, 0)

    local graph = CreateFrame("Frame", nil, f, "BackdropTemplate")
    graph:SetPoint("TOPLEFT", tlTitle, "BOTTOMLEFT", 0, -6)
    graph:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    graph:SetHeight(92)
    Skin:Panel(graph)

    local plot = CreateFrame("Frame", nil, graph)
    plot:SetPoint("TOPLEFT", 26, -8)
    plot:SetPoint("BOTTOMRIGHT", -10, 16)

    local yTop = W.Text(graph, "GameFontDisableSmall"); yTop:SetPoint("TOPRIGHT", plot, "TOPLEFT", -4, 4); yTop:SetText("60")
    local yBot = W.Text(graph, "GameFontDisableSmall"); yBot:SetPoint("BOTTOMRIGHT", plot, "BOTTOMLEFT", -4, -4); yBot:SetText("1")
    local xEnd = W.Text(graph, "GameFontDisableSmall"); xEnd:SetPoint("TOPRIGHT", plot, "BOTTOMRIGHT", 0, -2)
    local tlEmpty = W.Text(graph, "GameFontHighlightSmall", W.TEXT_DIM)
    tlEmpty:SetPoint("CENTER")
    tlEmpty:SetText(L.TIMELINE_EMPTY)

    local lines, dots = {}, {}
    local function Line(i)
        local l = lines[i]
        if not l then l = plot:CreateLine(nil, "ARTWORK"); l:SetThickness(2); lines[i] = l end
        return l
    end
    local function Dot(i)
        local d = dots[i]
        if not d then
            d = plot:CreateTexture(nil, "OVERLAY")
            d:SetTexture(Skin.WHITE)
            d:SetSize(5, 5)
            dots[i] = d
        end
        return d
    end

    -- Points of a run: { {t, level}, ... } relative to its start.
    local function Series(levels, startedAt, finalLevel, finalTime)
        local pts = {}
        for lvl, t in pairs(levels or {}) do pts[#pts + 1] = { t - (startedAt or t), lvl } end
        table.sort(pts, function(a, b) return a[2] < b[2] end)
        if finalLevel and finalTime and #pts > 0 then
            pts[#pts + 1] = { math.max(finalTime - (startedAt or finalTime), pts[#pts][1]), finalLevel }
        end
        return pts
    end

    local function DrawTimeline(run)
        for _, l in ipairs(lines) do l:Hide() end
        for _, d in ipairs(dots) do d:Hide() end
        if not run or not run.levels then
            tlEmpty:Show(); tlInfo:SetText(""); xEnd:SetText("")
            return
        end
        tlEmpty:Hide()
        local now = run.status == "alive" and time() or (run.endedAt or time())
        local level = run.status == "alive" and UnitLevel("player") or (run.endedLevel or 1)
        local mine = Series(run.levels, run.startedAt, level, now)
        local best = ns:BestOtherRun(run.guid)
        local other = best and Series(best.levels, best.startedAt, best.level, best.endedAt) or {}

        local maxT = 3600
        for _, p in ipairs(mine) do maxT = math.max(maxT, p[1]) end
        for _, p in ipairs(other) do maxT = math.max(maxT, p[1]) end
        local w, h = plot:GetWidth() or 600, plot:GetHeight() or 60
        local function XY(p) return (p[1] / maxT) * w, ((p[2] - 1) / 59) * h end

        local n = 0
        local function Draw(pts, r, g, b, a)
            for i = 2, #pts do
                n = n + 1
                local l = Line(n)
                local x1, y1 = XY(pts[i - 1])
                local x2, y2 = XY(pts[i])
                l:SetStartPoint("BOTTOMLEFT", plot, x1, y1)
                l:SetEndPoint("BOTTOMLEFT", plot, x2, y2)
                l:SetColorTexture(r, g, b, a)
                l:Show()
            end
        end
        Draw(other, 0.6, 0.6, 0.62, 0.45)
        local ar, ag, ab = Skin:Accent()
        Draw(mine, ar, ag, ab, 1)

        local d = 0
        for _, p in ipairs(mine) do
            if p[2] % 10 == 0 then
                d = d + 1
                local dot = Dot(d)
                local x, y = XY(p)
                dot:ClearAllPoints()
                dot:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
                dot:SetVertexColor(1, 0.82, 0.2)
                dot:Show()
            end
        end

        xEnd:SetText(SecondsToTime(maxT, true))
        local info = L.TIMELINE_INFO:format(level, SecondsToTime(now - (run.startedAt or now), true))
        if best then info = info .. "  ·  " .. L.TIMELINE_BEST:format(best.level or 0, best.name or "?") end
        tlInfo:SetText(info)
    end

    local hint = W.Text(f, "GameFontHighlightSmall", W.TEXT_DIM)
    hint:SetPoint("BOTTOMLEFT", 0, 0)
    hint:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    hint:SetWordWrap(true)
    hint:SetText(L.RUN_FOOTER)

    local function Refresh()
        local run = ns:GetRun()
        RefreshEpitaph(run)
        RefreshRules(run)
        DrawTimeline(run)
        line3:SetText("")
        startBtn:Hide()
        abandonBtn:Hide()

        if not run then
            status:SetText(L.STATUS_NONE)
            status:SetTextColor(unpack(W.TEXT_DIM))
            line1:SetText(L.RUN_HINT)
            line2:SetText("")
            startBtn:Show()
        elseif run.status == "alive" then
            local undying = run.undyingAt ~= nil
            status:SetText(undying and L.STATUS_UNDYING or L.STATUS_ALIVE)
            status:SetTextColor(unpack(undying and GOLD or GREEN))
            line1:SetText(L.ALIVE_FOR:format(SecondsToTime(time() - run.startedAt)))
            line2:SetText(L.STARTED_AT:format(run.startedLevel or 1, date("%d/%m/%Y", run.startedAt)))
            if undying then
                local t = run.undyingPlayed or (run.undyingAt - (run.startedAt or run.undyingAt))
                line3:SetText(L.UNDYING_SINCE:format(date("%d/%m/%Y", run.undyingAt), SecondsToTime(t, true)))
            elseif run.official then
                line3:SetText(L.OFFICIAL_RUN)
            elseif run.late then
                line3:SetText(L.LATE_START)
            end
            abandonBtn:SetShown(not run.official) -- one life is the game's rule there
        else
            local dead = run.status == "dead"
            status:SetText(dead and L.STATUS_DEAD or L.STATUS_ABANDONED)
            status:SetTextColor(unpack(dead and RED or W.TEXT_DIM))
            local lasted = (run.endedAt or time()) - (run.startedAt or time())
            line1:SetText(L.LASTED:format(SecondsToTime(lasted)))
            line2:SetText(L.DIED_ON:format(run.endedLevel or 0, date("%d/%m/%Y", run.endedAt or time())))
            local rec = run.deathId and ns:GetDeath(run.deathId)
            if rec then
                local parts = {}
                if rec.killer then parts[#parts + 1] = L.KILLED_BY:format(rec.killer) end
                if rec.zone then parts[#parts + 1] = rec.zone end
                if rec.lastWords then parts[#parts + 1] = L.LAST_WORDS:format(rec.lastWords) end -- epitaph has its own section
                line3:SetText(table.concat(parts, "  -  "))
            end
        end
    end

    local ticker
    f:SetScript("OnShow", function()
        pcall(function()
            model:SetUnit("player")
            model:SetPortraitZoom(0.65)
        end)
        Refresh()
        if ticker then ticker:Cancel() end
        ticker = C_Timer.NewTicker(1, Refresh)
    end)
    f:SetScript("OnHide", function()
        if ticker then ticker:Cancel(); ticker = nil end
    end)

    return Refresh
end)
