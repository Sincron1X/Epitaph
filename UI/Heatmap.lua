local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- "Hot zones" on the world map: soft halos from green (few deaths) to red
-- (many deaths), built from the coordinates of every recorded death.
------------------------------------------------------------------------------
local Heat = {}
ns.Heat = Heat

local CELL = 0.035                -- grid cell size, in normalized map units
local NEIGHBOR_WEIGHT = 0.5       -- how much adjacent cells add to a cell's heat
local MIN_SIZE, EXTRA_SIZE = 0.11, 0.08 -- halo diameter, as a fraction of the map width
local HALO = "Interface\\AddOns\\" .. ADDON .. "\\Media\\halo"

-- 0 = green, 0.5 = yellow, 1 = red
function Heat.Color(t)
    t = math.max(0, math.min(1, t))
    if t < 0.5 then return t * 2, 1, 0 end
    return 1, 1 - (t - 0.5) * 2, 0
end

-- Groups deaths on `mapID` into grid cells. A cell's heat is its own count
-- plus half of its 8 neighbours', so a dangerous area reads as one hot blob
-- instead of a red dot with green edges. Returns cells sorted coolest first
-- (hottest drawn on top) and the highest heat.
function Heat.Compute(deaths, mapID)
    local bins = {}
    for _, rec in pairs(deaths) do
        if rec.mapID == mapID and rec.x and rec.y then
            local cx, cy = math.floor(rec.x / CELL), math.floor(rec.y / CELL)
            local key = cx * 1000 + cy
            local b = bins[key]
            if not b then
                b = { cx = cx, cy = cy, sx = 0, sy = 0, count = 0, killers = {} }
                bins[key] = b
            end
            b.count = b.count + 1
            b.sx, b.sy = b.sx + rec.x, b.sy + rec.y
            if rec.killer then b.killers[rec.killer] = (b.killers[rec.killer] or 0) + 1 end
        end
    end

    local cells, maxHeat = {}, 0
    for _, b in pairs(bins) do
        local near, area = 0, b.count
        local killers = {}
        for k, c in pairs(b.killers) do killers[k] = c end
        for dx = -1, 1 do
            for dy = -1, 1 do
                if dx ~= 0 or dy ~= 0 then
                    local n = bins[(b.cx + dx) * 1000 + (b.cy + dy)]
                    if n then
                        near = near + n.count
                        area = area + n.count
                        for k, c in pairs(n.killers) do killers[k] = (killers[k] or 0) + c end
                    end
                end
            end
        end
        b.heat = b.count + NEIGHBOR_WEIGHT * near
        b.area = area            -- deaths in this cell and the ones around it
        b.areaKillers = killers
        b.x, b.y = b.sx / b.count, b.sy / b.count -- halo at the average death position
        if b.heat > maxHeat then maxHeat = b.heat end
        cells[#cells + 1] = b
    end
    -- With very little data nothing should look "red": scale against at least 3.
    local scale = math.max(maxHeat, 3)
    for _, b in ipairs(cells) do b.t = b.heat / scale end
    table.sort(cells, function(a, b) return a.heat < b.heat end)
    return cells, maxHeat
end

function Heat.TopKillers(cell, n)
    local list = {}
    for name, c in pairs(cell.areaKillers or cell.killers) do list[#list + 1] = { name = name, count = c } end
    table.sort(list, function(a, b) return a.count > b.count end)
    while #list > n do table.remove(list) end
    return list
end

------------------------------------------------------------------------------
-- Rendering on the world map canvas (halos scale with the map zoom).
------------------------------------------------------------------------------
local overlay, legend
local halos, hits = {}, {}

local function Canvas()
    if not WorldMapFrame then return nil end
    if WorldMapFrame.GetCanvas then
        local ok, c = pcall(WorldMapFrame.GetCanvas, WorldMapFrame)
        if ok and c then return c end
    end
    return WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
end

local function HitTooltip(hit)
    local cell = hit.cell
    if not cell then return end
    GameTooltip:SetOwner(hit, "ANCHOR_CURSOR")
    GameTooltip:SetText(L.HEAT_TT_TITLE, 1, 0.82, 0)
    GameTooltip:AddLine(L.HEAT_TT_COUNT:format(cell.area or cell.count), 1, 1, 1)
    local top = Heat.TopKillers(cell, 3)
    if #top > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L.HEAT_TT_KILLERS, 0.8, 0.8, 0.8)
        for _, k in ipairs(top) do
            GameTooltip:AddDoubleLine(k.name, tostring(k.count), 1, 0.45, 0.45, 1, 1, 1)
        end
    end
    GameTooltip:Show()
end

local function CreateLegend()
    local parent = WorldMapFrame.ScrollContainer or WorldMapFrame
    legend = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    legend:SetSize(184, 52)
    legend:SetPoint("BOTTOMLEFT", 10, 10)
    legend:SetFrameLevel((parent:GetFrameLevel() or 1) + 50)
    legend:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    legend:SetBackdropColor(0, 0, 0, 0.65)
    legend:SetBackdropBorderColor(0, 0, 0, 1)

    local title = legend:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("TOPLEFT", 8, -5)
    title:SetText(L.HEAT_LEGEND)
    ns.Skin:Font(title)

    -- green -> yellow -> red, as two gradient halves
    local function Half(fromR, fromG, toR, toG, anchor)
        local t = legend:CreateTexture(nil, "ARTWORK")
        t:SetSize(80, 6)
        t:SetColorTexture(1, 1, 1, 1)
        pcall(t.SetGradient, t, "HORIZONTAL", CreateColor(fromR, fromG, 0, 0.9), CreateColor(toR, toG, 0, 0.9))
        if anchor then t:SetPoint("LEFT", anchor, "RIGHT", 0, 0) else t:SetPoint("BOTTOMLEFT", 8, 8) end
        return t
    end
    local left = Half(0, 1, 1, 1)
    Half(1, 1, 1, 0, left)

    local few = legend:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    few:SetPoint("BOTTOMLEFT", left, "TOPLEFT", 0, 3)
    few:SetText(L.HEAT_FEW)
    local many = legend:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    many:SetPoint("BOTTOMRIGHT", legend, "BOTTOMRIGHT", -8, 17)
    many:SetText(L.HEAT_MANY)

    -- Quick switch on the map itself: turns the hot zones off.
    local close = CreateFrame("Button", nil, legend)
    close:SetSize(16, 16)
    close:SetPoint("TOPRIGHT", -3, -3)
    local x = close:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    x:SetPoint("CENTER")
    x:SetText("x")
    close:SetScript("OnEnter", function()
        x:SetTextColor(1, 0.3, 0.3)
        GameTooltip:SetOwner(close, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.HEAT_OFF_TT, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function() x:SetTextColor(0.5, 0.5, 0.5); GameTooltip:Hide() end)
    close:SetScript("OnClick", function()
        GameTooltip:Hide()
        ns:SetHeatmap(false)
        ns:Print(L.HEAT_OFF_MSG)
    end)
    legend:Hide()
end

local function EnsureOverlay()
    if overlay then return overlay end
    local canvas = Canvas()
    if not canvas then return nil end
    overlay = CreateFrame("Frame", nil, canvas)
    overlay:SetAllPoints(canvas)
    overlay:SetFrameLevel((canvas:GetFrameLevel() or 1) + 2)
    overlay:SetScript("OnSizeChanged", function() Heat.Render() end)
    CreateLegend()
    return overlay
end

local function Halo(i)
    local t = halos[i]
    if not t then
        t = overlay:CreateTexture(nil, "ARTWORK")
        t:SetTexture(HALO)
        t:SetBlendMode("BLEND")
        halos[i] = t
    end
    return t
end

local function Hit(i)
    local h = hits[i]
    if not h then
        h = CreateFrame("Frame", nil, overlay)
        h:EnableMouse(true)
        -- Let clicks reach the map; only hovering is captured.
        if h.SetMouseClickEnabled then pcall(h.SetMouseClickEnabled, h, false) end
        h:SetScript("OnEnter", HitTooltip)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        hits[i] = h
    end
    return h
end

function Heat.Render()
    if not (ns.db and WorldMapFrame and WorldMapFrame:IsShown()) then return end
    if not EnsureOverlay() then return end
    for _, t in ipairs(halos) do t:Hide() end
    for _, h in ipairs(hits) do h:Hide(); h.cell = nil end

    if not ns.db.settings.heatmap then
        overlay:Hide()
        legend:Hide()
        return
    end
    overlay:Show()

    local okMap, mapID = pcall(WorldMapFrame.GetMapID, WorldMapFrame)
    if not okMap or not mapID then legend:Hide() return end

    local cells = Heat.Compute(ns.db.heat, mapID)
    local w, h = overlay:GetWidth(), overlay:GetHeight()
    if not (w and h) or w <= 0 or h <= 0 then return end

    for i, c in ipairs(cells) do
        local size = w * (MIN_SIZE + EXTRA_SIZE * c.t)
        local px, py = c.x * w, -c.y * h
        local r, g, b = Heat.Color(c.t)

        local t = Halo(i)
        t:SetSize(size, size)
        t:ClearAllPoints()
        t:SetPoint("CENTER", overlay, "TOPLEFT", px, py)
        t:SetVertexColor(r, g, b, 0.30 + 0.35 * c.t) -- subtle: the map stays readable
        t:Show()

        local hit = Hit(i)
        hit:SetSize(size * 0.45, size * 0.45)
        hit:ClearAllPoints()
        hit:SetPoint("CENTER", overlay, "TOPLEFT", px, py)
        hit:SetFrameLevel((overlay:GetFrameLevel() or 1) + 1)
        hit.cell = c
        hit:Show()
    end
    legend:SetShown(#cells > 0)
end

------------------------------------------------------------------------------
-- Hooks
------------------------------------------------------------------------------
local function Later() C_Timer.After(0, Heat.Render) end

ns:On("PLAYER_LOGIN", function()
    if not WorldMapFrame then return end
    WorldMapFrame:HookScript("OnShow", Later)
    if WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", Later)
    elseif EventRegistry then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "MapCanvas.MapSet", Later, ns)
    end
end)

for _, msg in ipairs({ "HEAT_CHANGED" }) do
    ns:Listen(msg, function()
        if WorldMapFrame and WorldMapFrame:IsShown() then Later() end
    end)
end

function ns:SetHeatmap(on)
    self.db.settings.heatmap = on and true or false
    Heat.Render()
end
