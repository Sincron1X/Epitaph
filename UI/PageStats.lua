local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

local BARS = 12

ns:RegisterPage("stats", L.TAB_STATS, 5, function(f)
    local total = W.Text(f, "GameFontHighlight", W.TEXT_DIM)
    total:SetPoint("TOPLEFT", 0, -2)

    local function Column(titleText, anchorX)
        local col = CreateFrame("Frame", nil, f, "BackdropTemplate")
        col:SetPoint("TOPLEFT", anchorX, -26)
        col:SetPoint("BOTTOM", 0, 0)
        col:SetWidth(340)
        Skin:Panel(col)

        local title = W.Text(col, "GameFontNormal")
        title:SetPoint("TOPLEFT", 12, -10)
        title:SetText(titleText)
        Skin:Track(function() title:SetTextColor(Skin:Accent()) end)

        col.bars = {}
        for i = 1, BARS do
            local bar = W.Bar(col, 24)
            bar:SetPoint("TOPLEFT", 12, -(36 + (i - 1) * 30))
            bar:SetPoint("RIGHT", col, "RIGHT", -12, 0)
            col.bars[i] = bar
        end
        col.empty = W.Text(col, "GameFontHighlightSmall", W.TEXT_DIM)
        col.empty:SetPoint("TOPLEFT", 12, -40)
        col.empty:SetText(L.STATS_NONE)
        return col
    end

    local killers = Column(L.STATS_KILLERS, 0)
    local zones = Column(L.STATS_ZONES, 352)

    local function Fill(col, entries)
        local max = entries[1] and entries[1].count or 1
        for i = 1, BARS do
            local bar, e = col.bars[i], entries[i]
            if e then
                bar:SetMinMaxValues(0, max)
                bar:SetValue(e.count)
                bar.label:SetText(e.key)
                bar.value:SetText(tostring(e.count))
                bar:Show()
            else
                bar:Hide()
            end
        end
        col.empty:SetShown(#entries == 0)
    end

    local function Refresh()
        local s = ns:ComputeStats(BARS)
        total:SetText(L.STATS_HEADER:format(s.total))
        Fill(killers, s.killers)
        Fill(zones, s.zones)
    end
    return Refresh
end)
