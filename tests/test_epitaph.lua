local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
local function as(name, guid)
    _G.UnitName = function() return name end
    _G.UnitGUID = function() return "Player-1234-" .. guid end
end
local captured = {}
local function capture()
    captured = {}
    C_ChatInfo.SendAddonMessage = function(_, msg, chatType) captured[#captured + 1] = { msg = msg, chatType = chatType } end
end
local function find(kind)
    for i = #captured, 1, -1 do if captured[i].msg:sub(1, #kind + 1) == kind .. "^" then return captured[i].msg end end
end

-- Alice: epitaph written while alive travels with the death
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
SlashCmdList.EPITAPH("start")
SlashCmdList.EPITAPH("epitaph Era Solo Un Altro Pull ^|")
check(A.ns:GetRun().epitaph == "Era Solo Un Altro Pull", "epitaph set by command, case kept, cleaned")
A.ns:SetEpitaph("Qui giace Alice, morta come ha vissuto: di fretta")
check(A.ns:GetRun().epitaph:find("di fretta"), "epitaph can be changed while alive")
capture()
A.fire("PLAYER_DEAD"); A.runTimers()
local D = find("D")
check(D and D:find("di fretta"), "epitaph included in the death announcement")
check(not (EpitaphDialog and EpitaphDialog:IsShown()), "no prompt when the epitaph already exists")
check(not A.ns:CanEditEpitaph(), "epitaph is final after death")
check(A.ns:SetEpitaph("nuovo") == false, "cannot rewrite after death")

-- Bob receives it
arg = { ".", "Bob" }
local B = dofile("tests/harness.lua")
B.fire("ADDON_LOADED", "Epitaph")
as("Bob", "0BBBBBBB")
B.fire("CHAT_MSG_ADDON", "EPITAPH", D, "CHANNEL", "Alice")
local idA
for id, rec in pairs(B.ns.db.deaths) do idA = id end
check(B.ns.db.deaths[idA].epitaph:find("di fretta"), "receiver stores the epitaph")

-- Carl dies without an epitaph: prompt, then writes it once
arg = { ".", "Carl" }
local C = dofile("tests/harness.lua")
as("Carl", "0CCCCCCC")
C.fire("ADDON_LOADED", "Epitaph"); C.fire("PLAYER_LOGIN"); C.runTimers()
C.ns.db.settings.guildChat = true
SlashCmdList.EPITAPH("start")
capture(); CHAT = {}
C.fire("PLAYER_DEAD"); C.runTimers()
check(EpitaphDialog and EpitaphDialog:IsShown() and EpitaphDialog.edit:IsShown(), "Epitaph's own prompt shown after dying without an epitaph")
EpitaphDialog:Hide()
check(C.ns:CanEditEpitaph(), "can write it once after death")
local carlDeath = C.ns:GetRun().deathId
C.ns:SetEpitaph("Avevo ragione io")
local E = find("E")
check(E == "E^1^" .. carlDeath .. "^Avevo ragione io", "late epitaph broadcast: " .. tostring(E))
check(CHAT[#CHAT].msg:find("Epitaph of Carl"), "late epitaph written in guild chat: " .. CHAT[#CHAT].msg)
check(not C.ns:CanEditEpitaph(), "locked after writing it")

-- Bob gets Carl's death and then the late epitaph; forgeries are ignored
local Dc = find("D")
as("Bob", "0BBBBBBB")
B.fire("CHAT_MSG_ADDON", "EPITAPH", Dc, "CHANNEL", "Carl")
B.fire("CHAT_MSG_ADDON", "EPITAPH", "E^1^" .. carlDeath .. "^falso", "CHANNEL", "Mallory")
check(B.ns.db.deaths[carlDeath].epitaph == nil, "epitaph from someone else is ignored")
B.fire("CHAT_MSG_ADDON", "EPITAPH", E, "CHANNEL", "Carl")
check(B.ns.db.deaths[carlDeath].epitaph == "Avevo ragione io", "late epitaph applied")

-- History replies carry the epitaph, and the witness count after it
local msg = B.ns.BuildDeathMessage(B.ns.db.deaths[carlDeath], { "R", 1, "Dan" }, { 4 })
local f = { strsplit("^", msg) }
local rec, nxt = B.ns.DecodeDeathFields(f, 4, "Bob")
check(rec.epitaph == "Avevo ragione io" and tonumber(f[nxt]) == 4, "R message: epitaph and witnesses decoded")

-- Worst case still fits, epitaph kept over last words
local long = { id = "X-1", name = "Ünïcødé", level = 60, class = "PRIEST", race = "Scourge",
    guild = string.rep("G", 24), zone = string.rep("Z", 32), mapID = 1434, x = 0.5, y = 0.5,
    killer = string.rep("K", 32), spell = string.rep("S", 32), played = 9999999, alive = 9999999,
    npcID = 123456, lastWords = string.rep("w", 80), epitaph = string.rep("e", 60) }
local big = B.ns.BuildDeathMessage(long)
check(#big <= 255, "worst case fits in " .. #big .. " bytes")
check(big:find(string.rep("e", 30)), "epitaph survives trimming")
-- Writing it through Epitaph's dialog, and feedback as an on-screen notification
arg = { ".", "Dan" }
local Dn = dofile("tests/harness.lua")
as("Dan", "0DDDDDDD")
Dn.fire("ADDON_LOADED", "Epitaph"); Dn.fire("PLAYER_LOGIN"); Dn.runTimers()
SlashCmdList.EPITAPH("start")
SlashCmdList.EPITAPH("epitaph")
check(EpitaphDialog:IsShown() and EpitaphDialog.edit:IsShown(), "/ep epitaph opens the dialog with a text field")
EpitaphDialog.edit:SetText("Written in the dialog")
EpitaphDialog.accept._script_OnClick(EpitaphDialog.accept)
check(Dn.ns:GetRun().epitaph == "Written in the dialog", "dialog saves the epitaph")
check(EpitaphToast:IsShown(), "feedback shown as an Epitaph notification, not in chat")
Dn.ns:ShowPage("run")
print("epitaph tests passed")
