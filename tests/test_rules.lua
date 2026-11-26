-- Rules enforcement through all three watchers.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
Enum = { PlayerInteractionType = { TradePartner = 1, MailInfo = 17, Auctioneer = 21, GuildBanker = 10 } }

-- Fake Blizzard windows that remember their OnShow hooks
local function FakeWindow()
    local w = { shown = false, hooks = {} }
    function w:HookScript(_, fn) self.hooks[#self.hooks + 1] = fn end
    function w:IsShown() return self.shown end
    function w:Hide() self.shown = false end
    function w:Open() self.shown = true for _, fn in ipairs(self.hooks) do fn(self) end end
    return w
end
TradeFrame, MailFrame = FakeWindow(), FakeWindow()
local cancelled = 0
function CancelTrade() cancelled = cancelled + 1; TradeFrame.shown = false end
function CloseMail() MailFrame.shown = false end
function HideUIPanel(f) f:Hide() end

arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
_G.UnitLevel = function() return 1 end
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
SlashCmdList.EPITAPH("start")
A.ns:SetRule("noTrade", true)
A.ns:SetRule("noMail", true)
local run = A.ns:GetRun()

-- 3) the window itself (works even if no event fires)
TradeFrame:Open()
check(cancelled == 1 and not TradeFrame:IsShown(), "trade window closed by its own OnShow hook")
check((run.violations or 0) == 0, "blocked, not counted as a violation")

-- 2) modern interaction event, after the 2 s window
A.ns.TriggerRule("noTrade", "reset") -- same window again within 2 s: closes again
check(cancelled >= 2, "re-opened within 2 seconds: closed again")

-- simulate time passing
local t = GetTime
_G.GetTime = function() return t() + 10 end
A.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 17)
check(not MailFrame:IsShown(), "mailbox closed through the interaction event")

-- 1) dedicated event, enforcement off: recorded as a violation
_G.GetTime = function() return t() + 20 end
A.ns.db.settings.enforceRules = false
A.fire("TRADE_SHOW")
check(run.violations == 1, "enforce off: trade recorded as a violation")

-- one opening seen by several watchers counts once
TradeFrame:Open()
A.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 1)
check(run.violations == 1, "the same opening seen by three watchers counts once")
print("rules tests passed")
