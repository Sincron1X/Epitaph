-- Minimal WoW API stubs to exercise Epitaph's logic outside the game (Lua 5.1).
local ADDON_DIR = arg[1]
local myName = arg[2] or "Alice"

local registered, timers, sent = {}, {}, {}
local frameMT = {}
local CHILD = { CreateAnimationGroup = 1, CreateAnimation = 1, CreateTexture = 1, CreateFontString = 1, CreateLine = 1 }
frameMT.__index = function(t, k)
    return function(self, ...)
        if k == "RegisterEvent" then registered[(...)] = true
        elseif k == "SetScript" then rawset(self, "_script_" .. (...), select(2, ...))
        elseif k == "GetScript" then return rawget(self, "_script_" .. (...))
        elseif k == "GetPoint" then return "TOP", nil, "TOP", 12.4, -200.6
        elseif k == "IsShown" or k == "IsVisible" then return rawget(self, "_shown") or false
        elseif k == "Show" then rawset(self, "_shown", true)
        elseif k == "Hide" then rawset(self, "_shown", false)
        elseif k == "SetShown" then rawset(self, "_shown", (...) and true or false)
        elseif k == "IsEnabled" then return true
        elseif k == "IsMouseOver" then return false
        elseif k == "GetText" then return rawget(self, "_text")
        elseif k == "SetText" then rawset(self, "_text", (...))
        elseif k == "GetStringWidth" or k == "GetWidth" or k == "GetHeight" then return 100
        elseif CHILD[k] then return setmetatable({}, frameMT)
        end
    end
end
local mainFrame
function CreateFrame(kind, name, parent)
    local f = setmetatable({ _type = kind }, frameMT)
    if not mainFrame then mainFrame = f end
    if name then _G[name] = f end
    return f
end
UIParent = setmetatable({}, frameMT)
UISpecialFrames = {}
SlashCmdList = {}
StaticPopupDialogs = {}
POPUPS = {}
function StaticPopup_Show(which, text, _, data) POPUPS[#POPUPS + 1] = { which = which, text = text, data = data } end
YES, NO = "Si", "No"
GameTooltip = setmetatable({}, frameMT)
function IsShiftKeyDown() return false end
function HideUIPanel() end
ChatFontNormal = {}
SAVE, CANCEL = "Salva", "Annulla"
function hooksecurefunc() end
function UnitIsPlayer() return false end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
WorldMapFrame = setmetatable({ OnMapChanged = function() end }, frameMT)
WorldMapFrame.ScrollContainer = setmetatable({ Child = setmetatable({}, frameMT) }, frameMT)
WorldMapFrame.GetCanvas = function(self) return self.ScrollContainer.Child end
WorldMapFrame.GetMapID = function() return 1434 end
CHAT = {}
function SendChatMessage(msg, chatType) CHAT[#CHAT + 1] = { msg = msg, chatType = chatType } end
CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 } }
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
EpitaphDB, EpitaphCharDB = nil, nil -- each simulated client has its own saved data
function tinsert(t, v) table.insert(t, v) end
function print(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end io.write(table.concat(t, " "), "\n") end
function geterrorhandler() return function(e) print("ERROR: " .. tostring(e)) end end
function GetLocale() return "itIT" end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function strsplit(sep, s, limit)
    local out, start = {}, 1
    while true do
        if limit and #out == limit - 1 then out[#out + 1] = s:sub(start) break end
        local i = s:find(sep, start, true)
        if not i then out[#out + 1] = s:sub(start) break end
        out[#out + 1] = s:sub(start, i - 1); start = i + 1
    end
    return unpack(out)
end
string.join = function(sep, ...) return table.concat({ ... }, sep) end
function tostringall(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end return unpack(t) end
function UnitName() return myName end
function UnitGUID() return "Player-1234-" .. (myName == "Alice" and "0AAAAAAA" or "0BBBBBBB") end
function UnitLevel() return 23 end
function UnitClass() return "Guerriero", "WARRIOR" end
function UnitRace() return "Orco", "Orc" end
function GetGuildInfo() return "Fangs" end
function GetRealZoneText() return "Valle di Rovotorto" end
function GetSubZoneText() return "" end
function UnitExists() return true end
function UnitCanAttack() return true end
function UnitIsDeadOrGhost() return false end
function IsInGuild() return true end
function IsInGroup() return false end
function IsInRaid() return false end
function GetTime() return os.time() end
time = os.time; date = os.date
function SecondsToTime(s) return s .. "s" end
function Ambiguate(n) return (n:gsub("%-.*$", "")) end
function GetChannelName() return 5 end
function JoinTemporaryChannel() end
function RequestTimePlayed() end
function PlaySound() end
SOUNDKIT = { RAID_WARNING = 8959 }
RAID_CLASS_COLORS = {}
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Guerriero" }
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
C_Map = {
    GetBestMapForUnit = function() return 1434 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.4321, 0.5678 end } end,
}
C_DeathRecap = {
    GetRecapEvents = function()
        return {
            { sourceName = "Bloodscalp Berserker", sourceGUID = "Creature-0-1234-0-12-597-00001ABC", spellName = "Colpo mortale", amount = 120 },
            { sourceName = "Bloodscalp Mystic", spellName = "Fulmine", amount = 300 },
        }
    end,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() end,
    SendAddonMessage = function(prefix, msg, chatType, target)
        sent[#sent + 1] = { prefix = prefix, msg = msg, chatType = chatType }
    end,
}

-- Load the addon in TOC order.
local ns = {}
-- Load files in the exact order of the .toc
local files = {}
for line in io.lines(ADDON_DIR .. "/Epitaph.toc") do
    if line:match("%.lua%s*$") and not line:match("^#") then
        files[#files + 1] = (line:gsub("\\", "/"):gsub("%s+$", ""))
    end
end
for _, f in ipairs(files) do
    local chunk = assert(loadfile(ADDON_DIR .. "/" .. f))
    chunk("Epitaph", ns)
end

local function fire(event, ...)
    mainFrame._script_OnEvent(mainFrame, event, ...)
end
local function runTimers()
    while #timers > 0 do local t = table.remove(timers, 1); t() end
end

return { ns = ns, fire = fire, runTimers = runTimers, sent = sent, registered = registered }
