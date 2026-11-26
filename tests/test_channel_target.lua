-- Forever answered 6 (TargetRequired) to CHANNEL with a numeric string.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
for _, accepted in ipairs({ "number", "name", "none" }) do
    arg = { ".", "Alice" }
    local A = dofile("tests/harness.lua")
    local good = 0
    local tries = 0
    C_ChatInfo.SendAddonMessage = function(_, msg, chatType, target)
        if chatType ~= "CHANNEL" then return 0 end
        tries = tries + 1
        if accepted == "number" and type(target) == "number" then good = good + 1 return 0 end
        if accepted == "name" and target == "EpitaphDeaths" then good = good + 1 return 0 end
        return 6
    end
    A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
    tries, good = 0, 0
    A.ns:Ping(); A.ns:Ping(); A.ns:Ping()
    if accepted == "none" then
        check(tries == 0 and A.ns:IsRouteDead("CHANNEL"), "no form works: gave up after probing at login")
    else
        check(good == 3, accepted .. ": every ping went out on the channel")
        -- the form was learned at login, so the pings go straight out
        check(tries == 3, accepted .. ": form remembered, no probing (" .. tries .. ")")
        check(A.ns:HasChannel(), accepted .. ": channel still counts as a route")
    end
end
print("channel target tests passed")
