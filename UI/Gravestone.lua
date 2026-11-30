local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- The gravestone card: an engraved headstone for a finished run.
-- Used in the Graveyard tab and in the full-screen "share" view.
------------------------------------------------------------------------------
local STONE = "Interface\\AddOns\\" .. ADDON .. "\\Media\\gravestone"
local ENGRAVE = "Fonts\\MORPHEUS.TTF"   -- carved-looking serif shipped with the game
local BODY = "Fonts\\FRIZQT__.TTF"
local INK = { 0.13, 0.13, 0.14 }
local CARD_W, CARD_H = 300, 375

local RACES = {
    Human = "Human", Orc = "Orc", Dwarf = "Dwarf", NightElf = "Night Elf", Scourge = "Undead",
    Tauren = "Tauren", Gnome = "Gnome", Troll = "Troll",
}
local function RaceName(raceFile)
    if not raceFile then return "" end
    return RACES[raceFile] or raceFile:gsub("(%l)(%u)", "%1 %2")
end

local ENV = { Falling = "a fall", Drowning = "drowning", Lava = "lava", Fire = "fire",
    Fatigue = "exhaustion", Slime = "slime" }

local function Engraved(parent, font, size, width)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(font, size, "")
    fs:SetTextColor(unpack(INK))
    fs:SetShadowColor(1, 1, 1, 0.35)
    fs:SetShadowOffset(1, -1)
    fs:SetJustifyH("CENTER")
    fs:SetWidth(width or 240)
    fs:SetWordWrap(true)
    return fs
end

local function FormatDate(t)
    return t and date("%d %b %Y", t) or "?"
end

function ns:CreateGravestone(parent)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(CARD_W, CARD_H)

    local stone = card:CreateTexture(nil, "ARTWORK")
    stone:SetAllPoints()
    stone:SetTexture(STONE)
    stone:SetVertexColor(1, 1, 1) -- the darker stone grey is baked into the texture

    local shadow = card:CreateTexture(nil, "BACKGROUND")
    shadow:SetTexture(STONE)
    shadow:SetVertexColor(0, 0, 0, 0.55)
    shadow:SetPoint("TOPLEFT", 6, -6)
    shadow:SetPoint("BOTTOMRIGHT", 6, -6)

    local skull = card:CreateTexture(nil, "OVERLAY")
    skull:SetSize(26, 26)
    skull:SetPoint("TOP", 0, -52)
    skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    skull:SetDesaturated(true)
    skull:SetVertexColor(0.25, 0.25, 0.27)

    local hereLies = Engraved(card, ENGRAVE, 13)
    hereLies:SetPoint("TOP", 0, -86)
    hereLies:SetText(L.GRAVE_HERE_LIES)

    local name = Engraved(card, ENGRAVE, 26)
    name:SetPoint("TOP", hereLies, "BOTTOM", 0, -4)

    local who = Engraved(card, BODY, 11)
    who:SetPoint("TOP", name, "BOTTOM", 0, -6)

    local dates = Engraved(card, BODY, 10)
    dates:SetPoint("TOP", who, "BOTTOM", 0, -6)

    local lasted = Engraved(card, BODY, 10)
    lasted:SetPoint("TOP", dates, "BOTTOM", 0, -3)

    local rule = card:CreateTexture(nil, "OVERLAY")
    rule:SetTexture(Skin.WHITE)
    rule:SetVertexColor(0.2, 0.2, 0.22, 0.6)
    rule:SetSize(150, 1)
    rule:SetPoint("TOP", lasted, "BOTTOM", 0, -12)

    local fate = Engraved(card, ENGRAVE, 15)
    fate:SetPoint("TOP", rule, "BOTTOM", 0, -10)

    local where = Engraved(card, BODY, 10)
    where:SetPoint("TOP", fate, "BOTTOM", 0, -3)

    local epitaph = Engraved(card, ENGRAVE, 15, 220)
    epitaph:SetPoint("TOP", where, "BOTTOM", 0, -16)

    local respects = Engraved(card, BODY, 9)
    respects:SetPoint("BOTTOM", 0, 40)

    local mark = Engraved(card, ENGRAVE, 9)
    mark:SetPoint("BOTTOM", 0, 22)
    mark:SetText("EPITAPH")
    mark:SetAlpha(0.6)

    function card:SetEntry(e)
        if not e then return end
        name:SetText(e.name or L.UNKNOWN)
        local parts = { L.GRAVE_LEVEL:format(e.level or 0) }
        if e.race then parts[#parts + 1] = RaceName(e.race) end
        if e.class then parts[#parts + 1] = ns.ClassName(e.class) end
        who:SetText(table.concat(parts, " "))
        dates:SetText(FormatDate(e.startedAt) .. "  -  " .. FormatDate(e.endedAt))
        if e.startedAt and e.endedAt then
            local secs = e.endedAt - e.startedAt
            if secs < 60 then
                lasted:SetText(L.GRAVE_SURVIVED_SHORT)
            else
                lasted:SetText(L.GRAVE_SURVIVED:format(SecondsToTime(secs, true)))
            end
        else
            lasted:SetText("")
        end

        local d = e.death
        if e.status == "abandoned" then
            fate:SetText(L.GRAVE_ABANDONED)
            where:SetText("")
        elseif d and d.killer then
            if d.environmental then
                fate:SetText(L.GRAVE_DIED_OF:format(ENV[d.killer] or d.killer:lower()))
            else
                fate:SetText(L.GRAVE_SLAIN_BY:format(d.killer))
            end
            where:SetText(d.zone and L.GRAVE_IN:format(d.subzone and d.subzone ~= d.zone and (d.subzone .. ", " .. d.zone) or d.zone) or "")
        else
            fate:SetText(L.GRAVE_FELL)
            where:SetText(d and d.zone and L.GRAVE_IN:format(d.zone) or "")
        end

        epitaph:SetText(e.epitaph and ("\"" .. e.epitaph .. "\"") or "")
        local n = e.respects or 0
        if n == 1 then
            respects:SetText(L.GRAVE_RESPECTS_ONE)
        elseif n > 1 then
            respects:SetText(L.GRAVE_RESPECTS:format(n))
        else
            respects:SetText("")
        end
    end

    return card
end

------------------------------------------------------------------------------
-- Full-screen view, made for screenshots.
------------------------------------------------------------------------------
local share

function ns:ShowGravestoneFullscreen(entry)
    if not share then
        share = CreateFrame("Button", "EpitaphGravestoneView", UIParent)
        share:SetAllPoints(UIParent)
        share:SetFrameStrata("FULLSCREEN_DIALOG")
        share:Hide()
        tinsert(UISpecialFrames, "EpitaphGravestoneView")

        local dim = share:CreateTexture(nil, "BACKGROUND")
        dim:SetAllPoints()
        dim:SetColorTexture(0, 0, 0, 0.88)

        share.card = ns:CreateGravestone(share)
        share.card:SetScale(1.6)
        share.card:SetPoint("CENTER", 0, 20 / 1.6)

        local hint = W.Text(share, "GameFontDisable")
        hint:SetPoint("BOTTOM", 0, 40)
        hint:SetJustifyH("CENTER")
        hint:SetText(L.GRAVE_SHARE_HINT)

        share:SetScript("OnClick", function() share:Hide() end)
    end
    share.card:SetEntry(entry)
    share:Show()
end
