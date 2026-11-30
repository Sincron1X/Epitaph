-- 1.1.0: death screenshot, "while you were away" summary, name fix in sync.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Sonnino" }
local A = dofile("tests/harness.lua")
function UnitName() return "Sonnino" end
local shots = 0
function Screenshot() shots = shots + 1 end
local toasts = {}
EpitaphDB = { lastSeen = time() - 3 * 3600 } -- last seen three hours ago
A.fire("ADDON_LOADED", "Epitaph")
A.ns.Print = function(_, fmt, ...) toasts[#toasts + 1] = string.format(fmt, ...) end
check(A.ns.db.settings.deathScreenshot == true, "death screenshot on by default")

-- login: the request goes out, others answer with deaths from while we were away
A.fire("PLAYER_LOGIN")
local now = time()
local function reply(id, name, killer, ago)
    local f = "R^1^Sonnino Pira^" .. id .. "-" .. (now - ago) .. "^" .. name ..
        "^20^MAGE^Human^^Duskwood^1431^500^500^" .. killer .. "^^^^60^^^^^2"
    A.fire("CHAT_MSG_ADDON", "EPITAPH", f, "CHANNEL", "Helper Person")
end
A.ns:RequestHistory()
reply("0A000001", "Anna", "Stitches", 3600)
reply("0A000002", "Bruno", "Stitches", 1800)
reply("0A000003", "Carla", "Wolf", 600)
reply("0A000004", "Dario", "Ogre", 5 * 3600) -- before we left: not part of the summary
A.runTimers()
local count, top, n = A.ns:AwaySummary()
check(count == 3, "three deaths while away (got " .. tostring(count) .. ")")
check(top == "Stitches" and n == 2, "deadliest creature is Stitches (2)")
local found
for _, t in ipairs(toasts) do if t:find("While you were away, 3 players fell. Deadliest: Stitches %(2%)") then found = true end end
check(found, "summary notice shown")
check(A.ns.db.lastSeen and A.ns.db.lastSeen >= now, "last seen updated at login")

-- own death: screenshot after the banner
SlashCmdList.EPITAPH("start")
A.fire("PLAYER_DEAD"); A.runTimers()
check(shots == 1 and A.ns.deathTrace.screenshot == true, "screenshot taken on death")

-- turned off: no screenshot
arg = { ".", "Other" }
local B = dofile("tests/harness.lua")
EpitaphDB, EpitaphCharDB = nil, nil
B.fire("ADDON_LOADED", "Epitaph"); B.fire("PLAYER_LOGIN"); B.runTimers()
B.ns.db.settings.deathScreenshot = false
SlashCmdList.EPITAPH("start")
shots = 0
B.fire("PLAYER_DEAD"); B.runTimers()
check(shots == 0, "no screenshot when turned off")

-- first login ever: no summary
check(B.ns:AwaySummary() == 0, "no summary on a first login")
print("1.1.0 tests passed")
