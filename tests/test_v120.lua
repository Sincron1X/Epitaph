-- 1.2.0: Undying at the level cap, Hall of the Undying, survival hours.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Sonnino" }
local A = dofile("tests/harness.lua")
function UnitName() return "Sonnino" end
local level = 1
function UnitLevel() return level end
local toasts = {}
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
A.ns.Print = function(_, fmt, ...) toasts[#toasts + 1] = string.format(fmt, ...) end
SlashCmdList.EPITAPH("start")
local run = A.ns:GetRun()
check(run and run.status == "alive" and not run.late, "run started at level 1")

-- survival hours: 25 hours of play -> 10 and 24 marked, only 24 announced
A.ns.CurrentPlayed = function() return 25 * 3600 end
local before = #A.sent
A.ns:CheckSurvivalHours()
check(run.hours[10] and run.hours[24] and not run.hours[48], "10 and 24 hours reached, 48 not yet")
local hoursToasts = 0
for _, t in ipairs(toasts) do if t:find("hours of play") then hoursToasts = hoursToasts + 1 end end
check(hoursToasts == 1 and toasts[#toasts]:find("^24 hours"), "only the highest milestone is announced")
local guildHours
for i = before + 1, #A.sent do if A.sent[i].msg:find("^A%^1%^hours%^") then guildHours = A.sent[i].msg end end
check(guildHours and guildHours:find("%^24$"), "guildmates told about 24 hours")
A.ns:CheckSurvivalHours()
local again = 0
for _, t in ipairs(toasts) do if t:find("hours of play") then again = again + 1 end end
check(again == 1, "no repeat")

-- reaching 60 alive
level = 60
before = #A.sent
A.fire("PLAYER_LEVEL_UP", 60)
A.runTimers()
check(run.undyingAt ~= nil and A.ns:IsUndying(), "run is Undying")
check(run.status == "alive", "run stays alive: a later death still counts")
local v, guildLevel60
for i = before + 1, #A.sent do
    local m = A.sent[i].msg
    if m:find("^V%^") then v = v or m end
    if m:find("^A%^1%^level%^") then guildLevel60 = m end
end
check(v and v:find("^V%^1%^Sonnino%^60%^WARRIOR%^Orc%^"), "Undying announced to everyone")
check(not guildLevel60, "no separate 'reached level 60' guild toast")
check(A.ns.lastBanner and A.ns.lastBanner.shown, "own gold banner shown")
local hall = A.ns:UndyingList()
check(#hall == 1 and hall[1].own and hall[1].played == 25 * 3600, "own entry in the Hall with play time")
A.fire("PLAYER_LEVEL_UP", 60)
check(#A.ns:UndyingList() == 1, "not announced twice")

-- someone else: first name in the message, full name as sender
local now = time()
local msg = "V^1^Dd^60^MAGE^Undead^Fangs^864000^302400^AM^0^^" .. now
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg, "CHANNEL", "Dd Dire")
hall = A.ns:UndyingList()
local dd
for _, e in ipairs(hall) do if e.name == "Dd Dire" then dd = e end end
check(#hall == 2 and dd and dd.played == 302400, "other player's Undying stored under the full name")
check(A.ns.lastBanner and A.ns.lastBanner.shown and A.ns.lastBanner.name == "Dd Dire", "gold banner for the other player")
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg, "YELL", "Dd Dire")
check(#A.ns:UndyingList() == 2, "duplicate copy ignored")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "V^1^Dd Dire^60^MAGE^Undead^^1^1^^0^^" .. (now + 5), "CHANNEL", "Dd Rossi")
check(#A.ns:UndyingList() == 2, "nobody can claim someone else's Undying")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "V^1^Eva^42^MAGE^Undead^^1^1^^0^^" .. (now + 9), "CHANNEL", "Eva Bianchi")
check(#A.ns:UndyingList() == 2, "below the cap is not Undying")

-- banners off: Undying banners off too
A.ns.db.settings.banner = false
A.fire("CHAT_MSG_ADDON", "EPITAPH", "V^1^Fred^60^ROGUE^Human^^1^1^^0^^" .. (now + 20), "CHANNEL", "Fred Neri")
check(#A.ns:UndyingList() == 3 and not A.ns.lastBanner.shown, "with banners off it is stored but not shown")

-- catch-up at login for a character that hit 60 before 1.2.0
arg = { ".", "Gianni" }
local B = dofile("tests/harness.lua")
function UnitName() return "Gianni" end
function UnitLevel() return level end
EpitaphDB, EpitaphCharDB = nil, nil
level = 12
B.fire("ADDON_LOADED", "Epitaph"); B.fire("PLAYER_LOGIN"); B.runTimers()
SlashCmdList.EPITAPH("start")
level = 60
B.fire("PLAYER_LOGIN"); B.runTimers()
check(B.ns:IsUndying(), "reaching 60 while the addon was off is caught at login")
print("1.2.0 tests passed")
