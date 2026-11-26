local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok - " .. msg) end
EllesmereUI = nil
arg = { ".", "Alice" }
local A = dofile("tests/harness.lua")
A.fire("ADDON_LOADED", "Epitaph")
A.fire("PLAYER_LOGIN"); A.runTimers()
local Heat = A.ns.Heat

local r, g, b = Heat.Color(0); check(r == 0 and g == 1, "t=0 is green")
r, g, b = Heat.Color(0.5); check(r == 1 and g == 1, "t=0.5 is yellow")
r, g, b = Heat.Color(1); check(r == 1 and g == 0, "t=1 is red")

local deaths = {}
local function add(id, x, y, killer, map) deaths[id] = { mapID = map or 1434, x = x, y = y, killer = killer } end
for i = 1, 6 do add("a" .. i, 0.401 + i * 0.001, 0.502, "Hogger") end   -- hotspot: 6 deaths
add("b1", 0.80, 0.20, "Murloc")                                          -- lone death
add("c1", 0.81, 0.21, "Murloc"); add("c2", 0.809, 0.205, "Wolf")         -- small cluster
add("z1", 0.5, 0.5, "Elsewhere", 1429)                                   -- other map
add("n1", nil, nil, "NoCoords")
local cells, max = Heat.Compute(deaths, 1434)
check(max >= 6, "hottest area heat >= 6 (" .. max .. ")")
check(#cells == 3 or #cells == 2, "deaths grouped into cells (" .. #cells .. ")")
check(cells[#cells].count == 6 and cells[#cells].t == 1, "hottest cell drawn last and fully red")
check(cells[#cells].area == 6, "tooltip area count for the hotspot")
check(cells[1].t < 0.5, "lone death is in the green-yellow range")
local top = Heat.TopKillers(cells[#cells], 3)
check(top[1].name == "Hogger" and top[1].count == 6, "top killer in the hotspot")

local few = Heat.Compute({ x1 = { mapID = 1, x = 0.5, y = 0.5 } }, 1)
check(few[1].t < 0.5, "a single death on a map is never red")

-- render with the map open
for id, d in pairs(deaths) do d.ts = 1; A.ns.db.deaths[id] = d end
WorldMapFrame:Show()
Heat.Render()
check(true, "render with the world map open runs without errors")
A.ns:SetHeatmap(false)
check(A.ns.db.settings.heatmap == false, "heatmap can be turned off")
SlashCmdList.EPITAPH("heatmap on")
check(A.ns.db.settings.heatmap == true, "/ep heatmap on works")
-- Hot zones are kept apart from the log
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
wipe(A.ns.db.deaths); wipe(A.ns.db.heat)
A.ns:AddDeath({ id = "h-1", name = "X", level = 10, mapID = 1434, x = 0.3, y = 0.3, killer = "Wolf", ts = 1, at = 1 })
A.ns:AddDeath({ id = "h-2", name = "Y", level = 12, mapID = 1434, x = 0.31, y = 0.3, killer = "Wolf", ts = 2, at = 2 })
A.ns:AddDeath({ id = "h-3", name = "Z", level = 12 }) -- no coordinates: no hot zone point
check(count(A.ns.db.heat) == 2, "deaths with coordinates become hot zone points")
A.ns:DeleteDeath("h-1")
check(count(A.ns.db.heat) == 2, "deleting a log row keeps its hot zone")
A.ns:ClearDeaths()
check(count(A.ns.db.deaths) == 0 and count(A.ns.db.heat) == 2, "clearing the log keeps the hot zones")
local cellsAfter = Heat.Compute(A.ns.db.heat, 1434)
check(#cellsAfter == 1 and cellsAfter[1].count == 2, "hot zones still computed after clearing the log")
A.ns:ClearHeat()
check(count(A.ns.db.heat) == 0, "hot zones have their own reset")

-- Migration: deaths saved by older versions become hot zone points on load.
EpitaphDB = { deaths = { old = { id = "old", name = "Q", level = 5, mapID = 1, x = 0.1, y = 0.1, ts = 5 } } }
A.fire("ADDON_LOADED", "Epitaph")
check(A.ns.db.heat.old and A.ns.db.heat.old.mapID == 1, "older deaths migrated into hot zones")

A.ns:ShowPage("settings")
print("heat tests passed")
