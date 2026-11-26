local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Pay respects ("F"): a salute to a fallen player.
--   P^proto^deathId
-- Everyone who knows the death counts it; the dead player gets a notification
-- and the count is kept on their gravestone.
------------------------------------------------------------------------------
local SEP = "^"

local function Count(set)
    local n = 0
    for _ in pairs(set or {}) do n = n + 1 end
    return n
end
ns.RespectCount = function(rec) return Count(rec and rec.respects) end

function ns:CanPayRespects(rec)
    if not (rec and rec.id) or rec.own or rec.kind then return false end
    return not (rec.respects and rec.respects[self.PlayerName()])
end

function ns:PayRespects(rec)
    if not self:CanPayRespects(rec) then return end
    rec.respects = rec.respects or {}
    rec.respects[self.PlayerName()] = true
    local msg = table.concat({ "P", self.PROTOCOL, rec.id }, SEP)
    self:SendOn(msg, "CHANNEL")
    self:SendOn(msg, "GUILD")
    if IsInGroup() then
        pcall(C_ChatInfo.SendAddonMessage, self.PREFIX, msg, IsInRaid() and "RAID" or "PARTY")
    end
    self:Print(L.RESPECTS_PAID, rec.name or L.UNKNOWN)
    self:Fire("DEATH_UPDATED", rec)
end

-- Respects for my own deaths arrive in bursts: notify once every few seconds.
local pending, scheduled = {}, false
local function Flush()
    scheduled = false
    local n = #pending
    if n == 0 then return end
    if n == 1 then
        ns:Print(L.RESPECTS_FROM_ONE, pending[1])
    else
        ns:Print(L.RESPECTS_FROM_MANY, n)
    end
    wipe(pending)
end

ns:Listen("COMM_MSG", function(kind, f, who)
    if kind ~= "P" then return end
    local id = f[3]
    local rec = id and ns:GetDeath(id)
    local mine = ns:MyRunByDeath(id)
    if not rec and not mine then return end

    if rec then
        rec.respects = rec.respects or {}
        if rec.respects[who] then return end
        rec.respects[who] = true
        ns:Fire("DEATH_UPDATED", rec)
    end
    if mine then
        mine.respectsBy = mine.respectsBy or {}
        if not mine.respectsBy[who] then
            mine.respectsBy[who] = true
            mine.respects = Count(mine.respectsBy)
            pending[#pending + 1] = who
            if not scheduled then
                scheduled = true
                C_Timer.After(4, Flush)
            end
            ns:Fire("RUN_CHANGED", ns:GetRun())
        end
    end
end)
