local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Wire format (one addon message, max 255 bytes, fields separated by "^"):
--   D^proto^id^name^level^class^race^guild^zone^mapID^x^y^killer^spell^env^played^alive^late^lastWords^npcID
--   (npcID was appended in 0.1.3 and ^epitaph in 0.6.0: older clients ignore extra fields)
--   C^proto^deathId                      (sender confirms they witnessed it)
--   S / A / Q: guild status, announcements and status queries (see Guild.lua)
--   H / R: history request and replies (see Sync.lua)
--   E: late epitaph written after death (see Epitaph.lua)
-- x/y are sent as integers 0..999. Empty field = nil.
------------------------------------------------------------------------------
local SEP = "^"
local MAX_LEN = 255
local WITNESS_RADIUS = 0.05 -- in normalized map units (~5% of the zone map)

local channelId

-- Route diagnostics for /ep diag: last result per route and counters.
local diag = { sent = {}, result = {}, recv = {}, rejected = {} }
ns.commDiag = diag

------------------------------------------------------------------------------
-- Encoding
------------------------------------------------------------------------------
local function F(v)
    if v == nil then return "" end
    if v == true then return "1" end
    if v == false then return "0" end
    return tostring(v)
end

local function Coord(v)
    if not v then return nil end
    return math.floor(v * 1000 + 0.5)
end

-- The death fields, shared by live announcements (D) and history replies (R).
-- `head` are the leading fields (kind, protocol, ...), `tail` extra trailing ones.
local function EncodeDeath(rec, wordsLen, spellLen, head, tail, epitaphLen)
    local words = rec.lastWords and ns.Utf8Truncate(rec.lastWords, wordsLen) or nil
    local epitaph = rec.epitaph and ns.Utf8Truncate(rec.epitaph, epitaphLen or 60) or nil
    local spell = rec.spell and ns.Utf8Truncate(rec.spell, spellLen) or nil
    local out = {}
    for i = 1, #head do out[#out + 1] = F(head[i]) end
    local body = {
        F(rec.id), F(rec.name), F(rec.level), F(rec.class), F(rec.race),
        F(rec.guild), F(rec.zone), F(rec.mapID), F(Coord(rec.x)), F(Coord(rec.y)),
        F(rec.killer), F(spell), F(rec.environmental and true or nil), F(rec.played),
        F(rec.alive), F(rec.late and true or nil), F(words), F(rec.npcID), F(epitaph),
    }
    for i = 1, #body do out[#out + 1] = body[i] end
    for i = 1, #(tail or {}) do out[#out + 1] = F(tail[i]) end
    return table.concat(out, SEP)
end

-- Shrink the optional text fields until the message fits.
local function BuildDeathMessage(rec, head, tail)
    head = head or { "D", ns.PROTOCOL }
    local wordsLen, spellLen = 80, 32
    local msg = EncodeDeath(rec, wordsLen, spellLen, head, tail)
    while #msg > MAX_LEN and wordsLen > 0 do
        wordsLen = math.max(0, wordsLen - 10)
        msg = EncodeDeath(rec, wordsLen, spellLen, head, tail)
    end
    if #msg > MAX_LEN then msg = EncodeDeath(rec, 0, 0, head, tail) end
    local epitaphLen = 60
    while #msg > MAX_LEN and epitaphLen > 0 do -- the epitaph is the last thing to give up
        epitaphLen = math.max(0, epitaphLen - 10)
        msg = EncodeDeath(rec, 0, 0, head, tail, epitaphLen)
    end
    if #msg > MAX_LEN then return nil end
    return msg
end
ns.BuildDeathMessage = BuildDeathMessage

local function N(s) return (s ~= nil and s ~= "") and tonumber(s) or nil end
local function S(s) return (s ~= nil and s ~= "") and s or nil end

-- The original death time is part of the id ("<guid tail>-<unix time>").
local function DeathTime(id)
    return id and tonumber(id:match("%-(%d+)$")) or nil
end
ns.DeathTime = DeathTime

-- Decodes the death fields starting at index `b` (3 for D, 4 for R).
-- Returns the record and the index of the first field after the death fields.
local function DecodeDeathFields(f, b, sender)
    local rec = {
        id = S(f[b]), name = S(f[b + 1]), level = N(f[b + 2]), class = S(f[b + 3]), race = S(f[b + 4]),
        guild = S(f[b + 5]), zone = S(f[b + 6]), mapID = N(f[b + 7]),
        x = N(f[b + 8]) and N(f[b + 8]) / 1000 or nil, y = N(f[b + 9]) and N(f[b + 9]) / 1000 or nil,
        killer = S(f[b + 10]), spell = S(f[b + 11]), environmental = f[b + 12] == "1" or nil,
        played = N(f[b + 13]), alive = N(f[b + 14]), late = f[b + 15] == "1" or nil,
        lastWords = S(f[b + 16]), npcID = N(f[b + 17]), epitaph = S(f[b + 18]),
        sender = sender, ts = time(), witnesses = {},
    }
    if not (rec.id and rec.name and rec.level) then return nil end
    if rec.level < 1 or rec.level > 60 then return nil end
    rec.at = DeathTime(rec.id)
    return rec, b + 19
end
ns.DecodeDeathFields = DecodeDeathFields

local function DecodeDeath(f, sender)
    local rec = DecodeDeathFields(f, 3, sender)
    if not rec then return nil end
    if ns.NameMatches(rec.name, sender) then
        rec.name = sender -- the sender's own name is the full, unique one
    else -- only the dead player announces their death
        diag.rejected.name = (diag.rejected.name or 0) + 1
        diag.lastNameMismatch = tostring(rec.name) .. " vs " .. tostring(sender)
        return nil
    end
    return rec
end

------------------------------------------------------------------------------
-- Hidden channel
------------------------------------------------------------------------------
local function HideChannelFromChat()
    if not ChatFrame_RemoveChannel then return end
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf then pcall(ChatFrame_RemoveChannel, cf, ns.CHANNEL) end
    end
end

local joinTries = 0
local function JoinDeathChannel()
    local id = GetChannelName(ns.CHANNEL)
    if not id or id == 0 then
        if joinTries == 0 then pcall(JoinTemporaryChannel, ns.CHANNEL) end
        joinTries = joinTries + 1
        if joinTries <= 6 then C_Timer.After(2, JoinDeathChannel) end
        return
    end
    channelId = id
    HideChannelFromChat()
    ns:Debug("joined channel", ns.CHANNEL, id)
end

ns:On("PLAYER_LOGIN", function()
    C_ChatInfo.RegisterAddonMessagePrefix(ns.PREFIX)
    -- Joining too early can reorder the user's numbered channels (1. General...).
    C_Timer.After(6, JoinDeathChannel)
end)

------------------------------------------------------------------------------
-- Sending
------------------------------------------------------------------------------

-- Result codes we treat as "this route does not exist on this client"
-- (Enum.SendAddonMessageResult: 4 InvalidChatType, 7 InvalidChannel).
local deadRoute = {}

-- Texts we sent lately: when one comes back to us under a longer name,
-- that name is our full name.
local sentRecently = {}

local function Send(msg, chatType, target)
    if deadRoute[chatType] then return false end
    sentRecently[msg] = GetTime()
    local ok, res = pcall(C_ChatInfo.SendAddonMessage, ns.PREFIX, msg, chatType, target)
    local code
    if not ok then
        code = "error"
    elseif type(res) == "number" then
        code = res
    elseif res == false then
        code = "false"
    else
        code = 0
    end
    diag.sent[chatType] = (diag.sent[chatType] or 0) + 1
    diag.result[chatType] = code
    if code == 4 or code == 7 then deadRoute[chatType] = true end
    if code ~= 0 then ns:Debug("send", chatType, "result", tostring(code)) end
    return code == 0
end
ns.SendRoute = Send

-- Online character friends, so friends hear each other wherever they are.
-- Whispers outside instances are not throttled by the server.
local MAX_FRIEND_WHISPERS = 25
local function OnlineFriends()
    local out = {}
    if not (C_FriendList and C_FriendList.GetNumFriends) then return out end
    local ok, n = pcall(C_FriendList.GetNumFriends)
    if not ok or type(n) ~= "number" then return out end
    for i = 1, n do
        local okI, info = pcall(C_FriendList.GetFriendInfoByIndex, i)
        if okI and info and info.connected and info.name and not ns.IsSecret(info.name) then
            out[#out + 1] = info.name
            if #out >= MAX_FRIEND_WHISPERS then break end
        end
    end
    return out
end
ns.OnlineFriends = OnlineFriends

-- The hidden channel: clients disagree on how the target is written
-- (number, numeric string or channel name). Result 6 (TargetRequired) means
-- "wrong form": try the next one and remember the one the server accepts.
local channelForm -- index into the forms below, once one worked
local function ChannelTargets()
    return { channelId, tostring(channelId), ns.CHANNEL }
end

local function SendChannel(msg)
    if not (channelId and channelId > 0) or deadRoute.CHANNEL then return false end
    local targets = ChannelTargets()
    if channelForm then return Send(msg, "CHANNEL", targets[channelForm]) end
    for i = 1, #targets do
        if Send(msg, "CHANNEL", targets[i]) then
            channelForm = i
            diag.channelForm = ({ "number", "numeric string", "channel name" })[i]
            return true
        end
        if deadRoute.CHANNEL or diag.result.CHANNEL ~= 6 then return false end
    end
    -- No form accepted: stop spending the send budget on it this session.
    deadRoute.CHANNEL = true
    diag.channelForm = "none accepted"
    return false
end

local function SendAll(msg, withFriends)
    SendChannel(msg)
    -- Classic-style rulesets disable CHANNEL: YELL reaches players nearby.
    Send(msg, "YELL")
    if IsInGuild() then Send(msg, "GUILD") end
    if IsInGroup() then Send(msg, IsInRaid() and "RAID" or "PARTY") end
    if withFriends then
        for _, name in ipairs(OnlineFriends()) do Send(msg, "WHISPER", name) end
    end
end
ns.SendAll = SendAll

-- Send on one specific route ("CHANNEL" uses the hidden channel).
function ns:SendOn(msg, chatType)
    if chatType == "CHANNEL" then
        SendChannel(msg)
    elseif chatType == "GUILD" then
        if IsInGuild() then Send(msg, "GUILD") end
    end
end

-- The hidden channel only counts as a route if the server accepts it.
function ns:HasChannel()
    return channelId ~= nil and channelId > 0 and not deadRoute.CHANNEL
end

function ns:ChannelId() return channelId end
function ns:IsRouteDead(chatType) return deadRoute[chatType] == true end

function ns:BroadcastDeath(rec)
    local msg = BuildDeathMessage(rec)
    if msg then SendAll(msg, true) end
end

-- /ep ping: checks who can hear you, without anyone dying.
-- T^proto (ping) is answered by U^proto^route (pong) as a whisper.
function ns:Ping()
    SendAll(table.concat({ "T", F(ns.PROTOCOL) }, SEP), true)
end

local function SendConfirm(deathId)
    SendAll(table.concat({ "C", F(ns.PROTOCOL), deathId }, SEP))
end

------------------------------------------------------------------------------
-- Receiving
------------------------------------------------------------------------------
-- Small flood guard per sender: 6 messages every 10 s, except history replies
-- (R), which are paced at one per second and get 60 every 90 s.
local recent = {}
local seen = {}
local seenCount = 0
local function PruneSeen()
    seenCount = seenCount + 1
    if seenCount < 200 then return end
    seenCount = 0
    local now = GetTime()
    for k, t in pairs(seen) do
        if now - t >= 30 then seen[k] = nil end
    end
    for k, t in pairs(sentRecently) do
        if now - t >= 15 then sentRecently[k] = nil end
    end
end

local function Allowed(sender, kind)
    PruneSeen()
    local history = kind == "R"
    local key = history and (sender .. "#R") or sender
    local window, limit = history and 90 or 10, history and 60 or 6
    local now = GetTime()
    local r = recent[key]
    if not r or now - r.start > window then
        recent[key] = { start = now, count = 1 }
        return true
    end
    r.count = r.count + 1
    return r.count <= limit
end

local function AmIWitness(rec, chatType)
    if chatType == "PARTY" or chatType == "RAID" or chatType == "YELL" then return true end
    if not (rec.mapID and rec.x and rec.y) then return false end
    if UnitIsDeadOrGhost("player") then return false end
    local loc = ns.GetLocation()
    if loc.mapID ~= rec.mapID or not loc.x then return false end
    local dx, dy = loc.x - rec.x, loc.y - rec.y
    return (dx * dx + dy * dy) <= WITNESS_RADIUS * WITNESS_RADIUS
end

ns:On("CHAT_MSG_ADDON", function(_, prefix, text, chatType, sender)
    if prefix ~= ns.PREFIX or not ns.db then return end
    if ns.IsSecret(text) or ns.IsSecret(sender) then return end
    local who = Ambiguate(sender, "short")
    if ns.SameName(who, ns.PlayerName()) then return end
    -- Our own message coming back under our full name.
    local sentAt = sentRecently[text]
    if sentAt and GetTime() - sentAt < 15 and ns.NameMatches(ns.PlayerName(), who) then
        ns:SetFullName(who)
        return
    end

    local f = { strsplit(SEP, text) }
    diag.recv[chatType] = (diag.recv[chatType] or 0) + 1
    -- The same message often arrives on several routes: only the first
    -- copy counts against the flood guard.
    local dupKey = who .. "|" .. text
    local now = GetTime()
    if seen[dupKey] and now - seen[dupKey] < 30 then return end
    seen[dupKey] = now
    if not Allowed(who, f[1]) then diag.rejected.flood = (diag.rejected.flood or 0) + 1 return end
    if tonumber(f[2]) ~= ns.PROTOCOL then diag.rejected.protocol = (diag.rejected.protocol or 0) + 1 return end

    if f[1] == "T" then
        Send(table.concat({ "U", F(ns.PROTOCOL), chatType }, SEP), "WHISPER", sender)
        ns:Print(L.PING_HEARD, who, L.ROUTE_NAMES[chatType] or chatType)
    elseif f[1] == "U" then
        local route = S(f[3])
        ns:Print(L.PONG_HEARD, who, route and (L.ROUTE_NAMES[route] or route) or "?")
    elseif f[1] == "D" then
        local rec = DecodeDeath(f, who)
        if not rec then diag.rejected.decode = (diag.rejected.decode or 0) + 1 return end
        rec.ts = rec.at or rec.ts
        if chatType == "PARTY" or chatType == "RAID" then rec.fromGroup = true end
        if chatType == "YELL" then rec.nearby = true end
        if chatType == "WHISPER" then rec.fromFriend = true end
        if ns:AddDeath(rec) then
            if AmIWitness(rec, chatType) then
                rec.witnesses[ns.PlayerName()] = true
                SendConfirm(rec.id)
            end
            ns:ShowBanner(rec)
        end
    elseif f[1] == "C" and S(f[3]) then
        ns:AddWitness(f[3], who)
    else
        ns:Fire("COMM_MSG", f[1], f, who, chatType)
    end
end)

function ns:SendGuildMessage(msg)
    if IsInGuild() and #msg <= MAX_LEN then
        pcall(C_ChatInfo.SendAddonMessage, ns.PREFIX, msg, "GUILD")
    end
end

-- /ep diag: connection details in chat (a debug tool, like /ep debug).
function ns:PrintDiag()
    local function list(t)
        local out = {}
        for k, v in pairs(t) do out[#out + 1] = k .. "=" .. tostring(v) end
        table.sort(out)
        return #out > 0 and table.concat(out, ", ") or "none"
    end
    local s = self.db and self.db.settings or {}
    local guild = IsInGuild() and (GetGuildInfo("player") or "?") or "no"
    self:Chat("Epitaph %s diag", self.VERSION)
    self:Chat("run active: %s | guild: %s | group: %s | online friends: %d",
        tostring(self:IsRunActive()), tostring(guild), tostring(IsInGroup()), #OnlineFriends())
    self:Chat("hidden channel: id %s%s%s", tostring(channelId or 0),
        deadRoute.CHANNEL and " (refused by server)" or "",
        diag.channelForm and (", target as " .. diag.channelForm) or "")
    self:Chat("sent: %s", list(diag.sent))
    self:Chat("last result (0 = ok): %s", list(diag.result))
    self:Chat("received: %s", list(diag.recv))
    self:Chat("rejected: %s", list(diag.rejected))
    if diag.lastNameMismatch then self:Chat("last name mismatch: %s", diag.lastNameMismatch) end
    self:Chat("my name: %s", tostring(self.PlayerName()))
    local hc = self.IsOfficialHardcore and self:IsOfficialHardcore()
    local iface
    if type(GetBuildInfo) == "function" then iface = select(4, GetBuildInfo()) end
    self:Chat("client interface %s | official hardcore: %s", tostring(iface),
        hc == nil and "no known call" or tostring(hc))
    local api = self.HardcoreApiSurvey and self:HardcoreApiSurvey() or {}
    self:Chat("hardcore API: %s", #api > 0 and table.concat(api, ", ", 1, math.min(#api, 12)) or "none found")
    self:Chat("alerts: banner %s, scope %s, min level %s",
        tostring(s.banner), tostring(s.alertScope), tostring(s.minLevel))
    local t = self.deathTrace
    if t then
        if t.skipped then
            self:Chat("last own death: not announced (%s)", t.skipped)
        else
            self:Chat("last own death: recorded %s, broadcast %s, banner %s, screenshot %s",
                tostring(t.recorded), tostring(t.broadcast), tostring(t.banner), tostring(t.screenshot))
        end
    else
        self:Chat("last own death: none this session")
    end
    local b = self.lastBanner
    if b then
        self:Chat("last banner: %s %s", tostring(b.name), b.shown and "shown" or ("hidden: " .. tostring(b.why)))
    end
    local errs = (self.db and self.db.errors) or self.errors
    if errs and #errs > 0 then
        self:Chat("errors (%d):", #errs)
        for i = math.max(1, #errs - 4), #errs do
            local e = errs[i]
            self:Chat("  [%s] %s", e.where, e.msg)
        end
    else
        self:Chat("errors: none")
    end
end
