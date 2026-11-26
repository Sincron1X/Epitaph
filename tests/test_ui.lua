-- Smoke test of the window, in both styles: Epitaph flat and a fake EllesmereUI.
local function check(cond, msg)
    if not cond then error("FAIL: " .. msg, 2) end
    print("ok - " .. msg)
end

local function run(withEUI)
    print(withEUI and "== with EllesmereUI ==" or "== flat style ==")
    local calls = {}
    if withEUI then
        local S = { apiVersion = 4 }
        for _, name in ipairs({ "Shell", "Panel", "Font" }) do
            S[name] = function() calls[name] = (calls[name] or 0) + 1 end
        end
        S.IsEnabled = function() return true end
        S.GetAccentColor = function() return 0.2, 0.6, 1.0 end
        S.GetPanelColor = function() return 0.1, 0.1, 0.12, 0.9 end
        S.OnLooksChanged = function(fn) calls.looksFn = fn end
        EllesmereUI = { RegisterSkin = function(name, cb) calls.registered = name; calls.cb = cb end }
    else
        EllesmereUI = nil
    end

    arg = { ".", "Alice" }
    local A = dofile("tests/harness.lua")
    A.fire("ADDON_LOADED", "Epitaph")
    if withEUI then
        check(calls.registered == "Epitaph", "registered with EllesmereUI under the folder name")
        calls.cb(setmetatable({}, { __index = function(_, k) return ({
            IsEnabled = function() return true end,
            GetAccentColor = function() return 0.2, 0.6, 1.0 end,
            GetPanelColor = function() return 0.1, 0.1, 0.12, 0.9 end,
            OnLooksChanged = function(fn) calls.looksFn = fn end,
            Shell = function() calls.Shell = (calls.Shell or 0) + 1 end,
            Panel = function() calls.Panel = (calls.Panel or 0) + 1 end,
            Font = function() calls.Font = (calls.Font or 0) + 1 end,
        })[k] end }))
        check(A.ns.Skin:IsEUI(), "EUI style active")
        local r, g, b = A.ns.Skin:Accent()
        check(r == 0.2 and b == 1.0, "accent color comes from EllesmereUI")
    else
        check(not A.ns.Skin:IsEUI(), "flat style when EllesmereUI is missing")
    end
    A.fire("PLAYER_LOGIN")
    A.runTimers()

    -- some data
    SlashCmdList.EPITAPH("start")
    A.fire("PLAYER_DEAD")
    A.runTimers()
    A.ns:AddDeath({ id = "x-1", name = "Bob", level = 41, class = "MAGE", zone = "Badlands",
        killer = "Ogre", ts = 1, witnesses = { a = true, b = true, c = true } })

    SlashCmdList.EPITAPH("") -- opens the window
    check(EpitaphMainFrame and EpitaphMainFrame:IsShown(), "window opens with /ep")
    for _, key in ipairs({ "run", "log", "graveyard", "guild", "stats", "settings" }) do
        A.ns:ShowPage(key)
        check(A.ns.db.settings.lastPage == key, "page '" .. key .. "' renders")
    end
    if withEUI then
        check((calls.Shell or 0) >= 1 and (calls.Panel or 0) >= 1 and (calls.Font or 0) > 10,
            "EUI primitives used (Shell " .. tostring(calls.Shell) .. ", Panel " .. tostring(calls.Panel) .. ", Font " .. tostring(calls.Font) .. ")")
        calls.looksFn() -- user changes accent color
        check(true, "repaint on looks change runs without errors")
    end

    -- delete via confirm popup
    A.ns:ShowPage("log")
    local before = #A.ns:SortedDeaths()
    A.ns.W.Confirm("?", function() A.ns:DeleteDeath("x-1") end)
    check(EpitaphDialog:IsShown(), "Epitaph's own confirmation dialog opens")
    EpitaphDialog.accept._script_OnClick(EpitaphDialog.accept)
    check(#A.ns:SortedDeaths() == before - 1, "row deletion works")

    -- banner lock toggle from settings
    A.ns:ShowPage("settings")
    A.ns:UnlockBanner()
    check(A.ns:IsBannerUnlocked(), "banner unlocked from settings")
    A.ns:LockBanner()
    check(not A.ns:IsBannerUnlocked(), "banner locked again")
    A.ns:ShowTestBanner()

    Epitaph_OnAddonCompartmentClick()
    check(not EpitaphMainFrame:IsShown(), "addon drawer button toggles the window")
end

run(false)
EpitaphMainFrame = nil
run(true)
print("ui tests passed")
