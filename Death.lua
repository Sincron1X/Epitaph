local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Last words: the last chat line the player sent in a public/group channel.
------------------------------------------------------------------------------
local lastWords, lastWordsAt

local CHAT_EVENTS = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_GUILD",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
}

for _, ev in ipairs(CHAT_EVENTS) do
    -- arg 12 of CHAT_MSG_* is the sender GUID: robust against name formats.
    ns:On(ev, function(_, text, _, _, _, _, _, _, _, _, _, _, guid)
        if ns.IsSecret(guid) or ns.IsSecret(text) then return end
        if guid and guid == UnitGUID("player") then
            lastWords = ns.SafeText(text, 80)
            lastWordsAt = time()
        end
    end)
end

------------------------------------------------------------------------------
-- /played, requested once at login without spamming the chat window.
------------------------------------------------------------------------------
local played = {}

ns:On("TIME_PLAYED_MSG", function(_, total)
    if total == nil or ns.IsSecret(total) then return end
    played.total, played.at = total, GetTime()
end)

local function RequestPlayedSilently()
    local muted = {}
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf and cf:IsEventRegistered("TIME_PLAYED_MSG") then
            cf:UnregisterEvent("TIME_PLAYED_MSG")
            muted[#muted + 1] = cf
        end
    end
    RequestTimePlayed()
    C_Timer.After(3, function()
        for _, cf in ipairs(muted) do cf:RegisterEvent("TIME_PLAYED_MSG") end
    end)
end

ns:On("PLAYER_LOGIN", function()
    C_Timer.After(8, function() pcall(RequestPlayedSilently) end)
end)

function ns:CurrentPlayed()
    if not played.total then return nil end
    return played.total + math.floor(GetTime() - played.at)
end

------------------------------------------------------------------------------
-- Location
------------------------------------------------------------------------------
function ns.GetLocation()
    local loc = {
        zone = ns.SafeText(GetRealZoneText(), 32),
        subzone = ns.SafeText(GetSubZoneText(), 32),
    }
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and mapID and not ns.IsSecret(mapID) then
        loc.mapID = mapID
        local ok2, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
        if ok2 and pos then
            local x, y = pos:GetXY()
            if x and y and not ns.IsSecret(x) and not ns.IsSecret(y) then
                loc.x, loc.y = x, y -- normalized 0..1
            end
        end
    end
    return loc
end

------------------------------------------------------------------------------
-- Killer
------------------------------------------------------------------------------
-- NPC id from a creature GUID: "Creature-0-1234-0-12-448-0000ABCDEF" -> 448
local function NpcIdFromGuid(guid)
    if not guid or ns.IsSecret(guid) or type(guid) ~= "string" then return nil end
    local unitType, _, _, _, _, npcID = strsplit("-", guid)
    if unitType == "Creature" or unitType == "Vehicle" then return tonumber(npcID) end
    return nil
end
ns.NpcIdFromGuid = NpcIdFromGuid

local function SafeUnitGuid(unit)
    local ok, guid = pcall(UnitGUID, unit)
    if ok and guid and not ns.IsSecret(guid) then return guid end
    return nil
end

-- Fallback: the last hostile unit the player had targeted.
local lastHostile, lastHostileNpc

ns:On("PLAYER_TARGET_CHANGED", function()
    if UnitExists("target") and UnitCanAttack("player", "target") then
        local name = ns.SafeText(UnitName("target"), 32)
        if name then
            lastHostile = name
            lastHostileNpc = NpcIdFromGuid(SafeUnitGuid("target"))
        end
    end
end)

-- Snapshot name -> NPC id of every hostile unit visible right now (target and
-- nameplates). Taken at the moment of death, before the mobs walk away.
local function SnapshotNpcIds()
    local found = {}
    local units = { "target", "focus", "mouseover" }
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            for _, plate in ipairs(plates) do
                if plate.namePlateUnitToken then units[#units + 1] = plate.namePlateUnitToken end
            end
        end
    end
    for _, unit in ipairs(units) do
        if UnitExists(unit) then
            local n = ns.SafeText(UnitName(unit), 32)
            local id = n and NpcIdFromGuid(SafeUnitGuid(unit))
            if id and not found[n] then found[n] = id end
        end
    end
    if lastHostile and lastHostileNpc and not found[lastHostile] then
        found[lastHostile] = lastHostileNpc
    end
    return found
end

-- Primary source: Blizzard's own death recap (works even though the combat log
-- is closed to addons on Forever).
-- ASSUMPTION TO VERIFY IN GAME: events[1] is the killing blow (most recent
-- first), as in the retail Blizzard_DeathRecap UI.
local function ReadRecap()
    if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return nil end
    local ok, events = pcall(C_DeathRecap.GetRecapEvents)
    if not ok or type(events) ~= "table" or #events == 0 then return nil end

    local info = {}
    local blow = events[1]
    local env = ns.SafeText(blow.environmentalType, 24)
    if env then
        info.killer = env
        info.environmental = true
    else
        info.killer = ns.SafeText(blow.sourceName, 32)
        info.spell = ns.SafeText(blow.spellName, 32)
        info.npcID = NpcIdFromGuid(blow.sourceGUID) -- may be absent or secret
        local g = blow.sourceGUID
        if type(g) == "string" and not ns.IsSecret(g) and g:sub(1, 7) == "Player-" then
            info.byPlayer = true -- a duel to the death, or open PvP
        end
    end

    -- Who dealt the most damage in the recap window.
    local totals = {}
    for _, e in ipairs(events) do
        local src = ns.SafeText(e.sourceName, 32)
        local amount = e.amount
        if src and type(amount) == "number" and not ns.IsSecret(amount) then
            totals[src] = (totals[src] or 0) + amount
        end
    end
    local best
    for src, amount in pairs(totals) do
        if not best or amount > totals[best] then best = src end
    end
    info.topDamage = best
    return info
end

------------------------------------------------------------------------------
-- Death capture
------------------------------------------------------------------------------
local function ShortGuid(guid)
    -- "Player-1234-0ABCDEF0" -> "0ABCDEF0"
    return guid and guid:match("([^%-]+)$") or nil
end

-- What happened to the last own death, for /ep diag.
ns.deathTrace = nil

local function SafeCall(fn, ...)
    local res = { pcall(fn, ...) }
    if res[1] then return unpack(res, 2, table.maxn(res)) end
    return nil
end

ns:On("PLAYER_DEAD", function()
    if not ns:IsRunActive() then
        ns.deathTrace = { at = time(), skipped = "no active run" }
        return
    end
    -- Hunters' Feign Death does not fire PLAYER_DEAD, nothing to filter here.

    local now = time()
    local trace = { at = now }
    ns.deathTrace = trace
    local run = ns:GetRun()
    local name = ns.PlayerName()
    local _, classFile = SafeCall(UnitClass, "player")
    local _, raceFile = SafeCall(UnitRace, "player")
    local loc = ns:Guard("death location", ns.GetLocation) or {}
    local npcByName = ns:Guard("death npc snapshot", SnapshotNpcIds) or {}
    local guid = SafeCall(UnitGUID, "player")
    if guid and ns.IsSecret(guid) then guid = nil end

    local rec = {
        id = (ShortGuid(guid) or name) .. "-" .. now,
        name = name,
        level = SafeCall(UnitLevel, "player"),
        class = classFile,
        race = raceFile,
        guild = ns.SafeText(SafeCall(GetGuildInfo, "player"), 24),
        zone = loc.zone,
        subzone = loc.subzone,
        mapID = loc.mapID,
        x = loc.x,
        y = loc.y,
        killer = lastHostile,
        killerSource = lastHostile and "target" or nil,
        lastWords = lastWords,
        epitaph = run.epitaph,
        lastWordsAgo = lastWordsAt and (now - lastWordsAt) or nil,
        played = ns:Guard("death played", ns.CurrentPlayed, ns),
        alive = now - (run.startedAt or now), -- seconds the run lasted
        late = run.late,
        ts = now,
        at = now,
        own = true,
        sender = name,
        witnesses = {},
    }
    if type(rec.level) ~= "number" or ns.IsSecret(rec.level) then rec.level = run.level or 1 end
    local pvp = SafeCall(UnitIsPVP, "player")
    rec.pvpFlagged = (pvp and not ns.IsSecret(pvp)) and true or nil

    ns:Guard("death end run", ns.EndRun, ns, "dead", rec.id)

    -- The recap can take a moment to be available: retry a few times.
    local tries = 0
    local function Finish()
        tries = tries + 1
        local info = ns:Guard("death recap", ReadRecap)
        if info and info.killer then
            rec.killer = info.killer
            rec.spell = info.spell
            rec.environmental = info.environmental
            rec.topDamage = info.topDamage
            rec.killerSource = "recap"
            rec.npcID = info.npcID
            rec.byPlayer = info.byPlayer
        elseif tries < 4 then
            C_Timer.After(1, Finish)
            return
        end
        if not rec.environmental and rec.killer and not rec.npcID then
            rec.npcID = npcByName[rec.killer]
        end
        ns:Debug("death recorded", rec.id, rec.killer or "?", rec.killerSource or "none")
        -- Each step on its own: one failure must not stop the others.
        trace.recorded = ns:Guard("death record", ns.AddDeath, ns, rec) and true or false
        trace.broadcast = ns:Guard("death broadcast", function() ns:BroadcastDeath(rec) return true end) or false
        trace.banner = ns:Guard("death banner", function() return ns:ShowBanner(rec) end) or false
        -- A keepsake of the run's last moment, once the banner is on screen.
        if ns.db.settings.deathScreenshot and type(Screenshot) == "function" then
            C_Timer.After(1.2, function()
                trace.screenshot = ns:Guard("death screenshot", function() Screenshot() return true end) or false
            end)
        end
        ns:Guard("death followups", ns.Fire, ns, "OWN_DEATH", rec)
    end
    C_Timer.After(0.5, function() ns:Guard("death finish", Finish) end)
end)
