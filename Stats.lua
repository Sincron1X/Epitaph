local ADDON, ns = ...
local L = ns.L

-- Simple aggregates over the local death log. Every record comes from Forever,
-- so these numbers cover the new Forever zones and creatures that Classic
-- death statistics do not know about.

local function Top(counts, n)
    local list = {}
    for key, c in pairs(counts) do list[#list + 1] = { key = key, count = c } end
    table.sort(list, function(a, b) return a.count > b.count end)
    local out = {}
    for i = 1, math.min(n, #list) do out[i] = list[i] end
    return out
end

function ns:ComputeStats(n)
    n = n or 5
    local killers, zones, total = {}, {}, 0
    for _, rec in pairs(self.db.deaths) do
        total = total + 1
        if rec.killer then killers[rec.killer] = (killers[rec.killer] or 0) + 1 end
        if rec.zone then zones[rec.zone] = (zones[rec.zone] or 0) + 1 end
    end
    return { total = total, killers = Top(killers, n), zones = Top(zones, n) }
end
