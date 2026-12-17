local ADDON, ns = ...
local L = ns.L

-- A "run" is the self-imposed Hardcore attempt of one character.
-- status: "alive" | "dead" | "abandoned"

-- Per-character saved data is stored by character NAME, so a deleted character
-- leaves its data behind and a new character with the same name inherits it.
-- The run stores the character GUID (unique per character): if it does not
-- match the current character, the run belonged to the old one. It is moved
-- to the account-wide graveyard and this character starts clean.
local function CheckOwner(self)
    local run = self.char and self.char.run
    if not run or not run.guid then return end
    local ok, guid = pcall(UnitGUID, "player")
    if not ok or not guid or self.IsSecret(guid) then return end -- not known yet: decide later
    if guid == run.guid then return end

    run.name = run.name or self.PlayerName()
    self.db.graveyard = self.db.graveyard or {}
    table.insert(self.db.graveyard, run)
    self.char.run = nil
    self:Fire("RUN_ARCHIVED", run)
    self:Debug("run belonged to a deleted character with the same name, archived")
    self:Fire("RUN_CHANGED", nil)
end

function ns:GetRun()
    if not self.char then return nil end
    if self.char.run then CheckOwner(self) end
    return self.char.run
end

ns:On("PLAYER_LOGIN", function() ns:GetRun() end)

function ns:IsRunActive()
    local run = self:GetRun()
    return run ~= nil and run.status == "alive"
end

function ns:StartRun(official)
    local run = self:GetRun()
    if run and run.status == "alive" then
        self:Print(L.RUN_ALREADY)
        return
    end
    if run and run.status ~= "alive" then
        self:Print(L.RUN_DEAD, date("%d/%m/%Y", run.endedAt or time()))
        return
    end
    local level = UnitLevel("player")
    self.char.run = {
        status = "alive",
        name = self.PlayerName(),
        startedAt = time(),
        startedLevel = level,
        late = not official and level > 1,
        official = official or nil,
        guid = UnitGUID("player"),
    }
    self:Print(L.RUN_STARTED)
    if level > 1 and not official then self:Print(L.RUN_LATE, level) end
    self:Fire("RUN_CHANGED", self.char.run)
    self:Fire("RUN_STARTED", self.char.run)
end

function ns:EndRun(status, deathId)
    local run = self:GetRun()
    if not run or run.status ~= "alive" then return end
    run.status = status
    run.endedAt = time()
    run.endedLevel = UnitLevel("player")
    run.deathId = deathId
    self:Fire("RUN_CHANGED", run)
    self:Fire("RUN_ENDED", run)
end

function ns:AbandonRun()
    if not self:IsRunActive() then
        self:Print(L.RUN_NONE)
        return
    end
    self:EndRun("abandoned")
    self:Print(L.RUN_ABANDONED)
end

-- Development helper: wipes this character's run (not the shared death log).
function ns:ResetRun()
    self.char.run = nil
    self:Print(L.RUN_RESET)
    self:Fire("RUN_CHANGED", nil)
end

function ns:PrintStatus()
    local run = self:GetRun()
    if not run then
        self:Print(L.RUN_NONE)
    elseif run.status == "alive" then
        self:Print(L.RUN_STATUS, SecondsToTime(time() - run.startedAt), run.startedLevel)
    else
        self:Print(L.RUN_DEAD, date("%d/%m/%Y", run.endedAt or time()))
    end
end

ns:On("PLAYER_LOGIN", function()
    if ns:IsRunActive() then ns:PrintStatus() end
end)
