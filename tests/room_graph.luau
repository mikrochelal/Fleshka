--!strict
-- Unit tests for deterministic, story-gate-aware room graph routing.

local RoomGraph = require("../src/ReplicatedStorage/Shared/RoomGraph")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local edges = {
	{ id = "A-B", roomA = "A", roomB = "B" },
	{ id = "B-C", roomA = "B", roomB = "C" },
	{ id = "A-D", roomA = "A", roomB = "D" },
	{ id = "D-E", roomA = "D", roomB = "E" },
	{ id = "E-C", roomA = "E", roomB = "C" },
}

local sameRoom = RoomGraph.shortestRoute("A", "A", edges)
check("same-room route has no passages", sameRoom ~= nil and #sameRoom == 0)

local route = RoomGraph.shortestRoute("A", "C", edges)
check("route finds connected rooms", route ~= nil and #route == 2)
check(
	"route returns ordered transitions",
	route ~= nil and route[1].fromRoom == "A" and route[1].toRoom == "B" and route[2].toRoom == "C"
)

local noRoute = RoomGraph.shortestRoute("A", "Z", edges)
check("unconnected target has no route", noRoute == nil)

local lockedGateExcluded = RoomGraph.shortestRoute("A", "C", {
	{ id = "A-B", roomA = "A", roomB = "B" },
})
check("an omitted locked story passage blocks the route", lockedGateExcluded == nil)

local deterministic = RoomGraph.shortestRoute("A", "D", {
	{ id = "A-D2", roomA = "A", roomB = "D" },
	{ id = "A-D1", roomA = "A", roomB = "D" },
})
check(
	"parallel passage selection is deterministic",
	deterministic ~= nil and deterministic[1].edgeId == "A-D1"
)

print(`room graph: {total - failures}/{total} checks passed`)
if failures > 0 then
	error(`{failures} room graph check(s) failed`)
end
