arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph")
SlashCmdList.EPITAPH("move")
SlashCmdList.EPITAPH("test") -- queued while unlocked, must not crash
EpitaphBanner._script_OnDragStop(EpitaphBanner)
local p = A.ns.db.settings.bannerPos
assert(p and p.x == 12 and p.y == -201, "position saved and rounded")
SlashCmdList.EPITAPH("lock")
SlashCmdList.EPITAPH("resetpos")
assert(A.ns.db.settings.bannerPos == nil, "position reset")
print("move tests passed")
