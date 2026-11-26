-- Forever names have a first and last name; senders may come back without
-- the space, with a realm, or in another case.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Andrea" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
local i = 0
local function death(name, sender)
    i = i + 1
    local id = "0EEEEEE" .. i .. "-179568000" .. i
    A.fire("CHAT_MSG_ADDON", "EPITAPH",
        "D^1^" .. id .. "^" .. name .. "^5^PALADIN^Human^^Valle di Rovotorto^1434^500^500^Wolf^^^^60^^^^", "CHANNEL", sender)
    return A.ns:GetDeath(id)
end
check(death("Epitaph Soulgrave", "Epitaph Soulgrave"), "same name with a space")
check(death("Epitaph Soulgrave", "EpitaphSoulgrave-Forever"), "space dropped and realm added")
check(death("Epitaph Soulgrave", "epitaph soulgrave"), "different case")
check(not death("Epitaph Soulgrave", "Someone Else"), "another player cannot announce my death")
check(A.ns.commDiag.lastNameMismatch == "Epitaph Soulgrave vs Someone Else", "mismatch kept for /ep diag")
local d = death("Dom Theguy", "Dom Theguy-Forever")
check(d and A.ns.lastBanner and A.ns.lastBanner.shown, "banner shown for a two-word name in my zone")
SlashCmdList.EPITAPH("diag")
print("name tests passed")
