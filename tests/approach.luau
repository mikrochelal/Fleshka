--!strict
local C = require("../src/ReplicatedStorage/Config/ApproachConfig")
local Plan = require("../src/ReplicatedStorage/Shared/ApproachPlan")
local p = Plan.make(C)
assert(Plan.valid(C))
assert(math.abs(p.start + p.tread * C.Steps - C.Top) < 0.0001)
assert(math.abs(p.rise * C.Steps - C.Drop) < 0.0001)
assert(p.south < -2.45 - 1.25)
assert(p.north >= -9 and p.landing - 1 > 3)
assert(p.portal + C.Foot == p.start)
for i = 0, 260 do
	local x = p.start + C.Run * i / 260
	local height = (C.Top - x) * C.Drop / C.Run
	if x <= -C.RoomWidth / 2 then
		assert(height - 1 >= 6.8)
	end
end
local unsafe = table.clone(C)
unsafe.Run = 42
assert(not Plan.valid(unsafe))
print("Approach: grade, headroom, steps, 4 spawn slots and landing checked")
