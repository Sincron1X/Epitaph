-- Forever-style rules: the server refuses CHANNEL addon messages. Two friends,
-- no guild, no group, in different zones, must still hear each other's deaths.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")

-- no guild, no group, CHANNEL refused (4 = InvalidChatType), Bob on the friends list
function IsInGuild() return false end
function GetGuildInfo() return nil end
local whispers = {}
C_ChatInfo.SendAddonMessage = function(prefix, msg, chatType, target)
    A.sent[#A.sent + 1] = { prefix = prefix, msg = msg, chatType = chatType, target = target }
    if chatType == "CHANNEL" then return 4 end
    if chatType == "WHISPER" then whispers[#whispers + 1] = target end
    return 0
end
C_FriendList = {
    GetNumFriends = function() return 2 end,
    GetFriendInfoByIndex = function(i)
        if i == 1 then return { name = "Bob", connected = true } end
        return { name = "Carl", connected = false }
    end,
}

A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN")
A.runTimers()
SlashCmdList.EPITAPH("start")
A.fire("PLAYER_DEAD")
A.runTimers()

local routes = {}
for _, s in ipairs(A.sent) do if s.msg:sub(1, 2) == "D^" then routes[s.chatType] = true end end
check(routes.YELL, "death is yelled for players nearby")
check(routes.WHISPER and #whispers == 1 and whispers[1] == "Bob", "death is whispered to online friends only")
check(not routes.GUILD, "no guild message without a guild")
check(not A.ns:HasChannel() and A.ns:IsRouteDead("CHANNEL"), "refused hidden channel is marked dead")

-- a second send no longer tries CHANNEL
local before = #A.sent
A.ns:Ping()
for i = before + 1, #A.sent do check(A.sent[i].chatType ~= "CHANNEL", "dead route skipped: " .. A.sent[i].chatType) end

-- Receiving side: Bob's death arrives by whisper and by yell, far away, no guild.
A.ns.db.settings.alertScope = "nearby"
local shown = {}
local orig = A.ns.ShowBanner
local msg = "D^1^0BBBBBBB-1795680000^Bob^30^MAGE^Human^^Badlands^1418^500^500^Ogre^^^^0^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg, "WHISPER", "Bob-Forever")
local rec = A.ns:GetDeath("0BBBBBBB-1795680000")
check(rec and rec.fromFriend, "friend's death received by whisper")
check(A.ns:InAlertScope(rec), "a friend's death alerts even in another zone")
A.ns.db.settings.alertScope = "guild"
check(A.ns:InAlertScope(rec), "friends count like guildmates in 'guild' scope")

-- the same message on another route is a duplicate, not a flood
local n = 0
for _ in pairs(A.ns.db.deaths) do n = n + 1 end
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg, "YELL", "Bob-Forever")
local n2 = 0
for _ in pairs(A.ns.db.deaths) do n2 = n2 + 1 end
check(n == n2, "duplicate copy ignored")

-- a yelled death from a stranger is nearby
local msg2 = "D^1^0CCCCCCC-1795680001^Dan^12^ROGUE^Human^^Badlands^1418^500^500^Ogre^^^^0^^^"
A.fire("CHAT_MSG_ADDON", "EPITAPH", msg2, "YELL", "Dan")
local r2 = A.ns:GetDeath("0CCCCCCC-1795680001")
A.ns.db.settings.alertScope = "nearby"
check(r2 and r2.nearby and A.ns:InAlertScope(r2), "yelled death alerts as nearby")
A.ns.db.settings.alertScope = "guild"
check(not A.ns:InAlertScope(r2), "but not in 'guild' scope")

-- ping / pong
A.sent[#A.sent + 1] = nil
local pongTo
C_ChatInfo.SendAddonMessage = function(_, m, chatType, target)
    if m:sub(1, 2) == "U^" then pongTo = target end
    return 0
end
A.fire("CHAT_MSG_ADDON", "EPITAPH", "T^1", "WHISPER", "Bob-Forever")
check(pongTo == "Bob-Forever", "ping answered with a whisper pong")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "U^1^YELL", "WHISPER", "Bob-Forever")
SlashCmdList.EPITAPH("diag")
print("route tests passed")
