-- Scenario: Alice starts a run, says something, dies. Bob (another client)
-- receives the broadcast, records it, and confirms as a witness.
package.path = "tests/?.lua;" .. package.path
local dir = "."

local function check(cond, msg)
    if not cond then error("FAIL: " .. msg, 2) end
    print("ok - " .. msg)
end

-- Alice ---------------------------------------------------------------
arg = { dir, "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN")
A.runTimers()
SlashCmdList.EPITAPH("start")
check(A.ns:IsRunActive(), "run started")

A.fire("CHAT_MSG_SAY", "pulling one more, easy ^|cff", "Alice", nil, nil, nil, nil, nil, nil, nil, nil, nil, UnitGUID("player"))
A.fire("PLAYER_DEAD")
A.runTimers()
check(not A.ns:IsRunActive(), "run ended on death")
local deaths = A.ns:SortedDeaths()
check(#deaths == 1, "own death recorded")
local d = deaths[1]
check(d.killer == "Bloodscalp Berserker", "killer from recap: " .. tostring(d.killer))
check(d.topDamage == "Bloodscalp Mystic", "top damage source")
check(d.npcID == 597, "killer NPC id from recap GUID: " .. tostring(d.npcID))
check(d.lastWords == "pulling one more, easy cff", "last words sanitized: " .. tostring(d.lastWords))
check(#A.sent >= 2, "death broadcast on channel and guild")
local msg
for _, m in ipairs(A.sent) do if m.msg:sub(1, 2) == "D^" then msg = m.msg break end end
check(#msg <= 255, "message fits in 255 bytes (" .. #msg .. ")")
print("   wire: " .. msg)

-- Bob -----------------------------------------------------------------
local sentByAlice = msg
local aliceId = d.id
arg = { dir, "Bob" }
local B = dofile("tests/harness.lua")
B.fire("ADDON_LOADED", "Epitaph")
B.fire("PLAYER_LOGIN")
B.runTimers()
B.fire("CHAT_MSG_ADDON", "EPITAPH", sentByAlice, "CHANNEL", "Alice-Realm")
local bd = B.ns:GetDeath(aliceId)
check(bd ~= nil, "Bob recorded Alice's death")
check(bd.level == 23 and bd.class == "WARRIOR" and bd.zone == "Valle di Rovotorto", "fields decoded")
check(math.abs(bd.x - 0.432) < 0.001, "coordinates decoded")
check(bd.npcID == 597, "NPC id decoded by the receiver")
check(bd.witnesses["Bob"], "Bob is a witness (same map, close by)")
local confirm
for _, m in ipairs(B.sent) do if m.msg:sub(1, 2) == "C^" then confirm = m.msg end end
check(confirm == "C^1^" .. aliceId, "confirm message sent")

-- Spoof: Carl announces a death with Alice's name -> rejected
B.fire("CHAT_MSG_ADDON", "EPITAPH", sentByAlice:gsub("^D%^1%^[^%^]+", "D^1^fake-1"), "CHANNEL", "Carl")
check(B.ns:GetDeath("fake-1") == nil, "death announced by someone else is rejected")

-- Witness confirmations reach Alice (switch the shared stubs back to Alice)
function UnitName() return "Alice" end
A.fire("CHAT_MSG_ADDON", "EPITAPH", confirm, "CHANNEL", "Bob")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "C^1^" .. aliceId, "CHANNEL", "Dana")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "C^1^" .. aliceId, "CHANNEL", "Eve")
check(A.ns:IsConfirmed(A.ns:GetDeath(aliceId)), "Alice's death confirmed by 3 witnesses")

-- Long last words still fit
local long = {}
for i = 1, 60 do long[i] = "è" end
local rec = { id = "X-1", name = "Ünïcødé", level = 60, class = "PRIEST", race = "Scourge",
    guild = string.rep("G", 24), zone = string.rep("Z", 32), mapID = 1434, x = 0.5, y = 0.5,
    killer = string.rep("K", 32), spell = string.rep("S", 32), played = 9999999, alive = 9999999,
    lastWords = table.concat(long) }
local captured = {}
C_ChatInfo.SendAddonMessage = function(_, m) captured[#captured + 1] = m end
A.ns:BroadcastDeath(rec)
local big = captured[1]
check(big ~= nil, "worst-case message was built")
check(#big <= 255, "worst-case message trimmed to " .. #big .. " bytes")
check(not big:find("[\192-\255]$"), "no broken UTF-8 at the end")

SlashCmdList.EPITAPH("stats")
SlashCmdList.EPITAPH("test")
print("all tests passed")

-- SlashCmdList is shared between the simulated clients: the last loaded (Bob) owns it.
SlashCmdList.EPITAPH("clear")
check(#B.ns:SortedDeaths() > 0, "clear without confirm does nothing")
SlashCmdList.EPITAPH("clear confirm")
check(#B.ns:SortedDeaths() == 0, "clear confirm empties the log")
A.ns:ClearDeaths()
-- Shared stubs now answer as Bob: point them back at Alice before reading her run.
function UnitGUID() return "Player-1234-0AAAAAAA" end
check(A.ns:GetRun().status == "dead", "run status untouched by clear")
print("clear tests passed")
