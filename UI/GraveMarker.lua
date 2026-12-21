local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- The "Here lies..." inscription: three engraved lines that fade in below
-- the middle of the screen and fade away. No frame, no buttons: it is meant
-- to feel like reading a stone, not like a notification.
------------------------------------------------------------------------------
local ENGRAVE = "Fonts\\MORPHEUS.TTF"
local HOLD = 6
local BONE = { 0.91, 0.89, 0.83 }
local GOLD = { 1.00, 0.82, 0.00 }

local f = CreateFrame("Frame", "EpitaphGraveMarker", UIParent)
f:SetSize(600, 90)
f:SetPoint("CENTER", UIParent, "CENTER", 0, -170)
f:SetFrameStrata("MEDIUM")
f:EnableMouse(false)
f:Hide()

local function Line(size, color, y)
    local fs = f:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ENGRAVE, size, "OUTLINE")
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetPoint("TOP", 0, y)
    fs:SetWidth(600)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(true)
    return fs
end
local head = Line(13, { 0.65, 0.63, 0.58 }, 0)
local name = Line(20, BONE, -18)
local words = Line(16, GOLD, -46)

local anim = f:CreateAnimationGroup()
local fadeIn = anim:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.8); fadeIn:SetOrder(1)
local fadeOut = anim:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(1.2)
fadeOut:SetStartDelay(HOLD); fadeOut:SetOrder(2)
anim:SetScript("OnFinished", function() f:Hide() end)

function ns:ShowGraveMarker(rec)
    head:SetText(L.HERE_LIES)
    local who = ns.ClassColored(rec.name or L.UNKNOWN, rec.class)
    if rec.level then
        name:SetText(L.HERE_LIES_NAME:format(who, rec.level))
    else
        name:SetText(who)
    end
    if rec.epitaph and rec.epitaph ~= "" then
        words:SetText("\"" .. rec.epitaph .. "\"")
        words:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    elseif rec.environmental then
        words:SetText(L.HERE_LIES_ENV)
        words:SetTextColor(BONE[1], BONE[2], BONE[3])
    elseif rec.killer then
        words:SetText(L.HERE_LIES_KILLER:format(rec.killer))
        words:SetTextColor(BONE[1], BONE[2], BONE[3])
    else
        words:SetText("")
    end
    anim:Stop()
    f:SetAlpha(0)
    f:Show()
    anim:Play()
    self.lastGrave = rec.id
end
