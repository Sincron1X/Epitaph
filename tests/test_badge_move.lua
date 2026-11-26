local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
check(not EpitaphBadge:IsShown(), "no run: badge hidden")
SlashCmdList.EPITAPH("move")
check(A.ns:IsBannerUnlocked() and EpitaphBadge:IsShown(), "/ep move shows the badge for placement even without a run")
EpitaphBadge._script_OnDragStart(EpitaphBadge)
EpitaphBadge._script_OnDragStop(EpitaphBadge)
check(A.ns.db.settings.badgePos and A.ns.db.settings.badgePos.x == 12, "badge position saved after dragging")
SlashCmdList.EPITAPH("lock")
check(not EpitaphBadge:IsShown(), "locked: hidden again without a run")
SlashCmdList.EPITAPH("resetpos")
check(A.ns.db.settings.badgePos == nil and A.ns.db.settings.bannerPos == nil, "reset puts both back to default")
print("badge move tests passed")
