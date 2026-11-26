local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
local db = A.ns.db
db.myRuns["g1"] = { guid = "g1", name = "Test1", status = "dead", endedAt = 1, level = 5 }
db.myRuns["g2"] = { guid = "g2", name = "Test2", status = "abandoned", endedAt = 2, level = 3 }
SlashCmdList.EPITAPH("start")
A.fire("PLAYER_DEAD"); A.runTimers() -- current character falls: 3 gravestones
local deaths = 0 for _ in pairs(db.deaths) do deaths = deaths + 1 end
check(#A.ns:FallenRuns() == 3, "three gravestones")
A.ns:RemoveGravestone("g1")
check(#A.ns:FallenRuns() == 2, "single gravestone removed")
A.ns:Fire("RUN_CHANGED", A.ns:GetRun()) -- snapshot of the current (dead) character
check(#A.ns:FallenRuns() == 2, "removed gravestone does not come back")
A.ns:ClearGraveyard()
check(#A.ns:FallenRuns() == 0, "graveyard cleared")
A.ns:Fire("RUN_CHANGED", A.ns:GetRun())
check(#A.ns:FallenRuns() == 0, "current character's gravestone stays removed")
local after = 0 for _ in pairs(db.deaths) do after = after + 1 end
check(after == deaths and deaths > 0, "death log untouched")
check(A.ns:GetRun().status == "dead", "run status untouched")
A.ns:ShowPage("graveyard")
print("graveyard clear tests passed")
