local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- History sync: catch up on deaths that happened while you were offline.
--
--   H^proto^since                         "send me deaths newer than <since>"
--   R^proto^requester^<death fields>^witnesses   one historical death
--
-- One responder per request: everyone who can answer waits a random 2-8 s;
-- whoever starts first answers, the others see the first R for that requester
-- and stand down. Replies go out at one per second (addon message limits),
-- newest first, at most MAX_REPLY deaths.
------------------------------------------------------------------------------
local SEP = "^"
local MAX_AGE = 7 * 86400   -- never ask for more than a week back
local MARGIN = 3600         -- re-ask the last hour, in case of clock drift
local MAX_REPLY = 40
local REQUEST_DELAY = 20    -- seconds after login (channel join + guild roster)
local SUMMARY_DELAY = 70    -- seconds after the request to print the summary

local function F(v) return v == nil and "" or tostring(v) end

local serving = {}      -- [requester] = true while we answer them
local answered = {}     -- [requester] = GetTime() of the last answer (ours or someone else's)
local received = 0      -- deaths added by replies to our own request
local requested = false

local function DeathTime(rec)
    return rec.at or rec.ts or 0
end

-- Newest death we know about, minus a safety margin, capped at a week ago.
local function Since()
    local newest = 0
    for _, rec in pairs(ns.db.deaths) do
        local t = DeathTime(rec)
        if t > newest then newest = t end
    end
    return math.max(newest - MARGIN, time() - MAX_AGE)
end

function ns:RequestHistory()
    local since = Since()
    local msg = table.concat({ "H", F(self.PROTOCOL), F(since) }, SEP)
    requested, received = true, 0
    if self:HasChannel() then self:SendOn(msg, "CHANNEL") end
    if IsInGuild() then self:SendOn(msg, "GUILD") end
    self:Debug("history requested since", date("%d/%m %H:%M", since))
    C_Timer.After(SUMMARY_DELAY, function()
        requested = false
        if received > 0 then ns:Print(L.SYNC_DONE, received) end
    end)
end

ns:On("PLAYER_LOGIN", function()
    C_Timer.After(REQUEST_DELAY, function()
        if ns.db.settings.historySync then ns:RequestHistory() end
    end)
end)

------------------------------------------------------------------------------
-- Answering
------------------------------------------------------------------------------
local function Collect(since)
    local list = {}
    for _, rec in pairs(ns.db.deaths) do
        if DeathTime(rec) > since then list[#list + 1] = rec end
    end
    table.sort(list, function(a, b) return DeathTime(a) > DeathTime(b) end)
    while #list > MAX_REPLY do table.remove(list) end
    return list
end

local function Answer(requester, since, chatType)
    local list = Collect(since)
    if #list == 0 then return end
    serving[requester] = true
    answered[requester] = GetTime()
    local i = 0
    local function Next()
        i = i + 1
        local rec = list[i]
        if not rec or not serving[requester] then serving[requester] = nil return end
        local msg = ns.BuildDeathMessage(rec,
            { "R", ns.PROTOCOL, requester },
            { ns:WitnessCount(rec) + (rec.claimedWitnesses or 0) })
        if msg then ns:SendOn(msg, chatType) end
        C_Timer.After(1, Next)
    end
    Next()
    ns:Debug("answering history request from", requester, #list, "deaths")
end

local function OnRequest(f, who, chatType)
    if chatType ~= "CHANNEL" and chatType ~= "GUILD" then return end
    local since = tonumber(f[3])
    if not since then return end
    since = math.max(since, time() - MAX_AGE)
    local last = answered[who]
    if last and GetTime() - last < 120 then return end -- someone answered them recently
    if #Collect(since) == 0 then return end

    local delay = 2 + math.random() * 6
    C_Timer.After(delay, function()
        local seen = answered[who]
        if seen and GetTime() - seen < delay + 1 then return end -- another user got there first
        Answer(who, since, chatType)
    end)
end

------------------------------------------------------------------------------
-- Receiving replies (from anyone, for anyone: everyone listening benefits)
------------------------------------------------------------------------------
local function OnReply(f, who)
    local requester = f[3]
    if requester and requester ~= "" then
        -- Someone is answering this requester: stand down if it is not us.
        if not serving[requester] then answered[requester] = GetTime() end
    end
    local rec, nextIndex = ns.DecodeDeathFields(f, 4, who)
    if not rec then return end
    rec.relayed = true
    rec.via = who
    rec.ts = rec.at or rec.ts
    rec.claimedWitnesses = tonumber(f[nextIndex]) or 0
    if rec.at and rec.at > time() + 3600 then return end -- from the future: ignore
    if ns:AddDeath(rec) and requested and ns.SameName(requester, ns.PlayerName()) then
        received = received + 1
    end
end

ns:Listen("COMM_MSG", function(kind, f, who, chatType)
    if kind == "H" then
        OnRequest(f, who, chatType)
    elseif kind == "R" then
        OnReply(f, who)
    end
end)
