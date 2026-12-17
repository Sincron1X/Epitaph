-- 1.3.0: official Hardcore realms (WoW: Forever 1.60.2).
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil

-- 1. Official Hardcore character: the run starts on its own, never "late".
arg = { ".", "Hc" }
local A = dofile("tests/harness.lua")
function UnitLevel() return 4 end
C_GameRules = { IsHardcoreActive = function() return true end }
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
local run = A.ns:GetRun()
check(run and run.status == "alive" and run.official, "run started automatically on an official Hardcore character")
check(run.late == false, "not marked as a late start")
check(A.ns:IsOfficialHardcore() == true, "official Hardcore detected")
local api = A.ns:HardcoreApiSurvey()
check(#api >= 1 and api[1] == "C_GameRules.IsHardcoreActive()", "API survey lists what the client offers")
SlashCmdList.EPITAPH("diag")

-- 2. Normal realm with the API present: nothing starts on its own.
arg = { ".", "Norm" }
local B = dofile("tests/harness.lua")
EpitaphDB, EpitaphCharDB = nil, nil
C_GameRules = { IsHardcoreActive = function() return false end }
B.fire("ADDON_LOADED", "Epitaph"); B.fire("PLAYER_LOGIN"); B.runTimers()
check(B.ns:GetRun() == nil, "no automatic run on a normal realm")
check(B.ns:IsOfficialHardcore() == false, "normal realm answered false")

-- 3. Client without any known call (today's live game): unknown, no change.
arg = { ".", "Live" }
local C = dofile("tests/harness.lua")
EpitaphDB, EpitaphCharDB = nil, nil
C_GameRules = nil
C.fire("ADDON_LOADED", "Epitaph"); C.fire("PLAYER_LOGIN"); C.runTimers()
check(C.ns:IsOfficialHardcore() == nil and C.ns:GetRun() == nil, "no known call: self-imposed mode as before")

-- 4. A call that errors is treated as unknown, not as a crash.
C_GameRules = { IsHardcoreActive = function() error("not available") end }
check(C.ns:IsOfficialHardcore() == nil, "an erroring call is ignored")
C_GameRules = nil
print("hardcore tests passed")
