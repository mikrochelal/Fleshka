--!strict
-- Unit tests for Shared/MonsterDebugFormat (standalone Luau CLI).
local Format = require("../src/ReplicatedStorage/Shared/MonsterDebugFormat")

local passed, failed = 0, 0
local function check(name: string, cond: boolean)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

local full = Format.lines({
	name = "Copy",
	state = "Investigating",
	stage = "Hunting",
	order = "Herd (1, 0, 2)",
	why = "heard sprint",
	target = { x = 3, y = 0, z = 4 },
	self = { x = 0, y = 0, z = 0 },
})
check("header", full[1] == "Copy · Investigating · Hunting")
check("target distance", full[2] == "target: 5 studs")
check("order line", full[3] == "order: Herd (1, 0, 2)")
check("why line", full[4] == "why: heard sprint")
check("no empty lines", #full == 4)

local bare = Format.lines({ self = { x = 0, y = 0, z = 0 } })
check("missing values are safe", #bare == 1 and bare[1] == "? · ?")

print(`monster_debug: {passed} passed, {failed} failed`)
if failed > 0 then
	error("monster_debug tests failed")
end
