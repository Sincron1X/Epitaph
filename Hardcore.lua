local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Official Hardcore ruleset (WoW: Forever 1.60.2, on the PTR from December
-- 2026, live on 4 February 2027).
--
-- The game API for it is not documented yet. Epitaph looks for the calls
-- WoW Classic Hardcore uses, without assuming any of them exists, and
-- /ep diag lists what the client really offers so the next version can
-- hook into it properly.
--
-- On an official Hardcore character the run starts on its own: the server
-- already enforces one life from level 1.
------------------------------------------------------------------------------

local function Truthy(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or ns.IsSecret(v) then return nil end
    return v and true or false
end

-- true / false when the client answered, nil when no known call exists.
function ns:IsOfficialHardcore()
    local gr = C_GameRules
    if gr then
        local v = Truthy(gr.IsHardcoreActive)
        if v ~= nil then return v end
        if gr.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.HardcoreRuleset then
            v = Truthy(gr.IsGameRuleActive, Enum.GameRule.HardcoreRuleset)
            if v ~= nil then return v end
        end
    end
    local v = Truthy(_G.IsHardcoreActive)
    if v ~= nil then return v end
    return nil
end

-- For /ep diag: every global API name that mentions Hardcore or Self-Found.
function ns:HardcoreApiSurvey()
    local found = {}
    local function scan(tbl, prefix)
        if type(tbl) ~= "table" then return end
        for k, v in pairs(tbl) do
            if type(k) == "string" and (k:lower():find("hardcore") or k:lower():find("selffound")) then
                found[#found + 1] = prefix .. k .. (type(v) == "function" and "()" or "")
            end
        end
    end
    scan(_G, "")
    scan(C_GameRules, "C_GameRules.")
    scan(C_PlayerInfo, "C_PlayerInfo.")
    if Enum then scan(Enum.GameRule, "Enum.GameRule.") end
    table.sort(found)
    return found
end

local function AdoptOfficialRun()
    if ns:IsOfficialHardcore() ~= true then return end
    local run = ns:GetRun()
    if run then
        if not run.official then
            run.official = true
            ns:Fire("RUN_CHANGED", run)
        end
        return
    end
    ns:StartRun(true) -- the server enforces one life from character creation: never "late"
    if ns:GetRun() then ns:Print(L.OFFICIAL_RUN_STARTED) end
end

ns:On("PLAYER_LOGIN", function()
    C_Timer.After(5, function() ns:Guard("official hardcore", AdoptOfficialRun) end)
end)

------------------------------------------------------------------------------
-- Helpers for the rest of Epitaph
------------------------------------------------------------------------------

-- This character plays under the official ruleset (one life enforced by the game).
function ns:IsOfficial(run)
    run = run or self:GetRun()
    if run and run.official then return true end
    return self:IsOfficialHardcore() == true
end

-- Self-Found: no mail, auction house or trading, chosen at character creation.
-- Same caution as above: only calls that exist and answer count.
local SELF_FOUND_AURA = "Self-Found Adventurer"
function ns:IsSelfFound()
    local v = C_PlayerInfo and Truthy(C_PlayerInfo.IsSelfFoundActive)
    if v ~= nil then return v end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", SELF_FOUND_AURA, "HELPFUL")
        if ok and not ns.IsSecret(aura) then return aura ~= nil end
    end
    return nil
end
