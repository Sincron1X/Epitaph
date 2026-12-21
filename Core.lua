local ADDON, ns = ...

ns.VERSION  = "1.3.0-beta3"
ns.PREFIX   = "EPITAPH"        -- addon message prefix (max 16 chars)
ns.CHANNEL  = "EpitaphDeaths"  -- hidden custom channel shared by all users
ns.PROTOCOL = 1                -- bump when the message format changes
ns.CONFIRM_THRESHOLD = 3       -- witnesses needed to mark a death as confirmed

------------------------------------------------------------------------------
-- Game event dispatcher
------------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers = {}

function ns:On(event, fn)
    if not handlers[event] then
        -- pcall: registering an event that does not exist on this client throws.
        local ok = pcall(frame.RegisterEvent, frame, event)
        if not ok then return false end
        handlers[event] = {}
    end
    table.insert(handlers[event], fn)
    return true
end

-- Errors are kept (last 10, saved) so /ep diag can show them even when
-- the game's Lua error display is off.
ns.errors = {}
function ns:ReportError(where, err)
    local entry = { at = time and time() or 0, where = tostring(where), msg = tostring(err):sub(1, 200) }
    table.insert(self.errors, entry)
    if #self.errors > 10 then table.remove(self.errors, 1) end
    if self.db then
        self.db.errors = self.db.errors or {}
        table.insert(self.db.errors, entry)
        while #self.db.errors > 10 do table.remove(self.db.errors, 1) end
    end
    pcall(geterrorhandler(), err)
end

-- Runs fn protected; a failure is reported and the caller carries on.
function ns:Guard(where, fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if not ok then self:ReportError(where, a) return nil end
    return a, b, c
end

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], event, ...)
        if not ok then ns:ReportError(event, err) end
    end
end)

------------------------------------------------------------------------------
-- Internal message bus (module to module)
------------------------------------------------------------------------------
local listeners = {}

function ns:Listen(msg, fn)
    listeners[msg] = listeners[msg] or {}
    table.insert(listeners[msg], fn)
end

function ns:Fire(msg, ...)
    local list = listeners[msg]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then ns:ReportError(msg, err) end
    end
end

------------------------------------------------------------------------------
-- Utilities
------------------------------------------------------------------------------
-- Chat output: only for /ep help and debug messages.
function ns:Chat(msg, ...)
    if select("#", ...) > 0 then msg = msg:format(...) end
    print("|cffb08cffEpitaph|r: " .. tostring(msg))
end

-- User feedback. UI/Toast.lua replaces this with an on-screen notification.
function ns:Print(msg, ...)
    self:Chat(msg, ...)
end

function ns:Debug(...)
    if ns.db and ns.db.settings.debug then
        ns:Chat("|cff888888[debug]|r " .. string.join(" ", tostringall(...)))
    end
end

-- Midnight-era clients can hand addons "secret" values that must not be read.
function ns.IsSecret(v)
    if issecretvalue then return issecretvalue(v) and true or false end
    return false
end

-- Truncate without cutting a UTF-8 character in half.
local function Utf8Truncate(s, maxBytes)
    if #s <= maxBytes then return s end
    local cut = maxBytes
    while cut > 0 do
        local b = s:byte(cut + 1)
        if not b or b < 128 or b >= 192 then break end -- not a continuation byte
        cut = cut - 1
    end
    return s:sub(1, cut)
end
ns.Utf8Truncate = Utf8Truncate

-- Returns a clean, length-limited string, or nil for nil/secret/empty values.
-- Strips the message separator and escape/control characters.
function ns.SafeText(v, maxLen)
    if v == nil or ns.IsSecret(v) then return nil end
    local s = tostring(v):gsub("[%^|\r\n]", "")
    s = strtrim(s)
    if maxLen then s = Utf8Truncate(s, maxLen) end
    if s == "" then return nil end
    return s
end

-- On WoW: Forever, UnitName("player") gives only the first name ("Sonnino")
-- while other players see us, and addon messages arrive, under the full
-- name ("Sonnino Pira"). The full name is learned from our own messages
-- echoed back (see Comm.lua) and kept per character.
function ns.PlayerName()
    if ns.fullName then return ns.fullName end
    return (UnitName("player"))
end

function ns:SetFullName(name)
    if type(name) ~= "string" or name == "" or name == ns.fullName then return end
    ns.fullName = name
    if ns.char then ns.char.fullName = name end
    ns:Debug("full name learned", name)
    ns:Fire("NAME_LEARNED", name)
end

-- Names can come back in different shapes ("Epitaph Soulgrave",
-- "EpitaphSoulgrave-Realm", different case): compare a normalized form.
function ns.NormName(n)
    if type(n) ~= "string" or ns.IsSecret(n) then return nil end
    n = n:gsub("%-.*$", ""):gsub("%s+", ""):lower()
    return n ~= "" and n or nil
end

function ns.SameName(a, b)
    local na, nb = ns.NormName(a), ns.NormName(b)
    return na ~= nil and na == nb
end

-- Does a name written inside a message belong to its sender? Either the
-- same name, or the sender's first name (Forever clients only know their
-- own first name until they learn the full one).
function ns.NameMatches(claimed, sender)
    if ns.SameName(claimed, sender) then return true end
    if type(sender) ~= "string" or ns.IsSecret(sender) then return false end
    local first = sender:gsub("%-.*$", ""):match("^(%S+)%s+%S")
    return first ~= nil and ns.SameName(claimed, first)
end

function ns.ClassColored(text, classFile)
    local color = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if color and color.WrapTextInColorCode then
        return color:WrapTextInColorCode(text)
    end
    return text
end

local CLASS_NAMES = {
    WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid",
    DEATHKNIGHT = "Death Knight", MONK = "Monk", DEMONHUNTER = "Demon Hunter", EVOKER = "Evoker",
}
-- English class name (Epitaph is English-only, whatever the client language).
function ns.ClassName(classFile)
    if not classFile then return "" end
    return CLASS_NAMES[classFile] or (classFile:sub(1, 1) .. classFile:sub(2):lower())
end

------------------------------------------------------------------------------
-- Saved data
------------------------------------------------------------------------------
local DEFAULTS = {
    deaths = {},       -- [deathId] = record
    guildRuns = {},    -- [characterName] = run status reported by guildmates
    graveyard = {},    -- finished runs of deleted characters (same name, new GUID)
    heat = {},         -- [deathId] = { mapID, x, y, killer, npcID, level, at }: hot zones and mob data, kept apart from the log
    myRuns = {},       -- [characterGUID] = snapshot of each of my runs (graveyard, timeline)
    undying = {},      -- [name|at] = players who reached the level cap alive (Hall of the Undying)
    makgora = {},      -- duels to the death heard of: { winner, loser, loserLevel, loserClass, at }
    settings = {
        banner = true,
        sound = true,
        minLevel = 1,
        alertScope = "all", -- banners for: "all" | "nearby" (guild + zone + group) | "guild" (guild + group)
        debug = false,
        maxDeaths = 3000,
        maxHeat = 6000,
        guildChat = false,   -- write announcements in guild chat (opt-in: speaks for the user)
        guildToasts = true,  -- show guildmates' run/level announcements
        milestones = true,   -- announce own level milestones
        heatmap = true,      -- hot zones on the world map
        radar = true,        -- danger radar: deadly spots, deadly creatures, close calls
        graves = true,       -- "Here lies..." when walking over the spot where someone fell
        historySync = true,  -- on login, ask other users for deaths we missed
        askEpitaph = true,   -- ask for an epitaph after dying without one
        deathScreenshot = true, -- take a screenshot once the death banner is on screen
        badge = true,        -- small on-screen badge while a run is alive
        mobTooltip = true,   -- "killed N Hardcore players" in mob tooltips
        respects = true,     -- "Pay respects" button on other players' death banners
        enforceRules = true, -- close the window when a run rule would be broken
    },
}

local function ApplyDefaults(db, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(db[k]) ~= "table" then db[k] = {} end
            ApplyDefaults(db[k], v)
        elseif db[k] == nil then
            db[k] = v
        end
    end
end

-- Hot zone points live apart from the death log: clearing or editing the log
-- never removes them (they have their own reset).
-- Also feeds the mob tooltips (killer, npcID, level), so deaths without
-- coordinates are kept too; the hot zones only use points with coordinates.
local function HeatPoint(rec)
    if not (rec.killer or (rec.mapID and rec.x and rec.y)) then return nil end
    return {
        mapID = rec.mapID, x = rec.x, y = rec.y, at = rec.at or rec.ts,
        killer = rec.killer, npcID = rec.npcID, level = rec.level, environmental = rec.environmental,
    }
end

local function PruneHeat(db)
    local list = {}
    for id, p in pairs(db.heat) do list[#list + 1] = { id = id, at = p.at or 0 } end
    local excess = #list - db.settings.maxHeat
    if excess <= 0 then return end
    table.sort(list, function(a, b) return a.at < b.at end)
    for i = 1, excess do db.heat[list[i].id] = nil end
end

local function PruneDeaths(db)
    local list = {}
    for id, rec in pairs(db.deaths) do list[#list + 1] = { id = id, ts = rec.ts or 0 } end
    local excess = #list - db.settings.maxDeaths
    if excess <= 0 then return end
    table.sort(list, function(a, b) return a.ts < b.ts end)
    for i = 1, excess do db.deaths[list[i].id] = nil end
end

ns:On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    EpitaphDB = EpitaphDB or {}
    EpitaphCharDB = EpitaphCharDB or {}
    -- 0.8.x and older: guildOnly flag -> alert scope
    if EpitaphDB.settings and EpitaphDB.settings.guildOnly ~= nil and EpitaphDB.settings.alertScope == nil then
        EpitaphDB.settings.alertScope = EpitaphDB.settings.guildOnly and "guild" or "nearby"
    end
    if EpitaphDB.settings then EpitaphDB.settings.guildOnly = nil end
    ApplyDefaults(EpitaphDB, DEFAULTS)
    ns.db = EpitaphDB
    ns.char = EpitaphCharDB
    -- Only trust a saved full name that still starts with this character's name.
    local first = UnitName("player")
    local saved = ns.char.fullName
    if saved and first and ns.NormName(saved:match("^(%S+)")) == ns.NormName(first) then
        ns.fullName = saved
    else
        ns.char.fullName = nil
    end
    PruneDeaths(ns.db)
    -- Deaths recorded before hot zones had their own storage become points too.
    for id, rec in pairs(ns.db.deaths) do
        local p = ns.db.heat[id]
        if not p then
            ns.db.heat[id] = HeatPoint(rec)
        elseif p.level == nil then -- points saved by 0.4-0.7: add the mob data
            p.npcID, p.level, p.environmental = rec.npcID, rec.level, rec.environmental
        end
    end
    PruneHeat(ns.db)
    -- Forget guild statuses not refreshed for 60 days.
    local cutoff = time() - 60 * 86400
    for name, e in pairs(ns.db.guildRuns) do
        if (e.seen or 0) < cutoff then ns.db.guildRuns[name] = nil end
    end
    ns:Fire("INIT")
end)

------------------------------------------------------------------------------
-- Death records
------------------------------------------------------------------------------
local pendingConfirms = {} -- confirmations that arrived before the death itself

function ns:GetDeath(id)
    return self.db and self.db.deaths[id]
end

function ns:WitnessCount(rec)
    local n = 0
    for _ in pairs(rec.witnesses or {}) do n = n + 1 end
    return n
end

function ns:IsConfirmed(rec)
    if self.IsOfficialHardcore and self:IsOfficialHardcore() == true then return true end -- the server is the witness
    -- Deaths recovered from history carry the witness count claimed by the relayer.
    return math.max(self:WitnessCount(rec), rec.claimedWitnesses or 0) >= self.CONFIRM_THRESHOLD
end

-- Returns true if the record is new.
function ns:AddDeath(rec)
    if not (self.db and rec and rec.id) then return false end
    if self.db.deaths[rec.id] then return false end
    rec.witnesses = rec.witnesses or {}
    local pending = pendingConfirms[rec.id]
    if pending then
        for who in pairs(pending) do rec.witnesses[who] = true end
        pendingConfirms[rec.id] = nil
    end
    self.db.deaths[rec.id] = rec
    if not self.db.heat[rec.id] then
        self.db.heat[rec.id] = HeatPoint(rec)
        self:Fire("HEAT_CHANGED")
    end
    self:Fire("DEATH_ADDED", rec)
    return true
end

function ns:AddWitness(id, who)
    local rec = self:GetDeath(id)
    if not rec then
        pendingConfirms[id] = pendingConfirms[id] or {}
        pendingConfirms[id][who] = true
        return
    end
    if rec.witnesses[who] then return end
    rec.witnesses[who] = true
    self:Fire("DEATH_UPDATED", rec)
end

function ns:DeleteDeath(id)
    if not (self.db and self.db.deaths[id]) then return end
    self.db.deaths[id] = nil
    self:Fire("DEATH_UPDATED")
end

-- Wipes the hot zones only (the death log is untouched).
function ns:ClearHeat()
    if not self.db then return end
    wipe(self.db.heat)
    self:Fire("HEAT_CHANGED")
end

-- Wipes the shared death log (not the characters' run status, not the hot zones).
function ns:ClearDeaths()
    if not self.db then return end
    wipe(self.db.deaths)
    wipe(pendingConfirms)
    self:Fire("DEATHS_CLEARED")
end

function ns:SortedDeaths()
    local list = {}
    if not self.db then return list end
    for _, rec in pairs(self.db.deaths) do list[#list + 1] = rec end
    table.sort(list, function(a, b) return (a.ts or 0) < (b.ts or 0) end)
    return list
end
