local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Guild features
--  * status sharing with guildmates who run Epitaph (for the Guild tab)
--  * announcements to them: run started, level milestones
--  * optional plain guild chat lines, readable by everyone (opt-in)
--
-- Addon messages (GUILD channel only):
--   S^proto^name^status^level^class^startedAt^endedAt^startedLevel^rules^violations
--      status a=alive d=dead x=abandoned; rules = active rule letters (see Rules.lua)
--   A^proto^kind^name^level^class^extra                              announcement (kind: start | level | hours; extra = hours)
--   Q^proto                                                          "please send me your status"
------------------------------------------------------------------------------
local SEP = "^"
local MILESTONES = { [10] = true, [20] = true, [30] = true, [40] = true, [50] = true, [60] = true }
local CHAT_MAX = 250

local function F(v)
    if v == nil then return "" end
    return tostring(v)
end
local function N(s) return (s ~= nil and s ~= "") and tonumber(s) or nil end
local function S(s) return (s ~= nil and s ~= "") and s or nil end

local function MyGuild()
    return (GetGuildInfo("player"))
end

------------------------------------------------------------------------------
-- Plain guild chat (visible to everyone), throttled to one line every 3 s.
------------------------------------------------------------------------------
local chatQueue, chatBusy = {}, false

local function PumpChat()
    local msg = table.remove(chatQueue, 1)
    if not msg then chatBusy = false return end
    chatBusy = true
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    pcall(send, msg, "GUILD")
    C_Timer.After(3, PumpChat)
end

function ns:GuildChat(text)
    if not (self.db.settings.guildChat and IsInGuild()) then return end
    local line = ns.Utf8Truncate("[Epitaph] " .. text:gsub("|", ""), CHAT_MAX)
    chatQueue[#chatQueue + 1] = line
    if not chatBusy then PumpChat() end
end

------------------------------------------------------------------------------
-- Status
------------------------------------------------------------------------------
local function StatusCode(status)
    if status == "alive" then return "a" elseif status == "dead" then return "d" end
    return "x"
end
local STATUS_NAMES = { a = "alive", d = "dead", x = "abandoned" }

local function StoreStatus(name, status, level, class, startedAt, endedAt, startedLevel, rules, violations)
    if not name then return end
    ns.db.guildRuns[name] = {
        name = name, status = status, level = level, class = class,
        startedAt = startedAt, endedAt = endedAt, startedLevel = startedLevel,
        rules = rules, violations = violations,
        guild = MyGuild(), seen = time(),
    }
    ns:Fire("GUILD_UPDATED")
end

function ns:SendStatus()
    local run = self:GetRun()
    if not run then return end
    local _, classFile = UnitClass("player")
    local level = run.status == "alive" and UnitLevel("player") or run.endedLevel or UnitLevel("player")
    local code = StatusCode(run.status)
    local rules = self.RulesCode and self:RulesCode(run) or ""
    local violations = run.violations or 0
    StoreStatus(self.PlayerName(), STATUS_NAMES[code], level, classFile, run.startedAt, run.endedAt,
        run.startedLevel, rules, violations)
    self:SendGuildMessage(table.concat({
        "S", F(self.PROTOCOL), F(self.PlayerName()), code, F(level), F(classFile),
        F(run.startedAt), F(run.endedAt), F(run.startedLevel), rules, F(violations),
    }, SEP))
end

local function SendAnnounce(kind, level, extra)
    local _, classFile = UnitClass("player")
    ns:SendGuildMessage(table.concat({ "A", F(ns.PROTOCOL), kind, F(ns.PlayerName()), F(level), F(classFile), F(extra) }, SEP))
end

-- Hours of play survived (Undying.lua decides when).
function ns:AnnounceHours(hours)
    SendAnnounce("hours", UnitLevel("player"), hours)
end

-- Entries for the Guild tab: current guild only, alive first, then by level.
function ns:GuildRoster()
    local guild, list = MyGuild(), {}
    for _, e in pairs(self.db.guildRuns) do
        if guild and e.guild == guild then list[#list + 1] = e end
    end
    table.sort(list, function(a, b)
        local aa, ba = a.status == "alive", b.status == "alive"
        if aa ~= ba then return aa end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return a.name < b.name
    end)
    return list, guild
end

------------------------------------------------------------------------------
-- Own events
------------------------------------------------------------------------------
ns:Listen("RUN_STARTED", function(run)
    local level = run.startedLevel or UnitLevel("player")
    ns:SendStatus()
    SendAnnounce("start", level)
    ns:GuildChat(L.GC_START:format(ns.PlayerName(), level))
end)

ns:Listen("RUN_ENDED", function()
    ns:SendStatus()
end)

ns:Listen("OWN_DEATH", function(rec)
    local text = L.GC_DEATH:format(rec.name or ns.PlayerName(), rec.level or 0)
    if rec.killer then text = text .. L.GC_KILLED:format(rec.killer) end
    if rec.zone then text = text .. L.GC_IN:format(rec.zone) end
    text = text .. "."
    if rec.epitaph then
        text = text .. L.GC_EPITAPH:format(rec.epitaph)
    elseif rec.lastWords then
        text = text .. L.GC_WORDS:format(rec.lastWords)
    end
    ns:GuildChat(text)
end)

ns:On("PLAYER_LEVEL_UP", function(_, level)
    if not ns:IsRunActive() then return end
    level = tonumber(level)
    ns:SendStatus()
    -- The level cap has its own, bigger moment for everyone (Undying.lua).
    if level and MILESTONES[level] and level < (ns.MAX_LEVEL or 60) and ns.db.settings.milestones
        and not (ns.IsOfficial and ns:IsOfficial()) then -- official realms have Hardcore achievements for these
        SendAnnounce("level", level)
        local run = ns:GetRun()
        ns:GuildChat(L.GC_LEVEL:format(ns.PlayerName(), level, SecondsToTime(time() - (run.startedAt or time()))))
    end
end)

ns:On("PLAYER_LOGIN", function()
    -- Give the guild roster time to load, then share status and ask for others'.
    C_Timer.After(12, function()
        if not IsInGuild() then return end
        ns:SendStatus()
        ns:SendGuildMessage("Q" .. SEP .. ns.PROTOCOL)
    end)
end)

------------------------------------------------------------------------------
-- Messages from guildmates
------------------------------------------------------------------------------
local lastReply = 0

ns:Listen("COMM_MSG", function(kind, f, who, chatType)
    if chatType ~= "GUILD" then return end

    if kind == "S" then
        if not ns.NameMatches(S(f[3]), who) then return end
        StoreStatus(who, STATUS_NAMES[f[4]] or "alive", N(f[5]), S(f[6]), N(f[7]), N(f[8]), N(f[9]),
            f[10] or "", N(f[11]) or 0)

    elseif kind == "Q" then
        if not ns:GetRun() then return end
        local now = GetTime()
        if now - lastReply < 30 then return end
        lastReply = now
        C_Timer.After(1 + math.random() * 4, function() ns:SendStatus() end) -- spread replies

    elseif kind == "A" then
        if not ns.NameMatches(S(f[4]), who) then return end
        local level, class = N(f[5]), S(f[6])
        local e = ns.db.guildRuns[who]
        if e and level then e.level = level; ns:Fire("GUILD_UPDATED") end
        if f[3] == "start" or f[3] == "level" then
            ns:ShowBanner({ kind = f[3], name = who, level = level, class = class })
        elseif f[3] == "hours" then
            ns:ShowBanner({ kind = "hours", name = who, level = level, class = class, hours = N(f[7]) })
        end
    end
end)
