local ADDON, ns = ...
local L = ns.L
local Skin = ns.Skin
local WHITE = Skin.WHITE

------------------------------------------------------------------------------
-- Small widget kit. Everything is drawn by Epitaph itself and repainted with
-- the current accent/panel colors (EllesmereUI's when available).
------------------------------------------------------------------------------
local W = {}
ns.W = W

local TEXT_ON  = { 0.95, 0.95, 0.95 }
local TEXT_DIM = { 0.58, 0.58, 0.62 }
local TEXT_OFF = { 0.40, 0.40, 0.42 }
W.TEXT_ON, W.TEXT_DIM, W.TEXT_OFF = TEXT_ON, TEXT_DIM, TEXT_OFF

local function Backdrop(f)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
end

function W.Text(parent, template, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    Skin:Font(fs)
    if color then fs:SetTextColor(unpack(color)) end
    return fs
end

-- Single-line cell with fixed width (truncates long text with "...").
function W.Cell(parent, width, template, color)
    local fs = W.Text(parent, template or "GameFontHighlightSmall", color)
    fs:SetWidth(width)
    fs:SetWordWrap(false)
    fs:SetMaxLines(1)
    return fs
end

------------------------------------------------------------------------------
-- Button. primary = accent-filled call to action.
------------------------------------------------------------------------------
function W.Button(parent, text, width, height, primary)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width or 140, height or 26)
    Backdrop(btn)

    btn.label = W.Text(btn, "GameFontHighlight")
    btn.label:SetPoint("CENTER")
    btn.label:SetJustifyH("CENTER")
    btn.label:SetText(text)

    local function Paint()
        local ar, ag, ab = Skin:Accent()
        if primary then
            btn:SetBackdropColor(ar * 0.55, ag * 0.55, ab * 0.55, 1)
        else
            btn:SetBackdropColor(Skin:RaisedColor())
        end
        if btn:IsEnabled() and btn:IsMouseOver() then
            btn:SetBackdropBorderColor(ar, ag, ab, 1)
        else
            btn:SetBackdropBorderColor(0, 0, 0, 1)
        end
        btn.label:SetTextColor(unpack(btn:IsEnabled() and TEXT_ON or TEXT_OFF))
    end
    btn.Paint = Paint

    btn:SetScript("OnEnter", Paint)
    btn:SetScript("OnLeave", Paint)
    btn:SetScript("OnEnable", Paint)
    btn:SetScript("OnDisable", Paint)
    btn:SetScript("OnMouseDown", function() if btn:IsEnabled() then btn.label:SetPoint("CENTER", 1, -1) end end)
    btn:SetScript("OnMouseUp", function() btn.label:SetPoint("CENTER") end)
    Skin:Track(Paint)

    function btn:SetLabel(t) self.label:SetText(t) end
    return btn
end

-- Small text-only icon button (for example the "x" to delete a row).
function W.GlyphButton(parent, glyph, size)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(size or 18, size or 18)
    btn.label = W.Text(btn, "GameFontHighlight", TEXT_DIM)
    btn.label:SetPoint("CENTER")
    btn.label:SetJustifyH("CENTER")
    btn.label:SetText(glyph)
    btn:SetScript("OnEnter", function() btn.label:SetTextColor(Skin:Accent()) end)
    btn:SetScript("OnLeave", function() btn.label:SetTextColor(unpack(TEXT_DIM)) end)
    return btn
end

function W.CloseButton(parent)
    local btn = W.GlyphButton(parent, "x", 22)
    btn:SetPoint("TOPRIGHT", -6, -5)
    btn:SetScript("OnClick", function() parent:Hide() end)
    return btn
end

------------------------------------------------------------------------------
-- Checkbox bound to a getter/setter.
------------------------------------------------------------------------------
function W.Check(parent, label, getter, setter)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(320, 22)

    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(16, 16)
    box:SetPoint("LEFT")
    Backdrop(box)

    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(WHITE)
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)

    row.label = W.Text(row, "GameFontHighlight")
    row.label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    row.label:SetText(label)

    local function Paint()
        local ar, ag, ab = Skin:Accent()
        box:SetBackdropColor(0.03, 0.03, 0.035, 1)
        if row:IsMouseOver() then
            box:SetBackdropBorderColor(ar, ag, ab, 1)
        else
            box:SetBackdropBorderColor(0.25, 0.25, 0.27, 1)
        end
        fill:SetVertexColor(ar, ag, ab, 1)
        fill:SetShown(getter() and true or false)
    end
    row.Refresh = Paint

    row:SetScript("OnClick", function()
        setter(not getter())
        Paint()
    end)
    row:SetScript("OnEnter", Paint)
    row:SetScript("OnLeave", Paint)
    Skin:Track(Paint)
    return row
end

------------------------------------------------------------------------------
-- Numeric stepper:  [-]  12  [+]
------------------------------------------------------------------------------
function W.Stepper(parent, label, minV, maxV, getter, setter)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(320, 24)

    local minus = W.Button(row, "-", 24, 22)
    minus:SetPoint("LEFT")
    local value = W.Text(row, "GameFontHighlight")
    value:SetWidth(34)
    value:SetJustifyH("CENTER")
    value:SetPoint("LEFT", minus, "RIGHT", 2, 0)
    local plus = W.Button(row, "+", 24, 22)
    plus:SetPoint("LEFT", value, "RIGHT", 2, 0)
    local text = W.Text(row, "GameFontHighlight")
    text:SetPoint("LEFT", plus, "RIGHT", 10, 0)
    text:SetText(label)

    function row:Refresh()
        local v = getter()
        value:SetText(tostring(v))
        minus:SetEnabled(v > minV)
        plus:SetEnabled(v < maxV)
    end
    local function Step(d)
        local v = math.max(minV, math.min(maxV, getter() + d))
        setter(v)
        row:Refresh()
    end
    minus:SetScript("OnClick", function() Step(IsShiftKeyDown() and -10 or -1) end)
    plus:SetScript("OnClick", function() Step(IsShiftKeyDown() and 10 or 1) end)
    return row
end

------------------------------------------------------------------------------
-- Toggle chip: a small button that is "on" (accent) or "off".
------------------------------------------------------------------------------
function W.Chip(parent, text, getter, onToggle, width)
    local chip = CreateFrame("Button", nil, parent, "BackdropTemplate")
    chip:SetSize(width or 120, 24)
    Backdrop(chip)
    chip.label = W.Text(chip, "GameFontHighlightSmall")
    chip.label:SetPoint("CENTER")
    chip.label:SetJustifyH("CENTER")
    chip.label:SetText(text)

    local function Paint()
        local ar, ag, ab = Skin:Accent()
        local on = getter() and true or false
        local enabled = chip:IsEnabled()
        if on then
            chip:SetBackdropColor(ar * 0.5, ag * 0.5, ab * 0.5, enabled and 1 or 0.6)
            chip:SetBackdropBorderColor(ar, ag, ab, enabled and 1 or 0.5)
        else
            chip:SetBackdropColor(0.03, 0.03, 0.035, 1)
            chip:SetBackdropBorderColor(chip:IsMouseOver() and enabled and ar or 0.25,
                chip:IsMouseOver() and enabled and ag or 0.25, chip:IsMouseOver() and enabled and ab or 0.27, 1)
        end
        chip.label:SetTextColor(unpack((on or enabled) and (enabled and TEXT_ON or TEXT_DIM) or TEXT_OFF))
    end
    chip.Refresh = Paint
    chip:SetScript("OnClick", function() onToggle(not getter()); Paint() end)
    chip:SetScript("OnEnter", Paint)
    chip:SetScript("OnLeave", Paint)
    chip:SetScript("OnEnable", Paint)
    chip:SetScript("OnDisable", Paint)
    Skin:Track(Paint)
    return chip
end

------------------------------------------------------------------------------
-- Single-line text input with a placeholder.
------------------------------------------------------------------------------
function W.EditBox(parent, width, maxLetters, placeholder)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width or 300, 26)
    box:SetAutoFocus(false)
    box:SetMaxLetters(maxLetters or 60)
    box:SetFontObject(ChatFontNormal)
    box:SetTextInsets(8, 8, 0, 0)
    Backdrop(box)

    local ph = W.Text(box, "GameFontDisable")
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText(placeholder or "")
    box.placeholderText = ph

    local function Paint()
        local ar, ag, ab = Skin:Accent()
        box:SetBackdropColor(0.03, 0.03, 0.035, 1)
        if box:HasFocus() then
            box:SetBackdropBorderColor(ar, ag, ab, 1)
        else
            box:SetBackdropBorderColor(0.25, 0.25, 0.27, 1)
        end
        ph:SetShown(not box:HasFocus() and (box:GetText() or "") == "")
    end
    box.Paint = Paint
    box:SetScript("OnEditFocusGained", Paint)
    box:SetScript("OnEditFocusLost", Paint)
    box:SetScript("OnTextChanged", Paint)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    Skin:Track(Paint)
    return box
end

------------------------------------------------------------------------------
-- Tab with an accent underline when selected.
------------------------------------------------------------------------------
function W.Tab(parent, text, onClick)
    local tab = CreateFrame("Button", nil, parent)
    tab.label = W.Text(tab, "GameFontNormal")
    tab.label:SetPoint("CENTER", 0, 1)
    tab.label:SetJustifyH("CENTER")
    tab.label:SetText(text)
    tab:SetSize((tab.label:GetStringWidth() or 60) + 28, 28)

    local line = tab:CreateTexture(nil, "ARTWORK")
    line:SetTexture(WHITE)
    line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT", 6, 0)
    line:SetPoint("BOTTOMRIGHT", -6, 0)

    tab.selected = false
    local function Paint()
        local ar, ag, ab = Skin:Accent()
        line:SetVertexColor(ar, ag, ab, 1)
        line:SetShown(tab.selected)
        if tab.selected or tab:IsMouseOver() then
            tab.label:SetTextColor(unpack(TEXT_ON))
        else
            tab.label:SetTextColor(unpack(TEXT_DIM))
        end
    end
    function tab:SetSelected(v)
        self.selected = v and true or false
        Paint()
    end
    tab:SetScript("OnClick", onClick)
    tab:SetScript("OnEnter", Paint)
    tab:SetScript("OnLeave", Paint)
    Skin:Track(Paint)
    return tab
end

------------------------------------------------------------------------------
-- Horizontal bar with label and value (used in stats).
------------------------------------------------------------------------------
function W.Bar(parent, height)
    local bar = CreateFrame("StatusBar", nil, parent, "BackdropTemplate")
    bar:SetHeight(height or 20)
    bar:SetStatusBarTexture(WHITE)
    Backdrop(bar)
    bar.label = W.Cell(bar, 200, "GameFontHighlightSmall")
    bar.label:SetPoint("LEFT", 6, 0)
    bar.value = W.Text(bar, "GameFontHighlightSmall")
    bar.value:SetPoint("RIGHT", -6, 0)
    bar.value:SetJustifyH("RIGHT")
    local function Paint()
        local ar, ag, ab = Skin:Accent()
        bar:SetStatusBarColor(ar, ag, ab, 0.55)
        bar:SetBackdropColor(0.03, 0.03, 0.035, 0.8)
        bar:SetBackdropBorderColor(0, 0, 0, 1)
    end
    Skin:Track(Paint)
    return bar
end

-- Thin horizontal separator.
function W.Line(parent)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(WHITE)
    t:SetVertexColor(1, 1, 1, 0.08)
    t:SetHeight(1)
    return t
end

------------------------------------------------------------------------------
-- Dialog (Epitaph's own, replaces Blizzard popups): message, optional text
-- input, accept and cancel. One at a time; Escape closes it.
------------------------------------------------------------------------------
local dialog

local function CreateDialog()
    dialog = CreateFrame("Frame", "EpitaphDialog", UIParent, "BackdropTemplate")
    dialog:SetSize(400, 150)
    dialog:SetPoint("CENTER", 0, 140)
    dialog:SetFrameStrata("FULLSCREEN_DIALOG")
    dialog:SetToplevel(true)
    dialog:EnableMouse(true)
    dialog:SetClampedToScreen(true)
    dialog:Hide()
    tinsert(UISpecialFrames, "EpitaphDialog")
    Skin:Shell(dialog, 26)

    dialog.title = W.Text(dialog, "GameFontNormal")
    dialog.title:SetPoint("TOPLEFT", 12, -7)
    dialog.title:SetText("EPITAPH")
    Skin:Track(function() dialog.title:SetTextColor(Skin:Accent()) end)

    dialog.text = W.Text(dialog, "GameFontHighlight")
    dialog.text:SetPoint("TOPLEFT", 16, -40)
    dialog.text:SetWidth(368)
    dialog.text:SetJustifyH("CENTER")
    dialog.text:SetWordWrap(true)

    dialog.edit = W.EditBox(dialog, 368, 60, "")
    dialog.edit:SetScript("OnEnterPressed", function() dialog.accept:Click() end)
    dialog.edit:SetScript("OnEscapePressed", function() dialog:Hide() end)

    dialog.accept = W.Button(dialog, OKAY or "OK", 130, 26, true)
    dialog.cancel = W.Button(dialog, CANCEL or "Cancel", 130, 26)
    dialog.accept:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -4, 14)
    dialog.cancel:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 4, 14)
    dialog.cancel:SetScript("OnClick", function() dialog:Hide() end)
    dialog.accept:SetScript("OnClick", function()
        local fn, withEdit = dialog.onAccept, dialog.edit:IsShown()
        local value = withEdit and dialog.edit:GetText() or nil
        dialog:Hide()
        if fn then fn(value) end
    end)
    dialog:SetScript("OnHide", function() dialog.edit:ClearFocus() end)
end

-- opts: text, onAccept(value), accept/cancel labels, edit = true for a text
-- input (maxLetters, placeholder, value).
function W.Dialog(opts)
    if not dialog then CreateDialog() end
    dialog.onAccept = opts.onAccept
    dialog.text:SetText(opts.text or "")
    dialog.accept:SetLabel(opts.accept or OKAY or "OK")
    dialog.cancel:SetLabel(opts.cancel or CANCEL or "Cancel")

    local textH = math.max(14, dialog.text:GetStringHeight() or 14)
    if opts.edit then
        dialog.edit:SetMaxLetters(opts.maxLetters or 60)
        dialog.edit:SetText(opts.value or "")
        dialog.edit.placeholderText:SetText(opts.placeholder or "")
        dialog.edit:ClearAllPoints()
        dialog.edit:SetPoint("TOPLEFT", dialog.text, "BOTTOMLEFT", 0, -12)
        dialog.edit:Show()
        dialog.edit.Paint()
        dialog:SetHeight(40 + textH + 12 + 26 + 54)
    else
        dialog.edit:Hide()
        dialog:SetHeight(40 + textH + 54)
    end
    dialog:Show()
    if opts.edit then dialog.edit:SetFocus() end
end

function W.Confirm(text, onAccept)
    W.Dialog({ text = text, onAccept = function() onAccept() end, accept = YES or "Yes", cancel = NO or "No" })
end
