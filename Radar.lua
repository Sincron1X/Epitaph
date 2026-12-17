local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Danger radar: warns before you die, not after.
--  * Deadly ground: you walk into a spot where several players around your
--    level died.
--  * Deadly creature: you target a creature that killed several players
--    around your level.
--  * Close call: someone just died near you.
-- Built on the hot zone data (ns.db.heat), so it knows every death Epitaph
-- has heard of. One notice per place or creature, then quiet for a while.
------------------------------------------------------------------------------
local AREA_RADIUS = 0.035     -- normalized map units, the hot zone cell size
local LEVEL_WINDOW = 3        -- deaths within +/- this many levels of yours
local AREA_MIN = 3            -- deaths needed to call a spot deadly
local AREA_COOLDOWN = 600     -- seconds before the same spot warns again
local MOB_MIN = 3
local MOB_COOLDOWN = 300
local NEAR_RADIUS = 0.03
local NEAR_RECENT = 600       -- a death counts as "just now" for 10 minutes
local CHECK_EVERY = 2

local WARN = "|TInterface\\DialogFrame\\UI-Dialog-Icon-AlertNew:14:14|t "

-- Heat points indexed by map, rebuilt when the hot zone data changes.
local byMap, dirty = {}, true
local function Index()
    if not dirty then return byMap end
    byMap = {}
    for _, p in pairs(ns.db.heat or {}) do
        if p.mapID and p.x and p.y then
            local list = byMap[p.mapID]
            if not list then list = {}; byMap[p.mapID] = list end
            list[#list + 1] = p
        end
    end
    dirty = false
    return byMap
end
ns:Listen("HEAT_CHANGED", function() dirty = true end)
ns:Listen("DEATH_ADDED", function() dirty = true end)

local function Enabled() return ns.db and ns.db.settings.radar end

local function MyLevel()
    local ok, lv = pcall(UnitLevel, "player")
    if ok and type(lv) == "number" and not ns.IsSecret(lv) then return lv end
    return nil
end

local function Where()
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or not mapID or ns.IsSecret(mapID) then return nil end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not ok2 or not pos then return nil end -- no position (instances): no radar
    local x, y = pos:GetXY()
    if not x or not y or ns.IsSecret(x) or ns.IsSecret(y) then return nil end
    return mapID, x, y
end

local function Near(p, x, y, r)
    local dx, dy = p.x - x, p.y - y
    return dx * dx + dy * dy <= r * r
end

local function InWindow(level, mine)
    return level and mine and math.abs(level - mine) <= LEVEL_WINDOW
end

local function Top(counts)
    local best, n = nil, 0
    for k, c in pairs(counts) do
        if c > n or (c == n and best and k < best) then best, n = k, c end
    end
    return best, n
end

local function Warn(text)
    ns:Print(WARN .. text)
end

------------------------------------------------------------------------------
-- Deadly ground
------------------------------------------------------------------------------
local warnedAt, lastKey = {}, nil

function ns:RadarArea()
    local mapID, x, y = Where()
    local mine = MyLevel()
    if not mapID or not mine then return nil end
    local list = Index()[mapID]
    if not list then return nil end
    local count, killers, lo, hi = 0, {}, nil, nil
    for _, p in ipairs(list) do
        if Near(p, x, y, AREA_RADIUS) and InWindow(p.level, mine) then
            count = count + 1
            local k = p.environmental and L.RADAR_FALLS or p.killer
            if k then killers[k] = (killers[k] or 0) + 1 end
            lo = math.min(lo or p.level, p.level)
            hi = math.max(hi or p.level, p.level)
        end
    end
    local key = mapID .. ":" .. math.floor(x / AREA_RADIUS) .. ":" .. math.floor(y / AREA_RADIUS)
    return count, (Top(killers)), key, lo, hi
end

local function CheckArea()
    if not Enabled() then return end
    local count, top, key = ns:RadarArea()
    if not count or count < AREA_MIN then lastKey = key return end
    if key == lastKey then return end -- still in the spot we warned about
    lastKey = key
    local now = time()
    if warnedAt[key] and now - warnedAt[key] < AREA_COOLDOWN then return end
    warnedAt[key] = now
    if top then
        Warn(L.RADAR_AREA_KILLER:format(count, top))
    else
        Warn(L.RADAR_AREA:format(count))
    end
end

------------------------------------------------------------------------------
-- Deadly creature
------------------------------------------------------------------------------
local mobWarned = {}

function ns:RadarMob(npcID, name)
    local mine = MyLevel()
    if not mine then return 0 end
    local count, lo, hi = 0, nil, nil
    for _, list in pairs(Index()) do
        for _, p in ipairs(list) do
            if ((npcID and p.npcID == npcID) or (not npcID and name and p.killer == name))
                and InWindow(p.level, mine) then
                count = count + 1
                lo = math.min(lo or p.level, p.level)
                hi = math.max(hi or p.level, p.level)
            end
        end
    end
    -- deaths without a position are still in the log index of the tooltip
    return count, lo, hi
end

local function CheckTarget()
    if not Enabled() then return end
    local okE, exists = pcall(UnitExists, "target")
    if not okE or not exists or ns.IsSecret(exists) then return end
    local okP, isPlayer = pcall(UnitIsPlayer, "target")
    if not okP or isPlayer or ns.IsSecret(isPlayer) then return end
    local okA, hostile = pcall(UnitCanAttack, "player", "target")
    if not okA or not hostile or ns.IsSecret(hostile) then return end
    local okG, guid = pcall(UnitGUID, "target")
    local npcID = okG and ns.NpcIdFromGuid(guid) or nil
    local name = ns.SafeText(UnitName("target"), 32)
    local key = npcID or name
    if not key then return end
    local now = time()
    if mobWarned[key] and now - mobWarned[key] < MOB_COOLDOWN then return end
    local count, lo, hi = ns:RadarMob(npcID, name)
    if count < MOB_MIN then return end
    mobWarned[key] = now
    local levels = (lo == hi) and L.TT_MOB_LEVEL:format(lo) or L.TT_MOB_LEVELS:format(lo, hi)
    Warn(L.RADAR_MOB:format(name or "?", count, levels))
end

------------------------------------------------------------------------------
-- Close call
------------------------------------------------------------------------------
local function Yards(mapID, dx, dy)
    if not (C_Map.GetMapWorldSize) then return nil end
    local ok, w, h = pcall(C_Map.GetMapWorldSize, mapID)
    if not ok or type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then return nil end
    return math.floor(math.sqrt((dx * w) ^ 2 + (dy * h) ^ 2) + 0.5)
end

ns:Listen("DEATH_ADDED", function(rec)
    if not Enabled() or not rec or rec.own or not rec.mapID or not rec.x or not rec.y then return end
    local at = rec.at or rec.ts or 0
    if time() - at > NEAR_RECENT then return end
    local mapID, x, y = Where()
    if not mapID or mapID ~= rec.mapID or not Near(rec, x, y, NEAR_RADIUS) then return end
    local who = ns.ClassColored(rec.name or L.UNKNOWN, rec.class)
    local how = rec.killer and L.RADAR_BY:format(rec.killer) or ""
    local yd = Yards(mapID, rec.x - x, rec.y - y)
    if yd then
        Warn(L.RADAR_NEAR_YARDS:format(who, yd, how))
    else
        Warn(L.RADAR_NEAR:format(who, how))
    end
end)

------------------------------------------------------------------------------
ns:On("PLAYER_TARGET_CHANGED", function() ns:Guard("radar target", CheckTarget) end)
ns:On("PLAYER_LOGIN", function()
    C_Timer.NewTicker(CHECK_EVERY, function() ns:Guard("radar area", CheckArea) end)
end)
ns.RadarCheckArea = CheckArea -- for tests
