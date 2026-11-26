-- WoW: Forever: UnitName("player") = "Sonnino", but messages arrive from
-- "Sonnino Pira". Seen in game with /ep diag: "last name mismatch: Sonnino vs Sonnino Pira".
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Sonnino" }
local A = dofile("tests/harness.lua")
function UnitName() return "Sonnino" end
local sent = {}
C_ChatInfo.SendAddonMessage = function(_, msg, chatType) sent[#sent + 1] = { msg = msg, chatType = chatType } return 0 end
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()

-- 1. The friend's death: written as "Dd", sent by "Dd Dire".
local friend = "D^1^0FFFFFFF-1795690000^Dd^1^MAGE^Undead^^Valle di Rovotorto^1434^500^500^Scarlet Initiate^^^^60^^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", friend, "PARTY", "Dd Dire")
local d = A.ns:GetDeath("0FFFFFFF-1795690000")
check(d ~= nil, "friend's death accepted (first name in message, full name as sender)")
check(d.name == "Dd Dire", "stored under the full name: " .. tostring(d and d.name))
check(A.ns.lastBanner and A.ns.lastBanner.shown and A.ns.lastBanner.name == "Dd Dire", "banner shown for the friend")

-- 2. A stranger with the same first name cannot announce Dd Dire's death...
local fake = "D^1^0FFFFFFF-1795690001^Dd Dire^1^MAGE^Undead^^X^1^500^500^Wolf^^^^60^^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", fake, "CHANNEL", "Dd Rossi")
check(A.ns:GetDeath("0FFFFFFF-1795690001") == nil, "'Dd Rossi' cannot announce 'Dd Dire'")
-- ...nor one under a bare first name that is not theirs
local fake2 = "D^1^0FFFFFFF-1795690002^Mario^1^MAGE^Undead^^X^1^500^500^Wolf^^^^60^^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", fake2, "CHANNEL", "Dd Rossi")
check(A.ns:GetDeath("0FFFFFFF-1795690002") == nil, "a first name must match the sender's first name")

-- 3. My own message echoes back under my full name: learn it, do not record it twice.
check(A.ns.PlayerName() == "Sonnino", "before the echo, only the first name is known")
A.ns:Ping()
local echo = sent[#sent].msg
A.fire("CHAT_MSG_ADDON", "EPITAPH", echo, "CHANNEL", "Sonnino Pira")
check(A.ns.PlayerName() == "Sonnino Pira", "full name learned from the echo")
check(A.ns.char.fullName == "Sonnino Pira", "full name saved for this character")

-- 4. Now my death goes out under the full name, and the echo is ignored.
SlashCmdList.EPITAPH("start")
local before = #sent
A.fire("PLAYER_DEAD"); A.runTimers()
local dmsg
for i = before + 1, #sent do if sent[i].msg:sub(1, 2) == "D^" then dmsg = sent[i].msg end end
check(dmsg and dmsg:find("^D%^1%^[^%^]+%^Sonnino Pira%^"), "my death carries my full name")
local n = 0 for _ in pairs(A.ns.db.deaths) do n = n + 1 end
A.fire("CHAT_MSG_ADDON", "EPITAPH", dmsg, "CHANNEL", "Sonnino Pira")
local n2 = 0 for _ in pairs(A.ns.db.deaths) do n2 = n2 + 1 end
check(n == n2, "own death echo not recorded twice")

-- 5. The friend, on his client, accepts it.
arg = { ".", "Dd" }
local B = dofile("tests/harness.lua")
function UnitName() return "Dd" end
EpitaphDB, EpitaphCharDB = nil, nil
B.fire("ADDON_LOADED", "Epitaph"); B.fire("PLAYER_LOGIN"); B.runTimers()
B.fire("CHAT_MSG_ADDON", "EPITAPH", dmsg, "PARTY", "Sonnino Pira")
check(B.ns.lastBanner and B.ns.lastBanner.shown and B.ns.lastBanner.name == "Sonnino Pira", "friend sees my banner")

-- 6. A saved full name from another character is not reused.
EpitaphCharDB = { fullName = "Someone Else" }
arg = { ".", "Dd" }
local C = dofile("tests/harness.lua")
function UnitName() return "Dd" end
EpitaphCharDB = { fullName = "Someone Else" }
C.fire("ADDON_LOADED", "Epitaph")
check(C.ns.PlayerName() == "Dd", "stale full name ignored")
print("full name tests passed")
