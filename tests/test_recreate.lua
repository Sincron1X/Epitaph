-- A character dies, is deleted, and a new one is created with the same name.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN"); A.runTimers()
SlashCmdList.EPITAPH("start")
A.fire("PLAYER_DEAD"); A.runTimers()
check(A.ns:GetRun().status == "dead", "first character died")

-- Same saved data (same name), but a brand new character GUID.
local savedChar, savedDB = EpitaphCharDB, EpitaphDB
arg = { ".", "Alice" }
local B = dofile("tests/harness.lua")
function UnitGUID() return "Player-1234-0NEWCHAR" end
EpitaphCharDB, EpitaphDB = savedChar, savedDB
B.fire("ADDON_LOADED", "Epitaph")
B.fire("PLAYER_LOGIN"); B.runTimers()
check(B.ns:GetRun() == nil, "new character with the same name starts without a run")
check(#B.ns.db.graveyard == 1 and B.ns.db.graveyard[1].status == "dead", "old run archived in the graveyard")
check(B.ns.db.graveyard[1].name == "Alice", "archived run keeps the name")
SlashCmdList.EPITAPH("start")
check(B.ns:IsRunActive(), "new character can start a run")
check(B.ns:GetRun().guid == "Player-1234-0NEWCHAR", "new run bound to the new GUID")

-- Unknown GUID (very early in loading): no reset.
function UnitGUID() return nil end
check(B.ns:IsRunActive(), "no reset while the GUID is not known yet")
print("recreate tests passed")
