local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- The epitaph: one line the player writes for their own gravestone.
--  * while alive it can be changed at any time
--  * it travels with the death announcement
--  * if the player dies without one, they are asked to write it; after death
--    it can be written once and is then final (a gravestone is not rewritten)
--
--   E^proto^deathId^text      late epitaph, sent by the dead player
------------------------------------------------------------------------------
local SEP = "^"
ns.EPITAPH_MAX = 60

function ns:CleanEpitaph(text)
    return ns.SafeText(text, ns.EPITAPH_MAX)
end

function ns:CanEditEpitaph()
    local run = self:GetRun()
    if not run then return false end
    if run.status == "alive" then return true end
    return run.status == "dead" and not run.epitaph
end

-- Returns true when saved.
function ns:SetEpitaph(text)
    local run = self:GetRun()
    if not run then self:Print(L.RUN_NONE) return false end
    if not self:CanEditEpitaph() then self:Print(L.EPITAPH_LOCKED) return false end
    local clean = self:CleanEpitaph(text)

    if run.status == "alive" then
        run.epitaph = clean -- nil clears it
        self:Print(clean and L.EPITAPH_SAVED or L.EPITAPH_CLEARED)
        self:Fire("RUN_CHANGED", run)
        return true
    end

    -- Dead, first and only time: update the death record and tell everyone.
    if not clean then return false end
    run.epitaph = clean
    local rec = run.deathId and self:GetDeath(run.deathId)
    if rec then
        rec.epitaph = clean
        self:Fire("DEATH_UPDATED", rec)
        local msg = table.concat({ "E", self.PROTOCOL, rec.id, clean }, SEP)
        self:SendOn(msg, "CHANNEL")
        self:SendOn(msg, "GUILD")
        if IsInGroup() then
            pcall(C_ChatInfo.SendAddonMessage, self.PREFIX, msg, IsInRaid() and "RAID" or "PARTY")
        end
        self:GuildChat(L.GC_EPITAPH_LATE:format(rec.name or self.PlayerName(), clean))
    end
    self:Print(L.EPITAPH_SAVED)
    self:Fire("RUN_CHANGED", run)
    return true
end

------------------------------------------------------------------------------
-- Ask for an epitaph right after dying without one (Epitaph's own dialog).
------------------------------------------------------------------------------
function ns:PromptEpitaph()
    if not self:GetRun() then self:Print(L.RUN_NONE) return end
    if not self:CanEditEpitaph() then self:Print(L.EPITAPH_LOCKED) return end
    local run = self:GetRun()
    local alive = run.status == "alive"
    self.W.Dialog({
        text = alive and L.EPITAPH_POPUP_ALIVE or L.EPITAPH_POPUP,
        edit = true,
        maxLetters = self.EPITAPH_MAX,
        placeholder = L.EPITAPH_PLACEHOLDER,
        value = run.epitaph,
        accept = alive and L.BTN_SAVE or L.BTN_CARVE,
        cancel = alive and L.BTN_CANCEL or L.BTN_LATER,
        onAccept = function(text) ns:SetEpitaph(text) end,
    })
end

ns:Listen("OWN_DEATH", function(rec)
    if rec.epitaph or not ns.db.settings.askEpitaph then return end
    C_Timer.After(2.5, function() ns:PromptEpitaph() end) -- after the death banner
end)

------------------------------------------------------------------------------
-- Late epitaphs from other players
------------------------------------------------------------------------------
ns:Listen("COMM_MSG", function(kind, f, who)
    if kind ~= "E" then return end
    local rec = f[3] and ns:GetDeath(f[3])
    if not rec or not ns.NameMatches(rec.name, who) or rec.epitaph then return end
    local clean = ns:CleanEpitaph(f[4])
    if not clean then return end
    rec.epitaph = clean
    ns:Fire("DEATH_UPDATED", rec)
end)
