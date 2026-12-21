local ADDON, ns = ...
local L = ns.L

local function OnOff(v)
    if v == "on" then return true elseif v == "off" then return false end
    return nil
end

local function SetFlag(key, label, value)
    local b = OnOff(value)
    if b == nil then return false end
    ns.db.settings[key] = b
    ns:Print(L.SETTING_SET, label, b and L.ON or L.OFF)
    ns:Fire("SETTINGS_CHANGED")
    return true
end

-- The only command output that goes to chat: the list of commands.
local function PrintHelp()
    ns:Chat("v" .. ns.VERSION)
    for _, line in ipairs(L.HELP) do print("  " .. line) end
end

-- Destructive commands ask in Epitaph's own dialog; "confirm" skips it.
local function Confirmed(arg, text, fn)
    if arg == "confirm" then fn() else ns.W.Confirm(text, fn) end
end

SLASH_EPITAPH1 = "/epitaph"
SLASH_EPITAPH2 = "/ep"
SlashCmdList.EPITAPH = function(input)
    if not ns.db then return end
    local raw = strtrim(input or "")
    local cmd, arg = strsplit(" ", raw:lower(), 2)
    local rawArg = select(2, strsplit(" ", raw, 2)) -- keeps the original case

    if cmd == "" or cmd == nil then
        ns:ToggleMain()
    elseif cmd == "help" then
        PrintHelp()
    elseif cmd == "epitaph" then
        if rawArg and rawArg ~= "" then ns:SetEpitaph(rawArg) else ns:PromptEpitaph() end
    elseif cmd == "start" then
        ns:StartRun()
    elseif cmd == "status" then
        ns:ShowPage("run")
    elseif cmd == "log" then
        ns:ToggleLog()
    elseif cmd == "guild" then
        ns:ToggleMain("guild")
    elseif cmd == "graveyard" or cmd == "grave" then
        ns:ToggleMain("graveyard")
    elseif cmd == "stats" then
        ns:ToggleMain("stats")
    elseif cmd == "settings" or cmd == "options" then
        ns:ToggleMain("settings")
    elseif cmd == "abandon" then
        Confirmed(arg, L.CONFIRM_ABANDON, function() ns:AbandonRun() end)
    elseif cmd == "clear" then
        Confirmed(arg, L.CONFIRM_CLEAR, function() ns:ClearDeaths(); ns:Print(L.LOG_CLEARED) end)
    elseif cmd == "reset" then
        Confirmed(arg, L.CONFIRM_RESET, function() ns:ResetRun() end)
    elseif cmd == "banner" then
        if not SetFlag("banner", "banner", arg) then PrintHelp() end
    elseif cmd == "sound" then
        if not SetFlag("sound", "sound", arg) then PrintHelp() end
    elseif cmd == "heatmap" then
        local b = OnOff(arg)
        if b == nil then PrintHelp() else
            ns:SetHeatmap(b)
            ns:Print(L.SETTING_SET, "heatmap", b and L.ON or L.OFF)
        end
    elseif cmd == "graves" then
        local b = OnOff(arg)
        if b == nil then PrintHelp() else
            ns.db.settings.graves = b
            ns:Print(L.SETTING_SET, "graves", b and L.ON or L.OFF)
            ns:Fire("SETTINGS_CHANGED")
        end
    elseif cmd == "radar" then
        local b = OnOff(arg)
        if b == nil then PrintHelp() else
            ns.db.settings.radar = b
            ns:Print(L.SETTING_SET, "radar", b and L.ON or L.OFF)
            ns:Fire("SETTINGS_CHANGED")
        end
    elseif cmd == "alerts" then
        if arg == "nearby" or arg == "guild" or arg == "all" then
            ns.db.settings.alertScope = arg
            ns:Print(L.SETTING_SET, "alerts", arg)
            ns:Fire("SETTINGS_CHANGED")
        else
            PrintHelp()
        end
    elseif cmd == "guildonly" then -- older shortcut
        local b = OnOff(arg)
        if b == nil then PrintHelp() else
            ns.db.settings.alertScope = b and "guild" or "nearby"
            ns:Print(L.SETTING_SET, "alerts", ns.db.settings.alertScope)
            ns:Fire("SETTINGS_CHANGED")
        end
    elseif cmd == "minlevel" then
        local n = tonumber(arg)
        if n and n >= 1 and n <= 60 then
            ns.db.settings.minLevel = math.floor(n)
            ns:Print(L.SETTING_SET, "minlevel", ns.db.settings.minLevel)
            ns:Fire("SETTINGS_CHANGED")
        else
            PrintHelp()
        end
    elseif cmd == "debug" then
        ns.db.settings.debug = not ns.db.settings.debug
        ns:Chat(L.SETTING_SET, "debug", ns.db.settings.debug and L.ON or L.OFF)
    elseif cmd == "move" or cmd == "unlock" then
        ns:UnlockBanner()
    elseif cmd == "lock" then
        ns:LockBanner()
    elseif cmd == "resetpos" then
        ns:ResetBannerPosition()
    elseif cmd == "test" then
        ns:ShowTestBanner()
    elseif cmd == "ping" then
        ns:Ping()
        ns:Print(L.PING_SENT)
    elseif cmd == "diag" then
        ns:PrintDiag()
    else
        PrintHelp()
    end
end
