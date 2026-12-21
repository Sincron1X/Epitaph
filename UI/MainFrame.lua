local ADDON, ns = ...
local L = ns.L
local Skin, W = ns.Skin, ns.W

------------------------------------------------------------------------------
-- Main window: title bar, tabs, one content page per tab.
-- Pages register themselves (PageRun.lua, PageLog.lua, ...) and are built
-- lazily the first time the window opens.
------------------------------------------------------------------------------
local WIDTH, HEIGHT = 720, 560
local TITLE_H, TABS_H = 30, 30

local pages = {}        -- ordered list of { key, label, order, build, frame, tab, refresh }
local byKey = {}
local main, current

function ns:RegisterPage(key, label, order, build)
    local page = { key = key, label = label, order = order, build = build }
    pages[#pages + 1] = page
    byKey[key] = page
    table.sort(pages, function(a, b) return a.order < b.order end)
end

local function SavePosition()
    local point, _, relPoint, x, y = main:GetPoint(1)
    ns.db.settings.mainPos = { point = point, relPoint = relPoint, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
end

local function Create()
    main = CreateFrame("Frame", "EpitaphMainFrame", UIParent, "BackdropTemplate")
    main:SetSize(WIDTH, HEIGHT)
    local pos = ns.db.settings.mainPos
    if pos then
        main:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        main:SetPoint("CENTER")
    end
    main:SetFrameStrata("DIALOG")
    main:SetToplevel(true)
    main:SetClampedToScreen(true)
    main:SetMovable(true)
    main:EnableMouse(true)
    main:Hide()
    tinsert(UISpecialFrames, "EpitaphMainFrame") -- Escape closes it
    Skin:Shell(main, TITLE_H)

    -- Title bar (drag handle)
    local drag = CreateFrame("Frame", nil, main)
    drag:SetPoint("TOPLEFT")
    drag:SetPoint("TOPRIGHT", -30, 0)
    drag:SetHeight(TITLE_H)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() main:StartMoving() end)
    drag:SetScript("OnDragStop", function() main:StopMovingOrSizing(); SavePosition() end)

    local icon = main:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("TOPLEFT", 10, -6)
    icon:SetTexture("Interface\\AddOns\\Epitaph\\Media\\icon")

    local title = W.Text(main, "GameFontNormal")
    title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    title:SetText("EPITAPH")
    Skin:Track(function() title:SetTextColor(Skin:Accent()) end)

    local version = W.Text(main, "GameFontDisableSmall")
    version:SetPoint("LEFT", title, "RIGHT", 8, 0)
    version:SetText("v" .. ns.VERSION)

    W.CloseButton(main)

    -- Tabs
    local tabBar = CreateFrame("Frame", nil, main)
    tabBar:SetPoint("TOPLEFT", 8, -TITLE_H)
    tabBar:SetPoint("TOPRIGHT", -8, -TITLE_H)
    tabBar:SetHeight(TABS_H)
    local sep = W.Line(main)
    sep:SetPoint("TOPLEFT", 1, -(TITLE_H + TABS_H))
    sep:SetPoint("TOPRIGHT", -1, -(TITLE_H + TABS_H))

    local content = CreateFrame("Frame", nil, main)
    content:SetPoint("TOPLEFT", 14, -(TITLE_H + TABS_H + 12))
    content:SetPoint("BOTTOMRIGHT", -14, 14)

    local prev
    for _, page in ipairs(pages) do
        page.frame = CreateFrame("Frame", nil, content)
        page.frame:SetAllPoints()
        page.frame:Hide()
        page.refresh = page.build(page.frame)
        page.tab = W.Tab(tabBar, page.label, function() ns:ShowPage(page.key) end)
        if prev then
            page.tab:SetPoint("LEFT", prev, "RIGHT", 2, 0)
        else
            page.tab:SetPoint("LEFT", 0, 0)
        end
        prev = page.tab
    end

    main:SetScript("OnShow", function()
        if current and current.refresh then current.refresh() end
    end)
end

function ns:ShowPage(key)
    if not self.db then return end
    if not main then Create() end
    local page = byKey[key] or pages[1]
    for _, p in ipairs(pages) do
        p.frame:SetShown(p == page)
        p.tab:SetSelected(p == page)
    end
    current = page
    self.db.settings.lastPage = page.key
    main:Show()
    if page.refresh then page.refresh() end
end

function ns:ToggleMain(key)
    if not self.db then return end
    if main and main:IsShown() and (not key or (current and current.key == key)) then
        main:Hide()
        return
    end
    self:ShowPage(key or self.db.settings.lastPage or "run")
end

function ns:ToggleLog()
    self:ToggleMain("log")
end

-- Refresh the visible page when data changes.
local function RefreshCurrent()
    if main and main:IsShown() and current and current.refresh then current.refresh() end
end
for _, msg in ipairs({ "DEATH_ADDED", "DEATH_UPDATED", "DEATHS_CLEARED", "RUN_CHANGED", "BANNER_LOCK_CHANGED", "GUILD_UPDATED", "SETTINGS_CHANGED", "GRAVEYARD_CHANGED", "UNDYING_ADDED", "DUELS_CHANGED" }) do
    ns:Listen(msg, RefreshCurrent)
end

------------------------------------------------------------------------------
-- Addon compartment ("addon drawer" next to the minimap)
------------------------------------------------------------------------------
function Epitaph_OnAddonCompartmentClick()
    ns:ToggleMain()
end

function Epitaph_OnAddonCompartmentEnter(_, menuButtonFrame)
    GameTooltip:SetOwner(menuButtonFrame or UIParent, "ANCHOR_LEFT")
    GameTooltip:SetText("Epitaph")
    GameTooltip:AddLine(L.COMPARTMENT_TT, 1, 1, 1)
    GameTooltip:Show()
end

function Epitaph_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
