local ADDON, ns = ...

------------------------------------------------------------------------------
-- Skin adapter.
-- If EllesmereUI is loaded, Epitaph uses its official Skinning API
-- (EllesmereUI.RegisterSkin): window shells, panels, fonts and the user's
-- accent color all follow the user's EUI theme, live.
-- Otherwise Epitaph falls back to its own flat dark style in the same spirit.
------------------------------------------------------------------------------
local Skin = {}
ns.Skin = Skin

local WHITE = "Interface\\Buttons\\WHITE8x8"
Skin.WHITE = WHITE

-- Fallback palette (Epitaph flat style).
local FLAT = {
    bg     = { 0.067, 0.067, 0.075, 0.96 },
    bar    = { 0.100, 0.100, 0.110, 1.00 },
    panel  = { 0.095, 0.095, 0.105, 0.92 },
    border = { 0.000, 0.000, 0.000, 1.00 },
    accent = { 0.780, 0.200, 0.220 },
}

local EUI -- EllesmereUI's skinning table ("S"), set at PLAYER_LOGIN

local painters = {}

-- Register a function that (re)paints a custom element. It runs now and again
-- whenever the EUI theme or accent color changes.
function Skin:Track(fn)
    painters[#painters + 1] = fn
    local ok, err = pcall(fn)
    if not ok then geterrorhandler()(err) end
end

function Skin:RepaintAll()
    for i = 1, #painters do pcall(painters[i]) end
end

if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(ADDON, function(S)
        EUI = S
        if S.OnLooksChanged then
            S.OnLooksChanged(function() Skin:RepaintAll() end)
        end
        Skin:RepaintAll()
    end)
end

function Skin:IsEUI()
    if not EUI then return false end
    local ok, enabled = pcall(EUI.IsEnabled)
    return ok and enabled and true or false
end

local function EuiCall(name, ...)
    if not Skin:IsEUI() or not EUI[name] then return false end
    local ok, err = pcall(EUI[name], ...)
    if not ok then geterrorhandler()(err) end
    return ok
end

------------------------------------------------------------------------------
-- Colors
------------------------------------------------------------------------------
function Skin:Accent()
    if self:IsEUI() and EUI.GetAccentColor then
        local ok, r, g, b = pcall(EUI.GetAccentColor)
        if ok and r then return r, g, b end
    end
    return unpack(FLAT.accent)
end

function Skin:PanelColor()
    if self:IsEUI() and EUI.GetPanelColor then
        local ok, r, g, b, a = pcall(EUI.GetPanelColor)
        if ok and r then return r, g, b, a or 1 end
    end
    return unpack(FLAT.panel)
end

-- A slightly lighter variant of the panel color, for buttons and inputs.
function Skin:RaisedColor()
    local r, g, b = self:PanelColor()
    return math.min(r + 0.06, 1), math.min(g + 0.06, 1), math.min(b + 0.06, 1), 1
end

function Skin:StyleName()
    return self:IsEUI() and "EllesmereUI" or "Epitaph"
end

------------------------------------------------------------------------------
-- Containers (frames must be created with "BackdropTemplate")
------------------------------------------------------------------------------
local function FlatBackdrop(frame, bg)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(FLAT.border))
end

-- Main window: background, border and a top bar of `topBar` pixels.
function Skin:Shell(frame, topBar)
    if EuiCall("Shell", frame) then return end
    FlatBackdrop(frame, FLAT.bg)
    if topBar and not frame.epitaphTopBar then
        local bar = frame:CreateTexture(nil, "BORDER")
        bar:SetTexture(WHITE)
        bar:SetVertexColor(unpack(FLAT.bar))
        bar:SetPoint("TOPLEFT", 1, -1)
        bar:SetPoint("TOPRIGHT", -1, -1)
        bar:SetHeight(topBar)
        frame.epitaphTopBar = bar
    end
end

-- Sub-panel inside a window.
function Skin:Panel(frame)
    if EuiCall("Panel", frame) then return end
    FlatBackdrop(frame, FLAT.panel)
end

------------------------------------------------------------------------------
-- Text
------------------------------------------------------------------------------
-- Applies the user's EUI font (same size). Without EUI it only sets the color.
function Skin:Font(fontString, r, g, b)
    if EuiCall("Font", fontString, r, g, b) then return end
    if r then fontString:SetTextColor(r, g, b) end
end
