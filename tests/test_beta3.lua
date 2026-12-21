-- 1.3.0-beta3: official realm adaptations, "Here lies...", Mak'gora.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil

------------------------------------------------------------------------------
-- 1. "Here lies..." on a normal realm
------------------------------------------------------------------------------
arg = { ".", "Walker" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
check(A.ns.db.settings.graves == true, "grave markers on by default")
-- player stands at 0.4321, 0.5678 on map 1434 (harness)
local shown = {}
local realMarker = A.ns.ShowGraveMarker
A.ns.ShowGraveMarker = function(_, rec) shown[#shown + 1] = rec end
A.ns:AddDeath({ id = "0G000001-1795000001", name = "Sonnino Pira", class = "WARLOCK", level = 23,
    mapID = 1434, x = 0.4323, y = 0.5679, epitaph = "Should have stayed in Deathknell.", at = time() - 9000, ts = time() - 9000 })
A.ns:AddDeath({ id = "0G000002-1795000002", name = "Far Away", level = 10, mapID = 1434, x = 0.60, y = 0.20, at = time() - 9000, ts = time() - 9000 })
A.ns:CheckGraves()
check(#shown == 1 and shown[1].name == "Sonnino Pira", "standing on a grave shows who lies there")
A.ns:CheckGraves()
check(#shown == 1, "the same grave stays quiet for a while")
-- real marker renders without errors
local ns = A.ns
local okShow, err = pcall(function() realMarker(ns, { id = "x", name = "Eva", level = 12, killer = "Murloc" }) end)
if not okShow then print(err) end
check(okShow and ns.lastGrave == "x", "the inscription renders")
-- map size known: radius in yards (12 yards on a 4000 yard wide map = 0.003)
C_Map.GetMapWorldSize = function() return 4000, 2700 end
shown = {}
A.ns.ShowGraveMarker = function(_, rec) shown[#shown + 1] = rec end
A.ns:AddDeath({ id = "0G000003-1795000003", name = "Close", level = 5, mapID = 1434, x = 0.4321 + 0.0025, y = 0.5678,
    at = time() - 9000, ts = time() - 9000 })
A.ns:AddDeath({ id = "0G000004-1795000004", name = "TooFar", level = 5, mapID = 1434, x = 0.4321 + 0.0040, y = 0.5678,
    at = time() - 9000, ts = time() - 9000 })
A.ns:CheckGraves()
check(#shown == 1 and shown[1].name == "Close", "10 yards away counts, 16 yards does not")
A.ns.db.settings.graves = false
A.ns:AddDeath({ id = "0G000005-1795000005", name = "Hidden", level = 5, mapID = 1434, x = 0.4321, y = 0.5678,
    at = time() - 9000, ts = time() - 9000 })
shown = {}
A.ns:CheckGraves()
check(#shown == 0, "turned off: no inscriptions")
C_Map.GetMapWorldSize = nil

------------------------------------------------------------------------------
-- 2. Official Hardcore realm
------------------------------------------------------------------------------
arg = { ".", "Sonnino" }
local B = dofile("tests/harness.lua")
EpitaphDB, EpitaphCharDB = nil, nil
function UnitName() return "Sonnino" end
C_GameRules = { IsHardcoreActive = function() return true end }
C_PlayerInfo = { IsSelfFoundActive = function() return true end }
local level = 5
function UnitLevel() return level end
B.fire("ADDON_LOADED", "Epitaph"); B.fire("PLAYER_LOGIN"); B.runTimers()
local run = B.ns:GetRun()
check(run and run.official and B.ns:IsOfficial(), "official run")
check(B.ns:IsSelfFound() == true, "Self-Found detected")
check(B.ns:IsConfirmed({ id = "z", witnesses = {} }), "deaths count as confirmed on official realms")
local before = #B.sent
level = 10
B.fire("PLAYER_LEVEL_UP", 10)
local guildLevel
for i = before + 1, #B.sent do if B.sent[i].msg:find("^A%^1%^level%^") then guildLevel = true end end
check(not guildLevel, "no level-10 guild toast: the game has an achievement for it")
-- Undying with the official title
level = 60
before = #B.sent
B.fire("PLAYER_LEVEL_UP", 60); B.runTimers()
local v
for i = before + 1, #B.sent do if B.sent[i].msg:find("^V%^") then v = B.sent[i].msg end end
check(v and v:find("%^1%^1$"), "Undying message carries official and Self-Found")
local own = B.ns:UndyingList()[1]
check(own.official and own.selfFound and B.ns:UndyingTitle(own) == "the Lone Survivor", "Self-Found earns the Lone Survivor")
check(B.ns.lastBanner and B.ns.lastBanner.shown, "gold banner shown")
-- someone else's official Undying, not Self-Found
B.fire("CHAT_MSG_ADDON", "EPITAPH", "V^1^Dd^60^MAGE^Undead^^1^1^^0^^" .. time() .. "^1^", "CHANNEL", "Dd Dire")
local dd
for _, e in ipairs(B.ns:UndyingList()) do if e.name == "Dd Dire" then dd = e end end
check(dd and dd.official and not dd.selfFound and B.ns:UndyingTitle(dd) == "the Undying", "other player is now the Undying")

------------------------------------------------------------------------------
-- 3. Mak'gora
------------------------------------------------------------------------------
local toasts = {}
B.ns.Print = function(_, fmt, ...) toasts[#toasts + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
check(B.ns:IsMakgoraDeath({ byPlayer = true }) == true, "killed by a player without /pvp: Duel to the Death")
check(not B.ns:IsMakgoraDeath({ byPlayer = true, pvpFlagged = true }), "flagged for PvP: open PvP, not a duel")
check(not B.ns:IsMakgoraDeath({ killer = "Wolf" }), "killed by a creature: not a duel")
-- I lose a duel: the run is mine, a player kills me, I am not flagged
C_DeathRecap.GetRecapEvents = function()
    return { { sourceName = "Grosh Vane", sourceGUID = "Player-1234-0ABCDEF1", spellName = "Mortal Strike", amount = 400 } }
end
function UnitIsPVP() return false end
before = #B.sent
B.fire("PLAYER_DEAD"); B.runTimers()
local m
for i = before + 1, #B.sent do if B.sent[i].msg:find("^M%^") then m = B.sent[i].msg end end
check(m and m:find("^M%^1%^Grosh Vane%^Sonnino%^60%^"), "my Duel to the Death is announced (" .. tostring(m) .. ")")
-- two duels heard from others: Grosh wins twice, Ana once
B.fire("CHAT_MSG_ADDON", "EPITAPH", "M^1^Grosh Vane^Pip^31^ROGUE^" .. (time() - 50), "CHANNEL", "Pip Lo")
B.fire("CHAT_MSG_ADDON", "EPITAPH", "M^1^Ana Ri^Bo^40^MAGE^" .. (time() - 40), "CHANNEL", "Bo Ka")
B.fire("CHAT_MSG_ADDON", "EPITAPH", "M^1^Grosh Vane^Fake^40^MAGE^" .. (time() - 30), "CHANNEL", "Someone Else")
local ranking = B.ns:DuelRanking()
check(#ranking == 2 and ranking[1].name == "Grosh Vane" and ranking[1].wins == 2, "Grosh leads with two ears")
check(ranking[2].name == "Ana Ri" and ranking[2].wins == 1, "Ana second")
local heard
for _, t in ipairs(toasts) do if t:find("Duel to the Death: Ana Ri defeated Bo") then heard = true end end
check(heard, "duels heard from others are announced")

C_GameRules, C_PlayerInfo = nil, nil
print("beta3 tests passed")
