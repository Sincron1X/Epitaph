-- History sync: Bob logs in late and recovers deaths from Alice; Carl stands down.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil

local function client(name, guid)
    arg = { ".", name }
    local c = dofile("tests/harness.lua")
    c.fire("ADDON_LOADED", "Epitaph")
    return c
end
local function as(name, guid)
    _G.UnitName = function() return name end
    _G.UnitGUID = function() return "Player-1234-" .. guid end
end
local captured
local function capture()
    captured = {}
    C_ChatInfo.SendAddonMessage = function(_, msg, chatType) captured[#captured + 1] = { msg = msg, chatType = chatType } end
end

-- Alice knows three deaths that happened yesterday.
local A = client("Alice")
local DB_A = A.ns.db
local now = time()
local function death(id, name, at, w)
    DB_A.deaths[id] = { id = id, name = name, level = 30, class = "MAGE", zone = "Badlands", mapID = 1418,
        x = 0.5, y = 0.5, killer = "Ogre", ts = at, at = at, witnesses = w or {} }
end
death("AAA-" .. (now - 86400), "Dan", now - 86400, { x = true, y = true, z = true })
death("BBB-" .. (now - 80000), "Eve", now - 80000)
death("CCC-" .. (now - 10 * 86400), "Old", now - 10 * 86400) -- older than a week: never sent

-- Bob: empty log, asks for history.
local B = client("Bob")
local DB_B = B.ns.db
as("Bob", "0BBBBBBB"); capture()
B.ns:RequestHistory()
local req = captured[#captured].msg
check(req:match("^H%^1%^%d+$"), "history request sent: " .. req)

-- Alice receives the request (shared stubs: point them at Alice) and answers.
as("Alice", "0AAAAAAA"); capture()
local fireA = A.fire
fireA("CHAT_MSG_ADDON", "EPITAPH", req, "GUILD", "Bob")
B.runTimers() -- C_Timer is a shared stub: the last loaded client (Bob) owns the queue
local replies = {}
for _, m in ipairs(captured) do if m.msg:sub(1, 2) == "R^" then replies[#replies + 1] = m end end
check(#replies == 2, "Alice answers with the 2 deaths of the last week (" .. #replies .. ")")
check(replies[1].chatType == "GUILD", "reply goes back on the route of the request")
check(replies[1].msg:find("^R%^1%^Bob%^BBB%-"), "newest death first")

-- Carl also saw the request, but sees Alice's first reply before his timer fires.
local C = client("Carl")
as("Carl", "0CCCCCCC"); capture()
C.ns.db.deaths["BBB-" .. (now - 80000)] = { id = "BBB-" .. (now - 80000), name = "Eve", level = 30, ts = now - 80000, at = now - 80000, witnesses = {} }
C.fire("CHAT_MSG_ADDON", "EPITAPH", req, "GUILD", "Bob")
C.fire("CHAT_MSG_ADDON", "EPITAPH", replies[1].msg, "GUILD", "Alice")
C.runTimers()
local carlReplies = 0
for _, m in ipairs(captured) do if m.msg:sub(1, 2) == "R^" then carlReplies = carlReplies + 1 end end
check(carlReplies == 0, "Carl stands down: only one responder")

-- Bob receives the replies.
as("Bob", "0BBBBBBB"); capture()
for _, m in ipairs(replies) do B.fire("CHAT_MSG_ADDON", "EPITAPH", m.msg, "GUILD", "Alice") end
local dan = DB_B.deaths["AAA-" .. (now - 86400)]
local eve = DB_B.deaths["BBB-" .. (now - 80000)]
check(dan and eve, "Bob recovered both deaths")
check(DB_B.deaths["CCC-" .. (now - 10 * 86400)] == nil, "deaths older than a week are not sent")
check(dan.ts == now - 86400, "original death time kept (shown yesterday in the log)")
check(dan.relayed and dan.via == "Alice", "marked as recovered via Alice")
check(B.ns:IsConfirmed(dan) and not B.ns:IsConfirmed(eve), "witness count carried over")
B.fire("CHAT_MSG_ADDON", "EPITAPH", replies[1].msg, "GUILD", "Alice")
local n = 0 for _ in pairs(DB_B.deaths) do n = n + 1 end
check(n == 2, "duplicates ignored")

-- A reply cannot forge an announcement: R is never shown as a live death banner,
-- and live D messages still require name == sender (tested in test_flow).
B.ns:ShowPage("log")
print("sync tests passed")
