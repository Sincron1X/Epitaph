local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Survivors
--  * Undying: reaching the level cap with the run still alive. Everyone with
--    Epitaph gets a gold banner, the run shows "Undying", and every Undying
--    player is kept in the Hall of the Undying (Graveyard tab).
--  * Time milestones: 10, 24 and 48 hours of play without dying.
--
-- Addon message, sent on every route a death uses:
--   V^proto^name^level^class^race^guild^runSeconds^playedSeconds^rules^violations^late^at^official^selfFound
-- (the last two were added in 1.3.0; older clients ignore them)
------------------------------------------------------------------------------
local SEP = "^"
ns.MAX_LEVEL = 60
local HOURS = { 10, 24, 48 }
local MAX_HALL = 500
local CHECK_EVERY = 60

local function F(v) return v == nil and "" or tostring(v) end
local function N(s) return (s ~= nil and s ~= "") and tonumber(s) or nil end
local function S(s) return (s ~= nil and s ~= "") and s or nil end

------------------------------------------------------------------------------
-- Play time of the current run (from /played, so time spent offline does
-- not count). A run started at level 1 counts from the character's creation.
------------------------------------------------------------------------------
function ns:RunPlayed(run)
    run = run or self:GetRun()
    if not run then return nil end
    local p = self:CurrentPlayed()
    if not p then return nil end
    if run.playedAtStart == nil then
        run.playedAtStart = run.late and p or 0
    end
    return math.max(0, p - run.playedAtStart)
end

ns:Listen("RUN_STARTED", function(run)
    local p = ns:CurrentPlayed()
    if p then run.playedAtStart = run.late and p or 0 end
end)

------------------------------------------------------------------------------
-- Hall of the Undying
------------------------------------------------------------------------------
local function Hall()
    ns.db.undying = ns.db.undying or {}
    return ns.db.undying
end

local function Store(e)
    local hall = Hall()
    local key = (ns.NormName(e.name) or "?") .. "|" .. tostring(e.at or 0)
    if hall[key] then return false end
    hall[key] = e
    -- keep the most recent MAX_HALL entries
    local n, oldestKey, oldestAt = 0, nil, math.huge
    for k, v in pairs(hall) do
        n = n + 1
        if (v.at or 0) < oldestAt then oldestKey, oldestAt = k, v.at or 0 end
    end
    if n > MAX_HALL and oldestKey then hall[oldestKey] = nil end
    ns:Fire("UNDYING_ADDED", e)
    return true
end

function ns:UndyingList()
    local list = {}
    for _, e in pairs(Hall()) do list[#list + 1] = e end
    table.sort(list, function(a, b) return (a.at or 0) > (b.at or 0) end)
    return list
end

-- The official title for reaching 60 alive, when the game grants one.
function ns:UndyingTitle(e)
    return e.selfFound and L.TITLE_LONE_SURVIVOR or L.TITLE_UNDYING
end

function ns:IsUndying(run)
    run = run or self:GetRun()
    return run ~= nil and run.status == "alive" and run.undyingAt ~= nil
end

------------------------------------------------------------------------------
-- Reaching the cap
------------------------------------------------------------------------------
local function MarkUndying(level)
    local run = ns:GetRun()
    if not run or run.status ~= "alive" or run.undyingAt then return end
    local now = time()
    run.undyingAt = now
    run.undyingPlayed = ns:RunPlayed(run)
    local _, classFile = UnitClass("player")
    local _, raceFile = UnitRace("player")
    local e = {
        name = ns.PlayerName(), level = level, class = classFile, race = raceFile,
        guild = ns.SafeText(GetGuildInfo("player"), 24),
        runSeconds = now - (run.startedAt or now), played = run.undyingPlayed,
        rules = ns.RulesCode and ns:RulesCode(run) or "", violations = run.violations or 0,
        late = run.late, at = now, own = true,
        official = ns.IsOfficial and ns:IsOfficial(run) or nil,
        selfFound = ns.IsSelfFound and ns:IsSelfFound() == true or nil,
    }
    Store(e)
    ns:Fire("RUN_CHANGED", run)
    ns:Guard("undying banner", function() ns:ShowBanner({ kind = "undying", own = true, name = e.name,
        level = level, class = classFile, played = e.played, runSeconds = e.runSeconds,
        official = e.official, selfFound = e.selfFound }) end)
    ns:Guard("undying broadcast", function()
        ns.SendAll(table.concat({ "V", F(ns.PROTOCOL), F(e.name), F(level), F(classFile), F(raceFile),
            F(e.guild), F(e.runSeconds), F(e.played), F(e.rules), F(e.violations), e.late and "1" or "",
            F(now), e.official and "1" or "", e.selfFound and "1" or "" }, SEP), true)
    end)
    local played = e.played and SecondsToTime(e.played, true) or SecondsToTime(e.runSeconds, true)
    if e.official then
        ns:GuildChat(L.GC_TITLE:format(e.name, ns:UndyingTitle(e), played))
    else
        ns:GuildChat(L.GC_UNDYING:format(e.name, level, played))
    end
end

ns:On("PLAYER_LEVEL_UP", function(_, level)
    level = tonumber(level)
    if level and level >= ns.MAX_LEVEL and ns:IsRunActive() then MarkUndying(level) end
end)

ns:On("PLAYER_LOGIN", function()
    -- Reached the cap while Epitaph was off or before 1.2.0: catch up once.
    C_Timer.After(15, function()
        local run = ns:GetRun()
        local level = UnitLevel("player")
        if run and run.status == "alive" and not run.undyingAt and level >= ns.MAX_LEVEL
            and (run.startedLevel or 1) < ns.MAX_LEVEL then
            MarkUndying(level)
        end
    end)
end)

------------------------------------------------------------------------------
-- Someone else reached the cap
------------------------------------------------------------------------------
ns:Listen("COMM_MSG", function(kind, f, who)
    if kind ~= "V" then return end
    if not ns.NameMatches(S(f[3]), who) then return end
    local at = N(f[13])
    if not at or at > time() + 3600 then return end
    local e = {
        name = who, level = N(f[4]), class = S(f[5]), race = S(f[6]), guild = S(f[7]),
        runSeconds = N(f[8]), played = N(f[9]), rules = f[10] or "", violations = N(f[11]) or 0,
        late = f[12] == "1", at = at,
        official = f[14] == "1" or nil, selfFound = f[15] == "1" or nil,
    }
    if (e.level or 0) < ns.MAX_LEVEL then return end
    if Store(e) then
        ns:ShowBanner({ kind = "undying", name = e.name, level = e.level, class = e.class,
            played = e.played, runSeconds = e.runSeconds, official = e.official, selfFound = e.selfFound })
    end
end)

------------------------------------------------------------------------------
-- Time milestones
------------------------------------------------------------------------------
function ns:CheckSurvivalHours()
    local run = self:GetRun()
    if not run or run.status ~= "alive" then return end
    local p = self:RunPlayed(run)
    if not p then return end
    run.hours = run.hours or {}
    local newest
    for _, h in ipairs(HOURS) do
        if p >= h * 3600 and not run.hours[h] then
            run.hours[h] = time()
            newest = h
        end
    end
    -- Only the highest one crossed is announced (an older run may cross several at once).
    if newest then
        self:Print(L.HOURS_TOAST, newest)
        if self.db.settings.milestones then
            self:AnnounceHours(newest)
            self:GuildChat(L.GC_HOURS:format(self.PlayerName(), newest, UnitLevel("player")))
        end
        self:Fire("RUN_CHANGED", run)
    end
end

ns:On("PLAYER_LOGIN", function()
    C_Timer.NewTicker(CHECK_EVERY, function() ns:CheckSurvivalHours() end)
end)
