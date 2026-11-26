local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------------
-- Optional run rules (self-found style). Chosen before the first level-up of
-- the run, then locked. When a rule would be broken:
--   * enforce on  (default): the window is closed right away, nothing happens
--   * enforce off: the break is recorded and the run is no longer "clean"
--
-- Each rule is watched three independent ways, so it works whatever events
-- the client fires: the dedicated event (e.g. TRADE_SHOW), the modern
-- PLAYER_INTERACTION_MANAGER_FRAME_SHOW event, and the Blizzard window's own
-- OnShow (TradeFrame, MailFrame, AuctionHouseFrame, GuildBankFrame).
------------------------------------------------------------------------------
local function Try(fn, ...)
    if type(fn) == "function" then pcall(fn, ...) end
end

local function HidePanel(frame)
    if frame and frame.IsShown and frame:IsShown() then
        if HideUIPanel then Try(HideUIPanel, frame) end
        if frame:IsShown() then Try(frame.Hide, frame) end
    end
end

local function CloseAuction()
    if C_AuctionHouse then Try(C_AuctionHouse.CloseAuctionHouse) end
    Try(CloseAuctionHouse)
    HidePanel(AuctionHouseFrame or AuctionFrame)
end

local function CloseTradeWindow()
    Try(CancelTrade)
    Try(CloseTrade)
    HidePanel(TradeFrame)
end

local function CloseMailbox()
    Try(CloseMail)
    HidePanel(MailFrame)
end

local function CloseGuildBank()
    Try(CloseGuildBankFrame)
    HidePanel(GuildBankFrame)
end

local IT = Enum and Enum.PlayerInteractionType or {}

ns.RULES = {
    { key = "noAH", code = "A", label = "RULE_NOAH", close = CloseAuction,
      events = { "AUCTION_HOUSE_SHOW" }, interaction = IT.Auctioneer,
      frames = { "AuctionHouseFrame", "AuctionFrame" }, lod = { "Blizzard_AuctionHouseUI", "Blizzard_AuctionUI" } },
    { key = "noMail", code = "M", label = "RULE_NOMAIL", close = CloseMailbox,
      events = { "MAIL_SHOW" }, interaction = IT.MailInfo,
      frames = { "MailFrame" } },
    { key = "noTrade", code = "T", label = "RULE_NOTRADE", close = CloseTradeWindow,
      events = { "TRADE_SHOW" }, interaction = IT.TradePartner,
      frames = { "TradeFrame" } },
    { key = "noGuildBank", code = "G", label = "RULE_NOGBANK", close = CloseGuildBank,
      events = { "GUILDBANKFRAME_OPENED" }, interaction = IT.GuildBanker,
      frames = { "GuildBankFrame" }, lod = { "Blizzard_GuildBankUI" } },
}
local BY_KEY = {}
for _, r in ipairs(ns.RULES) do BY_KEY[r.key] = r end

function ns:CanEditRules()
    local run = self:GetRun()
    if not (run and run.status == "alive") then return false end
    return UnitLevel("player") <= (run.startedLevel or 1)
end

function ns:SetRule(key, on)
    if not BY_KEY[key] or not self:CanEditRules() then return false end
    local run = self:GetRun()
    run.rules = run.rules or {}
    run.rules[key] = on and true or nil
    self:Fire("RUN_CHANGED", run)
    return true
end

function ns:HasRule(key, run)
    run = run or self:GetRun()
    return run and run.rules and run.rules[key] and true or false
end

-- "none" | "clean" | "broken"
function ns:RulesState(run)
    if not run or not run.rules or not next(run.rules) then return "none" end
    return (run.violations or 0) > 0 and "broken" or "clean"
end

-- Compact code for addon messages: active rule letters, e.g. "AMT".
function ns:RulesCode(run)
    local out = {}
    for _, r in ipairs(self.RULES) do
        if run and run.rules and run.rules[r.key] then out[#out + 1] = r.code end
    end
    return table.concat(out)
end

------------------------------------------------------------------------------
-- Enforcement
------------------------------------------------------------------------------
local last = {} -- one window opening can trigger several watchers: handle it once

local function Trigger(rule, source)
    local run = ns:GetRun()
    if not (run and run.status == "alive" and run.rules and run.rules[rule.key]) then return end
    local now = GetTime()
    if last[rule.key] and now - last[rule.key] < 2 then
        if ns.db.settings.enforceRules then rule.close() end -- make sure it stays closed
        return
    end
    last[rule.key] = now
    ns:Debug("rule", rule.key, "triggered by", source)
    if ns.db.settings.enforceRules then
        rule.close()
        ns:Print(L.RULE_BLOCKED, L[rule.label])
    else
        run.violations = (run.violations or 0) + 1
        run.broken = run.broken or {}
        run.broken[rule.key] = (run.broken[rule.key] or 0) + 1
        ns:Print(L.RULE_BROKEN, L[rule.label])
        ns:Fire("RUN_CHANGED", run)
        if ns.SendStatus then ns:SendStatus() end
    end
end
ns.TriggerRule = function(key, source) if BY_KEY[key] then Trigger(BY_KEY[key], source) end end

-- 1) Dedicated events
for _, rule in ipairs(ns.RULES) do
    for _, ev in ipairs(rule.events) do
        ns:On(ev, function() Trigger(rule, ev) end)
    end
end

-- 2) Modern interaction manager event
local byInteraction = {}
for _, rule in ipairs(ns.RULES) do
    if rule.interaction then byInteraction[rule.interaction] = rule end
end
ns:On("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(_, kind)
    local rule = byInteraction[kind]
    if rule then Trigger(rule, "interaction") end
end)

-- 3) The Blizzard windows themselves (some are load-on-demand)
local hooked = {}
local function HookFrames()
    for _, rule in ipairs(ns.RULES) do
        for _, name in ipairs(rule.frames) do
            local frame = _G[name]
            if frame and not hooked[name] and frame.HookScript then
                hooked[name] = true
                frame:HookScript("OnShow", function() Trigger(rule, name) end)
            end
        end
    end
end

ns:On("PLAYER_LOGIN", HookFrames)
ns:On("ADDON_LOADED", function(_, name)
    for _, rule in ipairs(ns.RULES) do
        for _, addon in ipairs(rule.lod or {}) do
            if name == addon then HookFrames() return end
        end
    end
end)
