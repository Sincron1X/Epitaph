-- Guild features: status sharing, announcements, optional guild chat.
local function check(cond, msg)
    if not cond then error("FAIL: " .. msg, 2) end
    print("ok - " .. msg)
end

local function lastSent(sent, kind)
    for i = #sent, 1, -1 do
        if sent[i].msg:sub(1, 2) == kind .. "^" then return sent[i] end
    end
end

-- Alice -------------------------------------------------------------------
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN")
A.runTimers()
local aliceSent = A.sent
CHAT = {}

check(A.ns.db.settings.guildChat == false, "guild chat is off by default")
SlashCmdList.EPITAPH("start")
local S1 = lastSent(aliceSent, "S")
local A1 = lastSent(aliceSent, "A")
check(S1 and S1.chatType == "GUILD", "status sent to guild: " .. (S1 and S1.msg or "-"))
check(A1 and A1.msg:find("^A%^1%^start%^Alice%^"), "start announcement sent: " .. (A1 and A1.msg or "-"))
check(#CHAT == 0, "nothing written in guild chat while the option is off")
check(A.ns.db.guildRuns["Alice"].status == "alive", "own status listed in the guild roster")

A.ns.db.settings.guildChat = true
A.fire("PLAYER_LEVEL_UP", 10)
A.runTimers()
local A2 = lastSent(aliceSent, "A")
check(A2.msg:find("^A%^1%^level%^Alice%^10%^"), "level 10 milestone announced")
check(#CHAT == 1 and CHAT[1].chatType == "GUILD" and CHAT[1].msg:find("^%[Epitaph%]"), "milestone written in guild chat: " .. (CHAT[1] and CHAT[1].msg or "-"))

A.fire("PLAYER_LEVEL_UP", 11)
A.runTimers()
check(#CHAT == 1, "no announcement for non-milestone levels")

A.fire("CHAT_MSG_SAY", "watch this", "Alice", nil, nil, nil, nil, nil, nil, nil, nil, nil, UnitGUID("player"))
A.fire("PLAYER_DEAD")
A.runTimers()
check(#CHAT == 2 and CHAT[2].msg:find("Bloodscalp Berserker") and CHAT[2].msg:find("watch this"),
    "death written in guild chat: " .. (CHAT[2] and CHAT[2].msg or "-"))
local S2 = lastSent(aliceSent, "S")
check(S2.msg:find("^S%^1%^Alice%^d%^"), "dead status sent to guild")

-- Bob ---------------------------------------------------------------------
arg = { ".", "Bob" }
local B = dofile("tests/harness.lua")
B.fire("ADDON_LOADED", "Epitaph")
B.fire("PLAYER_LOGIN")
B.runTimers()

B.fire("CHAT_MSG_ADDON", "EPITAPH", S1.msg, "GUILD", "Alice")
check(B.ns.db.guildRuns["Alice"] and B.ns.db.guildRuns["Alice"].status == "alive", "Bob sees Alice alive in the guild roster")
B.fire("CHAT_MSG_ADDON", "EPITAPH", S2.msg, "GUILD", "Alice")
check(B.ns.db.guildRuns["Alice"].status == "dead", "Bob sees Alice's death in the roster")

B.fire("CHAT_MSG_ADDON", "EPITAPH", S1.msg, "CHANNEL", "Alice")
check(B.ns.db.guildRuns["Alice"].status == "dead", "status from outside the guild channel is ignored")
B.fire("CHAT_MSG_ADDON", "EPITAPH", S1.msg, "GUILD", "Mallory")
check(B.ns.db.guildRuns["Mallory"] == nil, "status about someone else is rejected")

B.fire("CHAT_MSG_ADDON", "EPITAPH", A1.msg, "GUILD", "Alice") -- start toast must not crash
B.fire("CHAT_MSG_ADDON", "EPITAPH", "Q^1", "GUILD", "Carl")      -- Bob has no run: no reply
B.runTimers()

local roster = B.ns:GuildRoster()
check(#roster >= 1 and roster[1].name == "Alice", "roster lists guildmates of the current guild")

SlashCmdList.EPITAPH("guild")
check(EpitaphMainFrame:IsShown() and B.ns.db.settings.lastPage == "guild", "guild tab opens with /ep guild")
B.ns:ShowPage("settings")
print("guild tests passed")
