local ADDON, ns = ...

------------------------------------------------------------------------------
-- Account-wide record of my own runs (all characters), for the Graveyard tab
-- and the run timeline. Each character's live run stays in EpitaphCharDB;
-- this is a snapshot kept up to date as the run changes.
------------------------------------------------------------------------------

local function Snapshot()
    local run = ns:GetRun()
    if not run or not run.guid then return end
    local e = ns.db.myRuns[run.guid] or {}
    local _, classFile = UnitClass("player")
    local _, raceFile = UnitRace("player")
    e.guid = run.guid
    e.name = run.name or ns.PlayerName()
    e.class = classFile or e.class
    e.race = raceFile or e.race
    e.status = run.status
    e.startedAt, e.endedAt = run.startedAt, run.endedAt
    e.startedLevel = run.startedLevel
    e.level = (run.status == "alive") and UnitLevel("player") or run.endedLevel or e.level
    e.late = run.late
    e.epitaph = run.epitaph
    e.deathId = run.deathId
    e.levels = run.levels
    e.rules = run.rules
    e.violations = run.violations
    ns.db.myRuns[run.guid] = e
    return e
end
ns.SnapshotRun = Snapshot

function ns:MyRunByDeath(deathId)
    if not deathId then return nil end
    for _, e in pairs(self.db.myRuns) do
        if e.deathId == deathId then return e end
    end
end

-- Finished runs (fallen or abandoned), most recent first. Removed gravestones
-- are only hidden (the snapshot of the current character would otherwise
-- recreate them), so nothing else is affected.
function ns:FallenRuns()
    local list = {}
    for _, e in pairs(self.db.myRuns) do
        if e.status and e.status ~= "alive" and not e.hidden then list[#list + 1] = e end
    end
    table.sort(list, function(a, b) return (a.endedAt or 0) > (b.endedAt or 0) end)
    return list
end

function ns:RemoveGravestone(guid)
    local e = guid and self.db.myRuns[guid]
    if not e then return end
    e.hidden = true
    self:Fire("GRAVEYARD_CHANGED")
end

function ns:ClearGraveyard()
    for _, e in pairs(self.db.myRuns) do
        if e.status ~= "alive" then e.hidden = true end
    end
    self:Fire("GRAVEYARD_CHANGED")
end

-- Best previous run (highest level, then fastest) other than `guid`, for the timeline.
function ns:BestOtherRun(guid)
    local best
    for g, e in pairs(self.db.myRuns) do
        if g ~= guid and e.levels and e.level and not e.hidden then
            if not best or e.level > best.level then best = e end
        end
    end
    return best
end

------------------------------------------------------------------------------
-- Level timeline: levels[level] = time reached
------------------------------------------------------------------------------
ns:Listen("RUN_STARTED", function(run)
    run.levels = { [run.startedLevel or UnitLevel("player")] = run.startedAt or time() }
    Snapshot()
end)

ns:On("PLAYER_LEVEL_UP", function(_, level)
    local run = ns:GetRun()
    if not (run and run.status == "alive") then return end
    level = tonumber(level)
    if level then
        run.levels = run.levels or {}
        run.levels[level] = time()
    end
    Snapshot()
end)

ns:Listen("RUN_CHANGED", function() Snapshot() end)

ns:Listen("OWN_DEATH", function(rec)
    local e = Snapshot()
    if not e then return end
    e.death = {
        killer = rec.killer, spell = rec.spell, environmental = rec.environmental, npcID = rec.npcID,
        zone = rec.zone, subzone = rec.subzone, lastWords = rec.lastWords,
    }
end)

ns:On("PLAYER_LOGIN", function()
    local run = ns:GetRun()
    if run and not run.levels then -- runs started before 0.8.0
        run.levels = { [run.startedLevel or 1] = run.startedAt or time() }
    end
    Snapshot()
end)

------------------------------------------------------------------------------
-- Migration: runs archived from deleted characters (0.4.1+) join myRuns.
------------------------------------------------------------------------------
ns:Listen("INIT", function()
    for i, old in ipairs(ns.db.graveyard or {}) do
        local key = old.guid or ("legacy-" .. i)
        if not ns.db.myRuns[key] then
            ns.db.myRuns[key] = {
                guid = key, name = old.name, status = old.status,
                startedAt = old.startedAt, endedAt = old.endedAt,
                startedLevel = old.startedLevel, level = old.endedLevel,
                epitaph = old.epitaph, deathId = old.deathId, levels = old.levels,
                late = old.late, deleted = true,
            }
        end
    end
    -- Fill in the death details from the log when available.
    for _, e in pairs(ns.db.myRuns) do
        local rec = e.deathId and ns.db.deaths[e.deathId]
        if rec and not e.death then
            e.death = { killer = rec.killer, spell = rec.spell, environmental = rec.environmental,
                npcID = rec.npcID, zone = rec.zone, subzone = rec.subzone, lastWords = rec.lastWords }
            e.class = e.class or rec.class
            e.race = e.race or rec.race
        end
    end
end)

-- When a run is archived because the character was deleted, keep it here.
ns:Listen("RUN_ARCHIVED", function(run)
    if not run.guid then return end
    local e = ns.db.myRuns[run.guid]
    if not e then
        e = { guid = run.guid, name = run.name, status = run.status, startedAt = run.startedAt,
            endedAt = run.endedAt, startedLevel = run.startedLevel, level = run.endedLevel,
            epitaph = run.epitaph, deathId = run.deathId, levels = run.levels, late = run.late }
        ns.db.myRuns[run.guid] = e
    end
    e.deleted = true
end)
