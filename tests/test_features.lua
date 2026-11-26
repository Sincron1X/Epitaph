-- 0.8.0 features: rules, respects, mob tooltips, badge, graveyard, timeline.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
local level = 1
local function as(name, guid)
    _G.UnitName = function() return name end
    _G.UnitGUID = function() return "Player-1234-" .. guid end
    _G.UnitLevel = function() return level end
end
local captured = {}
local function capture()
    captured = {}
    C_ChatInfo.SendAddonMessage = function(_, msg, chatType) captured[#captured + 1] = { msg = msg, chatType = chatType } end
end
local function find(kind)
    for i = #captured, 1, -1 do if captured[i].msg:sub(1, #kind + 1) == kind .. "^" then return captured[i].msg end end
end

arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
as("Alice", "0AAAAAAA")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
SlashCmdList.EPITAPH("start")
local run = A.ns:GetRun()
check(run.levels and run.levels[1], "timeline starts at the start level")

-- Rules ----------------------------------------------------------------------
check(A.ns:CanEditRules(), "rules editable before the first level-up")
A.ns:SetRule("noAH", true); A.ns:SetRule("noMail", true)
check(A.ns:RulesCode(run) == "AM" and A.ns:RulesState(run) == "clean", "rules set, run is clean")
local closed = false
C_AuctionHouse = { CloseAuctionHouse = function() closed = true end }
A.fire("AUCTION_HOUSE_SHOW")
check(closed and (run.violations or 0) == 0, "enforce on: auction house closed, no violation")
A.ns.db.settings.enforceRules = false
A.fire("MAIL_SHOW")
check(run.violations == 1 and A.ns:RulesState(run) == "broken", "enforce off: violation recorded")
A.fire("TRADE_SHOW")
check(run.violations == 1, "rules not chosen are not enforced")

level = 2
A.fire("PLAYER_LEVEL_UP", 2)
check(not A.ns:CanEditRules() and A.ns:SetRule("noTrade", true) == false, "rules locked after the first level-up")
check(run.levels[2], "level-up recorded in the timeline")
capture()
A.ns:SendStatus()
local S = find("S")
check(S:find("%^AM%^1$"), "guild status carries rules and violations: " .. S)

-- Badge ----------------------------------------------------------------------
A.ns.UpdateBadge()
check(EpitaphBadge:IsShown(), "badge shown while alive")
A.ns.db.settings.badge = false; A.ns:Fire("SETTINGS_CHANGED")
check(not EpitaphBadge:IsShown(), "badge can be turned off")

-- Mob tooltip data -----------------------------------------------------------
A.ns:AddDeath({ id = "m-1", name = "X", level = 20, killer = "Hogger", npcID = 448, ts = 1, at = 1 })
A.ns:AddDeath({ id = "m-2", name = "Y", level = 25, killer = "Hogger", npcID = 448, ts = 2, at = 2 })
A.ns:AddDeath({ id = "m-3", name = "Z", level = 30, killer = "Falling", environmental = true, ts = 3, at = 3 })
local e = A.ns:MobDeaths(448, "Hogger")
check(e and e.count == 2 and e.min == 20 and e.max == 25, "mob tooltip data: 2 kills, levels 20-25")
check(A.ns:MobDeaths(nil, "Falling") == nil, "environmental deaths are not mobs")
A.ns:ClearDeaths()
check(A.ns:MobDeaths(448) and A.ns:MobDeaths(448).count == 2, "mob data survives clearing the log")

-- Respects -------------------------------------------------------------------
local other = { id = "o-1", name = "Bob", level = 12, ts = 5, at = 5, witnesses = {} }
A.ns:AddDeath(other)
check(A.ns:CanPayRespects(other), "can pay respects to someone else's death")
capture()
A.ns:PayRespects(other)
check(find("P") == "P^1^o-1", "respects sent")
check(not A.ns:CanPayRespects(other), "only once per death")

-- Alice dies; others pay respects; gravestone data
capture()
A.fire("CHAT_MSG_SAY", "for the horde", "Alice", nil, nil, nil, nil, nil, nil, nil, nil, nil, UnitGUID("player"))
A.ns:SetEpitaph("She had a plan")
A.fire("PLAYER_DEAD"); A.runTimers()
local myDeath = A.ns:GetRun().deathId
A.fire("CHAT_MSG_ADDON", "EPITAPH", "P^1^" .. myDeath, "CHANNEL", "Bob")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "P^1^" .. myDeath, "CHANNEL", "Carl")
A.fire("CHAT_MSG_ADDON", "EPITAPH", "P^1^" .. myDeath, "CHANNEL", "Bob") -- duplicate
A.runTimers()
local fallen = A.ns:FallenRuns()
check(#fallen == 1 and fallen[1].name == "Alice", "graveyard lists the fallen character")
local g = fallen[1]
check(g.respects == 2, "respects counted on the gravestone (" .. tostring(g.respects) .. ")")
check(g.epitaph == "She had a plan" and g.death and g.death.killer == "Bloodscalp Berserker", "gravestone has epitaph and killer")
check(g.class == "WARRIOR" and g.level == 2, "gravestone has class and level")

-- Graveyard page and full-screen view render
A.ns:ShowPage("graveyard")
check(A.ns.db.settings.lastPage == "graveyard", "graveyard tab renders")
A.ns:ShowGravestoneFullscreen(g)
check(EpitaphGravestoneView:IsShown(), "full-screen gravestone opens")
A.ns:ShowPage("run")
check(true, "run tab with rules and timeline renders")
print("feature tests passed")
