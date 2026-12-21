local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- "Here lies..." - the dead mark the ground where they fell.
-- Walking within a few yards of the exact spot of a recorded death shows a
-- short inscription: who fell there, at what level, and their epitaph (or
-- what killed them). Each grave speaks once every half hour.
------------------------------------------------------------------------------
local RADIUS_YARDS = 12
local RADIUS_FALLBACK = 0.004  -- normalized map units when the map size is unknown
local AGAIN_AFTER = 1800
local OWN_QUIET = 120          -- your own fresh grave stays quiet while you stand on it
local CHECK_EVERY = 1

local byMap, dirty = {}, true
local function Index()
    if not dirty then return byMap end
    byMap = {}
    for _, rec in pairs(ns.db.deaths or {}) do
        if rec.mapID and rec.x and rec.y then
            local list = byMap[rec.mapID]
            if not list then list = {}; byMap[rec.mapID] = list end
            list[#list + 1] = rec
        end
    end
    dirty = false
    return byMap
end
for _, msg in ipairs({ "DEATH_ADDED", "DEATH_UPDATED", "DEATHS_CLEARED" }) do
    ns:Listen(msg, function() dirty = true end)
end

local function Enabled() return ns.db and ns.db.settings.graves end

local function Where()
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or not mapID or ns.IsSecret(mapID) then return nil end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not ok2 or not pos then return nil end
    local x, y = pos:GetXY()
    if not x or not y or ns.IsSecret(x) or ns.IsSecret(y) then return nil end
    return mapID, x, y
end

-- Distance as a fraction of the search radius (<= 1 means "on the grave").
local function Reach(mapID)
    if C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, mapID)
        if ok and type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
            return RADIUS_YARDS / w, RADIUS_YARDS / h
        end
    end
    return RADIUS_FALLBACK, RADIUS_FALLBACK
end

local spokeAt = {}

-- The grave you are standing on, if any (nearest first).
function ns:GraveHere()
    local mapID, x, y = Where()
    if not mapID then return nil end
    local list = Index()[mapID]
    if not list then return nil end
    local rx, ry = Reach(mapID)
    local now = time()
    local best, bestD
    for _, rec in ipairs(list) do
        local dx, dy = (rec.x - x) / rx, (rec.y - y) / ry
        local d = dx * dx + dy * dy
        if d <= 1 and (not bestD or d < bestD) then
            local at = rec.at or rec.ts or 0
            local fresh = rec.own and now - at < OWN_QUIET
            if not fresh and not (spokeAt[rec.id] and now - spokeAt[rec.id] < AGAIN_AFTER) then
                best, bestD = rec, d
            end
        end
    end
    return best
end

function ns:CheckGraves()
    if not Enabled() then return end
    local rec = self:GraveHere()
    if not rec then return end
    spokeAt[rec.id] = time()
    if self.ShowGraveMarker then self:ShowGraveMarker(rec) end
end

ns:On("PLAYER_LOGIN", function()
    C_Timer.NewTicker(CHECK_EVERY, function() ns:Guard("graves", function() ns:CheckGraves() end) end)
end)
