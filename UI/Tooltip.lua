local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Mob tooltips: "Killed 12 Hardcore players (lvl 20-25)".
-- Built from the hot zone / mob data, which survives clearing the log.
------------------------------------------------------------------------------
local SKULL = "|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:14:14|t"

local byNpc, byName, dirty = {}, {}, true
ns:Listen("HEAT_CHANGED", function() dirty = true end)
ns:Listen("INIT", function() dirty = true end)

local function Add(index, key, level)
    local e = index[key]
    if not e then
        e = { count = 0 }
        index[key] = e
    end
    e.count = e.count + 1
    if level then
        e.min = math.min(e.min or level, level)
        e.max = math.max(e.max or level, level)
    end
end

local function Rebuild()
    wipe(byNpc); wipe(byName)
    for _, p in pairs(ns.db.heat) do
        if p.killer and not p.environmental then
            if p.npcID then Add(byNpc, p.npcID, p.level) end
            Add(byName, p.killer, p.level)
        end
    end
    dirty = false
end

-- Exposed for tests and other modules.
function ns:MobDeaths(npcID, name)
    if dirty then Rebuild() end
    return (npcID and byNpc[npcID]) or (name and byName[name]) or nil
end

local function OnUnit(tooltip)
    if tooltip ~= GameTooltip or not (ns.db and ns.db.settings.mobTooltip) then return end
    local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not ok or not unit or ns.IsSecret(unit) then return end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or isPlayer or ns.IsSecret(isPlayer) then return end

    local okG, guid = pcall(UnitGUID, unit)
    local npcID = okG and ns.NpcIdFromGuid and ns.NpcIdFromGuid(guid) or nil
    local name = ns.SafeText(UnitName(unit), 32)
    local e = ns:MobDeaths(npcID, name)
    if not e then return end

    local text = e.count == 1 and L.TT_MOB_KILLED_ONE or L.TT_MOB_KILLED:format(e.count)
    if e.min and e.max then
        text = text .. " " .. (e.min == e.max and L.TT_MOB_LEVEL:format(e.min) or L.TT_MOB_LEVELS:format(e.min, e.max))
    end
    tooltip:AddLine(SKULL .. " " .. text, 1, 0.35, 0.35)
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnUnit)
elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetUnit", OnUnit)
end
