local ADDON, ns = ...
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- Notifications: Epitaph's feedback appears on screen in its own style
-- instead of the chat window. One at a time, queued, fading out.
------------------------------------------------------------------------------
local HOLD = 3.5
local MAX_QUEUE = 4

local toast = CreateFrame("Frame", "EpitaphToast", UIParent, "BackdropTemplate")
toast:SetSize(420, 34)
toast:SetPoint("TOP", UIParent, "TOP", 0, -100)
toast:SetFrameStrata("DIALOG")
toast:EnableMouse(false)
toast:Hide()

local accent = toast:CreateTexture(nil, "ARTWORK")
accent:SetTexture(Skin.WHITE)
accent:SetPoint("TOPLEFT", 1, -1)
accent:SetPoint("BOTTOMLEFT", 1, 1)
accent:SetWidth(3)

local icon = toast:CreateTexture(nil, "ARTWORK")
icon:SetSize(16, 16)
icon:SetPoint("LEFT", 12, 0)
icon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")

local text = W.Text(toast, "GameFontHighlight")
text:SetPoint("LEFT", icon, "RIGHT", 8, 0)
text:SetPoint("RIGHT", -12, 0)
text:SetWordWrap(true)

local styled = false
local function Style()
    if styled then return end
    styled = true
    Skin:Panel(toast)
    Skin:Font(text)
    Skin:Track(function() accent:SetVertexColor(Skin:Accent()) end)
end

local anim = toast:CreateAnimationGroup()
local fadeIn = anim:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.2); fadeIn:SetOrder(1)
local hold = anim:CreateAnimation("Alpha")
hold:SetFromAlpha(1); hold:SetToAlpha(1); hold:SetDuration(HOLD); hold:SetOrder(2)
local fadeOut = anim:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.5); fadeOut:SetOrder(3)

local queue = {}
local ShowNext
anim:SetScript("OnFinished", function()
    toast:Hide()
    ShowNext()
end)

ShowNext = function()
    local msg = table.remove(queue, 1)
    if not msg then return end
    Style()
    text:SetText(msg)
    local h = (text:GetStringHeight() or 14) + 20
    toast:SetHeight(math.max(34, h))
    toast:SetAlpha(0)
    toast:Show()
    anim:Play()
end

function ns:Notify(msg, ...)
    if select("#", ...) > 0 then msg = msg:format(...) end
    msg = tostring(msg)
    for _, m in ipairs(queue) do if m == msg then return end end -- no duplicates in the queue
    if #queue >= MAX_QUEUE then table.remove(queue, 1) end
    queue[#queue + 1] = msg
    if not toast:IsShown() then ShowNext() end
end

-- From here on, every Epitaph message is a notification.
function ns:Print(msg, ...)
    self:Notify(msg, ...)
end
