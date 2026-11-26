-- A failure while reading the death (recap, location, a listener) must not
-- stop the death from being recorded, broadcast and shown.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
function geterrorhandler() return function() end end
A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN")
A.runTimers()
SlashCmdList.EPITAPH("start")

C_DeathRecap.GetRecapEvents = function() return { { sourceName = setmetatable({}, { __tostring = function() error("secret!") end }) } } end
C_Map.GetBestMapForUnit = function() error("map exploded") end
A.ns:Listen("DEATH_ADDED", function() error("listener exploded") end)
A.ns.SafeText = (function(orig)
    return function(v, n) if type(v) == "table" then error("bad text") end return orig(v, n) end
end)(A.ns.SafeText)

local before = #A.sent
A.fire("PLAYER_DEAD")
A.runTimers()
local t = A.ns.deathTrace
check(t and t.recorded == true, "death recorded despite errors")
check(t.broadcast == true, "death broadcast despite errors")
check(t.banner == true, "banner shown despite errors")
local yelled = false
for i = before + 1, #A.sent do if A.sent[i].msg:sub(1, 2) == "D^" then yelled = true end end
check(yelled, "a D message actually went out")
check(#A.ns.errors >= 2, "errors kept for /ep diag (" .. #A.ns.errors .. ")")
check(not A.ns:IsRunActive(), "run ended")
SlashCmdList.EPITAPH("diag")

-- second death on the same character: not announced, and diag says why
A.fire("PLAYER_DEAD")
check(A.ns.deathTrace.skipped == "no active run", "dead run: later deaths are not announced")
print("death guard tests passed")
