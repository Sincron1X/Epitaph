local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Mak'gora: the Duel to the Death of the official Hardcore ruleset.
-- On those realms PvP only happens after /pvp, so a player killing blow on
-- someone who was not flagged can only come from a Duel to the Death.
-- The loser's Epitaph announces it:
--   M^proto^winner^loser^loserLevel^loserClass^at
-- Every Epitaph user keeps the duels it hears of: the "Duels" view of the
-- Graveyard ranks the winners by the ears on their string.
------------------------------------------------------------------------------
local SEP = "^"
local MAX_DUELS = 500

local function F(v) return v == nil and "" or tostring(v) end
local function N(s) return (s ~= nil and s ~= "") and tonumber(s) or nil end
local function S(s) return (s ~= nil and s ~= "") and s or nil end

local function Duels()
    ns.db.makgora = ns.db.makgora or {}
    return ns.db.makgora
end

local function Store(d)
    local list = Duels()
    for _, e in ipairs(list) do
        if ns.SameName(e.loser, d.loser) and e.at == d.at then return false end
    end
    list[#list + 1] = d
    while #list > MAX_DUELS do table.remove(list, 1) end
    ns:Fire("DUELS_CHANGED", d)
    return true
end

function ns:IsMakgoraDeath(rec)
    return rec and rec.byPlayer and not rec.pvpFlagged and self.IsOfficial and self:IsOfficial() or false
end

-- Winners ranked by duels won (ears), newest win first among equals.
function ns:DuelRanking()
    local by = {}
    for _, d in ipairs(Duels()) do
        local key = ns.NormName(d.winner) or "?"
        local w = by[key]
        if not w then w = { name = d.winner, wins = 0, victims = {}, last = 0 }; by[key] = w end
        w.wins = w.wins + 1
        w.last = math.max(w.last, d.at or 0)
        table.insert(w.victims, 1, d)
    end
    local list = {}
    for _, w in pairs(by) do list[#list + 1] = w end
    table.sort(list, function(a, b)
        if a.wins ~= b.wins then return a.wins > b.wins end
        return a.last > b.last
    end)
    return list
end

local function Announce(d)
    local me = ns.PlayerName()
    if ns.SameName(d.winner, me) or ns.NameMatches(me, d.winner) then
        ns:Print(L.MAKGORA_YOU_WON, d.loser, d.loserLevel or 0)
    else
        ns:Print(L.MAKGORA_TOAST, d.winner, d.loser, d.loserLevel or 0)
    end
end

-- My own death: was it a Duel to the Death?
ns:Listen("OWN_DEATH", function(rec)
    if not ns:IsMakgoraDeath(rec) or not rec.killer then return end
    local d = { winner = rec.killer, loser = rec.name, loserLevel = rec.level, loserClass = rec.class,
        at = rec.at or time(), own = true }
    rec.makgora = true
    Store(d)
    ns.SendAll(table.concat({ "M", F(ns.PROTOCOL), F(d.winner), F(d.loser), F(d.loserLevel),
        F(d.loserClass), F(d.at) }, SEP), true)
end)

-- Someone else's duel, told by the loser.
ns:Listen("COMM_MSG", function(kind, f, who)
    if kind ~= "M" then return end
    if not ns.NameMatches(S(f[4]), who) then return end -- only the loser tells
    local at = N(f[7])
    if not at or at > time() + 3600 then return end
    local d = { winner = S(f[3]), loser = who, loserLevel = N(f[5]), loserClass = S(f[6]), at = at }
    if not d.winner then return end
    if Store(d) then Announce(d) end
end)
