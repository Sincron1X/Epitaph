local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
-- old saved setting migrates
EpitaphDB = { settings = { guildOnly = true } }
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
EpitaphDB = { settings = { guildOnly = true } }
A.fire("ADDON_LOADED", "Epitaph")
check(A.ns.db.settings.alertScope == "guild" and A.ns.db.settings.guildOnly == nil, "old 'guild only' setting migrated")
A.ns.db.settings.alertScope = "nearby"

local guildmate = { guild = "Fangs", mapID = 1, zone = "Far Away" }       -- my guild (harness guild = Fangs)
local here      = { guild = "Other", mapID = 1434, zone = "Somewhere" }   -- my map (harness map = 1434)
local hereName  = { guild = "Other", mapID = 9, zone = "Valle di Rovotorto" } -- my zone by name
local group     = { guild = "Other", mapID = 2, zone = "X", fromGroup = true }
local far       = { guild = "Other", mapID = 2, zone = "X" }
check(A.ns:InAlertScope(guildmate) and A.ns:InAlertScope(here) and A.ns:InAlertScope(hereName) and A.ns:InAlertScope(group),
    "guild & zone: guild, same map, same zone name and group all alert")
check(not A.ns:InAlertScope(far), "guild & zone: a death elsewhere stays silent")
A.ns.db.settings.alertScope = "guild"
check(A.ns:InAlertScope(guildmate) and A.ns:InAlertScope(group) and not A.ns:InAlertScope(here), "guild only")
A.ns.db.settings.alertScope = "all"
check(A.ns:InAlertScope(far), "everyone")

-- far deaths are still recorded
A.ns.db.settings.alertScope = "nearby"
A.fire("PLAYER_LOGIN"); A.runTimers()
local msg = "D^1^0BBBBBBB-1795680000^Bob^30^MAGE^Human^Other^Badlands^1418^500^500^Ogre^^^^0^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg, "CHANNEL", "Bob")
check(A.ns:GetDeath("0BBBBBBB-1795680000") ~= nil, "a far death without banner is still recorded")
check(A.ns.db.heat["0BBBBBBB-1795680000"] ~= nil, "and it feeds the hot zones")
SlashCmdList.EPITAPH("alerts guild")
check(A.ns.db.settings.alertScope == "guild", "/ep alerts guild")
A.ns:ShowPage("settings")
print("scope tests passed")
