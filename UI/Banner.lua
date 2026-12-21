local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Death banner: one at a time, queued, fades in and out at the top of the screen.
-- Visual design is intentionally plain: this is the place to make it beautiful.
------------------------------------------------------------------------------
local HOLD_SECONDS = 5
local MAX_QUEUE = 5

-- Default position sits below the "Release Spirit" popup (StaticPopup1).
local DEFAULT_POS = { point = "TOP", relPoint = "TOP", x = 0, y = -320 }

local banner = CreateFrame("Frame", "EpitaphBanner", UIParent, "BackdropTemplate")
banner:SetSize(540, 78)
banner:SetPoint(DEFAULT_POS.point, UIParent, DEFAULT_POS.relPoint, DEFAULT_POS.x, DEFAULT_POS.y)
banner:SetFrameStrata("HIGH")
banner:SetMovable(true)
banner:SetClampedToScreen(true)
banner:RegisterForDrag("LeftButton")
banner:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
banner:SetBackdropColor(0.05, 0.04, 0.06, 0.88)
banner:SetBackdropBorderColor(0.55, 0.10, 0.10, 0.9)
banner:EnableMouse(false)
banner:Hide()

-- Portrait: the killer's 3D model when the client can load it, skull otherwise.
local portrait = CreateFrame("Frame", nil, banner, "BackdropTemplate")
portrait:SetSize(60, 60)
portrait:SetPoint("LEFT", 9, 0)
portrait:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
portrait:SetBackdropColor(0, 0, 0, 0.6)
portrait:SetBackdropBorderColor(0.55, 0.10, 0.10, 0.9)

local icon = portrait:CreateTexture(nil, "ARTWORK")
icon:SetSize(42, 42)
icon:SetPoint("CENTER")
icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")

local model = CreateFrame("PlayerModel", nil, portrait)
model:SetPoint("TOPLEFT", 1, -1)
model:SetPoint("BOTTOMRIGHT", -1, 1)
model:Hide()

local modelToken = 0 -- ignores late loads from a previous banner

local function ShowSkull()
    model:Hide()
    icon:Show()
end

local function ShowKiller(npcID)
    ShowSkull()
    if not npcID then return end
    modelToken = modelToken + 1
    local token = modelToken
    local ok = pcall(function()
        model:ClearModel()
        model:SetCreature(npcID)
        model:SetPortraitZoom(1)  -- frame the face, like a unit portrait
        model:SetCamDistanceScale(1)
    end)
    if not ok then return end
    -- The model loads asynchronously; if nothing loaded, keep the skull.
    C_Timer.After(0.3, function()
        if token ~= modelToken then return end
        local okId, fileID = pcall(model.GetModelFileID, model)
        if okId and fileID and fileID ~= 0 then
            icon:Hide()
            model:Show()
        end
    end)
end

local title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", portrait, "TOPRIGHT", 12, -2)
title:SetPoint("RIGHT", -16, 0)
title:SetJustifyH("LEFT")

local detail = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
detail:SetPoint("RIGHT", -16, 0)
detail:SetJustifyH("LEFT")

local words = banner:CreateFontString(nil, "OVERLAY", "GameFontDisable")
words:SetPoint("TOPLEFT", detail, "BOTTOMLEFT", 0, -4)
words:SetPoint("RIGHT", -16, 0)
words:SetJustifyH("LEFT")
words:SetWordWrap(false)

-- "Pay respects" (F) for other players' deaths. The banner ignores the mouse,
-- only this button takes clicks.
local respectBtn = ns.W.Button(banner, ns.L.BTN_RESPECTS, 120, 20)
respectBtn:SetPoint("BOTTOMRIGHT", -8, 7)
respectBtn:Hide()
local currentRec
respectBtn:SetScript("OnClick", function()
    if currentRec then ns:PayRespects(currentRec) end
    respectBtn:SetLabel(ns.L.BTN_RESPECTS_DONE)
    respectBtn:Disable()
end)

local function SetupRespects(rec)
    currentRec = rec
    local show = ns.db.settings.respects and not rec.kind and ns:CanPayRespects(rec)
    respectBtn:SetShown(show and true or false)
    if show then
        respectBtn:SetLabel(ns.L.BTN_RESPECTS)
        respectBtn:Enable()
        words:SetPoint("RIGHT", -136, 0)
    else
        words:SetPoint("RIGHT", -16, 0)
    end
end

local anim = banner:CreateAnimationGroup()
local fadeIn = anim:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.4); fadeIn:SetOrder(1)
local hold = anim:CreateAnimation("Alpha")
hold:SetFromAlpha(1); hold:SetToAlpha(1); hold:SetDuration(HOLD_SECONDS); hold:SetOrder(2)
local fadeOut = anim:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.8); fadeOut:SetOrder(3)

local queue = {}
local ShowNext
local unlocked = false

anim:SetScript("OnFinished", function()
    banner:Hide()
    ShowNext()
end)

------------------------------------------------------------------------------
-- Position: saved in settings, changed by dragging while unlocked (/ep move).
------------------------------------------------------------------------------
local function ApplyPosition()
    local pos = ns.db and ns.db.settings.bannerPos or DEFAULT_POS
    banner:ClearAllPoints()
    banner:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

ns:Listen("INIT", ApplyPosition)

banner:SetScript("OnDragStart", function(self)
    if unlocked then self:StartMoving() end
end)

banner:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint(1)
    ns.db.settings.bannerPos = {
        point = point, relPoint = relPoint,
        x = math.floor(x + 0.5), y = math.floor(y + 0.5),
    }
    ApplyPosition() -- re-anchor to UIParent with the rounded offsets
end)

local DEATH_BORDER = { 0.55, 0.10, 0.10, 0.9 }
local TOAST_BORDER = { 0.85, 0.65, 0.20, 0.9 } -- gold: good news

-- Class icon in the portrait slot (guild announcements).
local function ShowClassIcon(classFile)
    model:Hide()
    local coords = classFile and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if coords then
        icon:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
        icon:SetTexCoord(unpack(coords))
    else
        icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        icon:SetTexCoord(0, 1, 0, 1)
    end
    icon:Show()
end

local function FillToast(rec)
    local who = ns.ClassColored(rec.name or L.UNKNOWN, rec.class)
    local detailText = L.LEVEL_CLASS:format(rec.level or 0, ns.ClassName(rec.class))
    local wordsText = L.TOAST_GUILD
    if rec.kind == "start" then
        title:SetText(L.TOAST_START:format(who))
    elseif rec.kind == "hours" then
        title:SetText(L.TOAST_HOURS:format(who, rec.hours or 0))
    elseif rec.kind == "undying" then
        if rec.official then
            local t = ns:UndyingTitle(rec)
            title:SetText(rec.own and L.YOU_TITLE:format(t) or L.TOAST_TITLE:format(who, t))
        else
            title:SetText(rec.own and L.YOU_UNDYING or L.TOAST_UNDYING:format(who, rec.level or 0))
        end
        local t = rec.played or rec.runSeconds
        if t then detailText = detailText .. "  -  " .. L.UNDYING_AFTER:format(SecondsToTime(t, true)) end
        wordsText = L.UNDYING_WORDS
    else
        title:SetText(L.TOAST_LEVEL:format(who, rec.level or 0))
    end
    detail:SetText(detailText)
    words:SetText(wordsText)
    ShowClassIcon(rec.class)
    banner:SetBackdropBorderColor(unpack(TOAST_BORDER))
    portrait:SetBackdropBorderColor(unpack(TOAST_BORDER))
end

local function Fill(rec)
    SetupRespects(rec)
    if rec.kind then FillToast(rec) return true end
    icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    icon:SetTexCoord(0, 1, 0, 1)
    banner:SetBackdropBorderColor(unpack(DEATH_BORDER))
    portrait:SetBackdropBorderColor(unpack(DEATH_BORDER))
    local who = ns.ClassColored(rec.name or L.UNKNOWN, rec.class)
    if rec.own then
        title:SetText("|cffff4040" .. L.YOU_DIED .. "|r")
    else
        title:SetText(L.HAS_FALLEN:format(who))
    end

    local parts = { L.LEVEL_CLASS:format(rec.level or 0, ns.ClassName(rec.class)) }
    if rec.killer then
        local k = rec.killer
        if rec.spell then k = k .. " (" .. rec.spell .. ")" end
        parts[#parts + 1] = L.KILLED_BY:format(k)
    else
        parts[#parts + 1] = L.DIED
    end
    if rec.zone then parts[#parts + 1] = rec.zone end
    detail:SetText(table.concat(parts, "  -  "))

    ShowKiller(not rec.environmental and rec.npcID or nil)

    if rec.epitaph then
        words:SetText("|cffd8b36a" .. L.EPITAPH_QUOTE:format(rec.epitaph) .. "|r")
    elseif rec.lastWords then
        words:SetText(L.LAST_WORDS:format(rec.lastWords))
    else
        words:SetText("")
    end
    return true
end

ShowNext = function()
    if unlocked then return end -- wait until the user locks the banner again
    local rec = table.remove(queue, 1)
    if not rec then return end
    -- A failure while drawing (model, button, text) must not swallow the
    -- banner: fall back to plain text and keep the error for /ep diag.
    if not ns:Guard("banner fill", Fill, rec) then
        ns:Guard("banner fallback", function()
            respectBtn:Hide()
            model:Hide()
            icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
            icon:SetTexCoord(0, 1, 0, 1)
            icon:Show()
            title:SetText(rec.own and L.YOU_DIED or L.HAS_FALLEN:format(rec.name or L.UNKNOWN))
            detail:SetText(rec.killer and L.KILLED_BY:format(rec.killer) or L.DIED)
            words:SetText("")
        end)
    end
    banner:SetAlpha(0)
    banner:Show()
    anim:Play()
    if ns.db.settings.sound then
        -- 888 = level-up fanfare for good news, raid warning for deaths
        pcall(PlaySound, rec.kind and 888 or SOUNDKIT.RAID_WARNING, "Master")
    end
end

-- Returns whether the banner shows, and why not.
local function PassesFilters(rec)
    if rec.own then return true end -- your own death always shows
    local s = ns.db.settings
    if rec.kind == "undying" then return s.banner and true or false, "banners off" end -- rare: for everyone
    if rec.kind then return s.guildToasts and true or false, "guild toasts off" end
    if not s.banner then return false, "banners off" end
    if (rec.level or 0) < (s.minLevel or 1) then return false, "below min level" end
    if ns:InAlertScope(rec) then return true end
    return false, "outside alert scope"
end

-- Which deaths deserve a banner. Every death is recorded anyway (log, hot
-- zones, stats, mob tooltips): the scope only decides what interrupts you.
function ns:InAlertScope(rec)
    local scope = self.db.settings.alertScope or "nearby"
    if scope == "all" then return true end
    if rec.fromGroup or rec.fromFriend then return true end -- group and friends count like guildmates
    local myGuild = GetGuildInfo("player")
    if myGuild and rec.guild == myGuild then return true end
    if scope == "guild" then return false end
    -- "nearby": heard within yell range, or same zone as me
    if rec.nearby then return true end
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and mapID and not ns.IsSecret(mapID) and rec.mapID == mapID then return true end
    local zone = ns.SafeText(GetRealZoneText(), 32)
    return zone ~= nil and rec.zone == zone
end

function ns:ShowBanner(rec, force)
    if not self.db then return false end
    if not force then
        local pass, why = PassesFilters(rec)
        if not pass then
            self.lastBanner = { name = rec.name, shown = false, why = why }
            return false
        end
    end
    if #queue >= MAX_QUEUE then table.remove(queue, 1) end
    queue[#queue + 1] = rec
    if not banner:IsShown() then ShowNext() end
    self.lastBanner = { name = rec.name, shown = true }
    return true
end

function ns:UnlockBanner()
    if unlocked then return end
    unlocked = true
    anim:Stop()
    Fill({ name = "Testaroth", level = 37, class = "WARRIOR", killer = "Hogger",
        npcID = 448, zone = "Elwynn Forest" })
    words:SetText("|cff40ff40" .. L.BANNER_DRAG .. "|r")
    banner:SetBackdropBorderColor(0.25, 0.85, 0.25, 1)
    banner:EnableMouse(true)
    banner:SetAlpha(1)
    banner:Show()
    if self.SetBadgeUnlocked then self:SetBadgeUnlocked(true) end
    self:Print(L.BANNER_UNLOCKED)
    self:Fire("BANNER_LOCK_CHANGED")
end

function ns:LockBanner()
    if not unlocked then return end
    unlocked = false
    banner:EnableMouse(false)
    banner:SetBackdropBorderColor(0.55, 0.10, 0.10, 0.9)
    banner:Hide()
    if self.SetBadgeUnlocked then self:SetBadgeUnlocked(false) end
    self:Print(L.BANNER_LOCKED)
    self:Fire("BANNER_LOCK_CHANGED")
    ShowNext() -- play anything that arrived while unlocked
end

function ns:IsBannerUnlocked()
    return unlocked
end

function ns:ShowTestBanner()
    self:ShowBanner({
        id = "test-0", name = "Testaroth", level = 11, class = "WARRIOR", race = "Human",
        zone = "Elwynn Forest", killer = "Hogger", npcID = 448,
        lastWords = "pulling one more, easy",
        epitaph = "He said it was just one more pull",
        witnesses = {},
    }, true)
end

function ns:ResetBannerPosition()
    self.db.settings.bannerPos = nil
    ApplyPosition()
    if self.ResetBadgePosition then self:ResetBadgePosition() end
    self:Print(L.BANNER_RESET)
end
