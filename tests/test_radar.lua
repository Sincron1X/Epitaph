-- Danger radar: deadly ground, deadly creature, close call.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Radar" }
local A = dofile("tests/harness.lua")
local toasts = {}
A.fire("ADDON_LOADED", "Epitaph"); A.fire("PLAYER_LOGIN"); A.runTimers()
A.ns.Print = function(_, fmt, ...) toasts[#toasts + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt end
check(A.ns.db.settings.radar == true, "radar on by default")
-- player: level 23, map 1434 at 0.4321, 0.5678 (harness)

local n = 0
local function death(t)
    n = n + 1
    t.id = t.id or ("0R00000" .. n .. "-" .. (1795000000 + n))
    t.name = t.name or ("Victim" .. n)
    t.mapID = t.mapID or 1434
    t.at = t.at or (time() - 3600)
    t.ts = t.at
    A.ns:AddDeath(t)
end
death({ x = 0.430, y = 0.570, level = 22, killer = "Raptor", npcID = 1018 })
death({ x = 0.440, y = 0.560, level = 23, killer = "Raptor", npcID = 1018 })
death({ x = 0.425, y = 0.565, level = 25, killer = "Raptor", npcID = 1018 })
death({ x = 0.435, y = 0.572, level = 21, killer = "Bear" })
death({ x = 0.431, y = 0.569, level = 40, killer = "Raptor", npcID = 1018 }) -- other level: ignored
death({ x = 0.900, y = 0.100, level = 23, killer = "Raptor", npcID = 1018 }) -- far away: ignored

-- deadly ground
local count, top = A.ns:RadarArea()
check(count == 4 and top == "Raptor", "4 deaths around my level here, most to Raptor")
toasts = {}
A.ns.RadarCheckArea()
check(#toasts == 1 and toasts[1]:find("Deadly ground: 4 players around your level died here, most to Raptor"), "deadly ground warning")
A.ns.RadarCheckArea()
check(#toasts == 1, "no repeat while standing in the same spot")

-- deadly creature: npc 1018, 3 deaths within +/-3 levels of 23 (22, 23, 25 near + 23 far)
function UnitGUID(unit) return unit == "target" and "Creature-0-1234-0-12-1018-00001ABC" or "Player-1234-0RRRRRRR" end
local realName = UnitName
function UnitName(unit) if unit == "target" then return "Vale Raptor" end return realName(unit) end
toasts = {}
A.fire("PLAYER_TARGET_CHANGED")
check(#toasts == 1 and toasts[1]:find("Careful: Vale Raptor killed 4 players around your level %(levels 22%-25%)"), "deadly creature warning (" .. tostring(toasts[1]) .. ")")
A.fire("PLAYER_TARGET_CHANGED")
check(#toasts == 1, "no repeat for the same creature")
function UnitGUID(unit) return unit == "target" and "Creature-0-1234-0-12-99-00001ABC" or "Player-1234-0RRRRRRR" end
A.fire("PLAYER_TARGET_CHANGED")
check(#toasts == 1, "harmless creature: no warning")

-- close call: a death just now, a few steps away
toasts = {}
death({ name = "Dd Dire", class = "MAGE", x = 0.433, y = 0.568, level = 20, killer = "Wolf", at = time() })
check(#toasts == 1 and toasts[1]:find("Close call: .*Dd Dire.* just fell near you, killed by Wolf"), "close call without map size")
C_Map.GetMapWorldSize = function() return 4000, 2700 end
toasts = {}
death({ name = "Eva", x = 0.4361, y = 0.5678, level = 20, at = time() })
check(#toasts == 1 and toasts[1]:find("just fell 16 yards from you"), "close call in yards (" .. tostring(toasts[1]) .. ")")
toasts = {}
death({ name = "Old", x = 0.433, y = 0.568, level = 20, at = time() - 3600 })
check(#toasts == 0, "an old death is not a close call")

-- radar off: silence
A.ns.db.settings.radar = false
toasts = {}
death({ name = "Quiet", x = 0.433, y = 0.568, level = 20, at = time() })
A.fire("PLAYER_TARGET_CHANGED")
check(#toasts == 0, "radar off: no warnings")
print("radar tests passed")
