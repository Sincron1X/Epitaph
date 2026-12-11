local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- Small on-screen badge while a run is alive:
--   HARDCORE  Lvl 23 · 12h 34m
--   Clean run · 5 guildmates alive
-- Shift-drag to move, click to open Epitaph. Can be turned off in Settings.
------------------------------------------------------------------------------
-- Default: under the minimap, out of the way. Movable together with the banner.
local DEFAULT_POS = { point = "TOPRIGHT", relPoint = "TOPRIGHT", x = -20, y = -275 }
local unlocked = false

local badge = CreateFrame("Button", "EpitaphBadge", UIParent, "BackdropTemplate")
badge:SetSize(210, 40)
badge:SetFrameStrata("MEDIUM")
badge:SetClampedToScreen(true)
badge:SetMovable(true)
badge:RegisterForDrag("LeftButton")
badge:Hide()

local bar = badge:CreateTexture(nil, "ARTWORK")
bar:SetTexture(Skin.WHITE)
bar:SetPoint("TOPLEFT", 1, -1)
bar:SetPoint("BOTTOMLEFT", 1, 1)
bar:SetWidth(3)

local tag = W.Text(badge, "GameFontNormalSmall")
tag:SetPoint("TOPLEFT", 10, -6)
tag:SetText("HARDCORE")

local main = W.Text(badge, "GameFontHighlightSmall")
main:SetPoint("LEFT", tag, "RIGHT", 6, 0)

local sub = W.Text(badge, "GameFontDisableSmall")
sub:SetPoint("TOPLEFT", tag, "BOTTOMLEFT", 0, -4)

local styled = false
local function Style()
    if styled then return end
    styled = true
    Skin:Panel(badge)
    Skin:Track(function()
        local r, g, b = Skin:Accent()
        if ns.IsUndying and ns:IsUndying() then r, g, b = 1, 0.82, 0 end -- gold once Undying
        bar:SetVertexColor(r, g, b)
        tag:SetTextColor(r, g, b)
    end)
end

local function ApplyPosition()
    local pos = ns.db.settings.badgePos or DEFAULT_POS
    badge:ClearAllPoints()
    badge:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

local function GuildAlive()
    if not (IsInGuild() and ns.GuildRoster) then return 0 end
    local list = ns:GuildRoster()
    local n = 0
    for _, e in ipairs(list) do
        if e.status == "alive" and e.name ~= ns.PlayerName() then n = n + 1 end
    end
    return n
end

local function Update()
    local run = ns:GetRun()
    if unlocked then
        -- Placement preview: always visible, green border, sample text if needed.
        Style()
        badge:SetBackdropBorderColor(0.25, 0.85, 0.25, 1)
        if not (run and run.status == "alive") then
            main:SetText(L.BADGE_MAIN:format(UnitLevel("player"), "12 Hr 34 Min"))
            sub:SetText("|cff40ff40" .. L.BADGE_DRAG .. "|r")
            badge:SetWidth(210)
            badge:Show()
            return
        end
    end
    if not unlocked and not (ns.db.settings.badge and run and run.status == "alive") then
        badge:Hide()
        return
    end
    Style()
    local undying = ns:IsUndying(run)
    tag:SetText(undying and L.BADGE_UNDYING or "HARDCORE")
    if undying then
        tag:SetTextColor(1, 0.82, 0)
        bar:SetVertexColor(1, 0.82, 0)
    else
        local r, g, b = Skin:Accent()
        tag:SetTextColor(r, g, b)
        bar:SetVertexColor(r, g, b)
    end
    main:SetText(L.BADGE_MAIN:format(UnitLevel("player"), SecondsToTime(time() - (run.startedAt or time()), true)))
    local parts = {}
    local state = ns:RulesState(run)
    if state == "clean" then parts[#parts + 1] = L.BADGE_CLEAN
    elseif state == "broken" then parts[#parts + 1] = L.BADGE_BROKEN end
    local alive = GuildAlive()
    if alive > 0 then parts[#parts + 1] = L.BADGE_GUILD:format(alive) end
    sub:SetText(unlocked and ("|cff40ff40" .. L.BADGE_DRAG .. "|r")
        or (#parts > 0 and table.concat(parts, "  ·  ") or L.BADGE_ONE_LIFE))
    local w = math.max(main:GetStringWidth() or 0, 0) + (tag:GetStringWidth() or 60) + 26
    badge:SetWidth(math.max(170, w, (sub:GetStringWidth() or 0) + 22))
    badge:Show()
end
ns.UpdateBadge = Update

badge:SetScript("OnDragStart", function(self) if unlocked or IsShiftKeyDown() then self:StartMoving() end end)
badge:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint(1)
    ns.db.settings.badgePos = { point = point, relPoint = relPoint, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
    ApplyPosition()
end)
badge:SetScript("OnClick", function() if not unlocked then ns:ToggleMain("run") end end)
badge:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText("Epitaph")
    GameTooltip:AddLine(L.BADGE_TT, 1, 1, 1, true)
    GameTooltip:Show()
end)
badge:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Unlocked together with the death banner (/ep move, Settings > Move banner & badge).
local savedBorder
function ns:SetBadgeUnlocked(v)
    v = v and true or false
    if v == unlocked then return end
    Style()
    if v then
        savedBorder = { badge:GetBackdropBorderColor() } -- EUI or flat border, restored on lock
    elseif savedBorder and savedBorder[1] then
        badge:SetBackdropBorderColor(unpack(savedBorder))
    end
    unlocked = v
    Update()
end

function ns:ResetBadgePosition()
    self.db.settings.badgePos = nil
    ApplyPosition()
end

ns:On("PLAYER_LOGIN", function()
    ApplyPosition()
    Update()
    C_Timer.NewTicker(1, Update)
end)
for _, msg in ipairs({ "RUN_CHANGED", "GUILD_UPDATED", "SETTINGS_CHANGED" }) do
    ns:Listen(msg, function() if ns.db then Update() end end)
end
