--!strict
-- Unit tests for Shared/MonsterRigSpec (standalone Luau CLI).
-- NOTE for integration: match the require style used by the existing tests in this folder.
local MonsterRigSpec = require("../src/ReplicatedStorage/Shared/MonsterRigSpec")

local passed, failed = 0, 0
local function check(name: string, cond: boolean)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

for _, name in MonsterRigSpec.Names do
	local spec = MonsterRigSpec.get(name)
	check(name .. " exists", spec ~= nil)
	if spec then
		local problems = MonsterRigSpec.validate(spec)
		check(name .. " valid: " .. table.concat(problems, "; "), #problems == 0)
		check(name .. " has detail (>= 15 parts)", #spec.parts >= 15)
		local names = {}
		for _, p in spec.parts do
			table.insert(names, p.name)
		end
		check(name .. " nothing missing", #MonsterRigSpec.missingParts(name, names) == 0)
		check(name .. " eye height positive", spec.eyeHeight > 0)
	end
end

check("unknown monster", MonsterRigSpec.get("Nope") == nil)
check("missingParts reports", #MonsterRigSpec.missingParts("Copy", { "Root", "Torso" }) == 5)
check("crawler under vent height", (MonsterRigSpec.get("Crawler") :: any).eyeHeight < 2.4)

local bad = {
	name = "Bad",
	scale = 1,
	rootHeight = 1,
	eyeHeight = 1,
	parts = {
		{ name = "Root", size = { 1, 1, 1 }, pivot = { 0, 0, 0 }, offset = { 0, 0, 0 } },
		{
			name = "Arm",
			parent = "Hand",
			size = { 1, 1, 1 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
		},
		{
			name = "Hand",
			parent = "Root",
			size = { 0, 1, 1 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
		},
	},
	lights = { { part = "Ghost", color = { 1, 1, 1 }, range = 1, brightness = 1 } },
	required = { "Head" },
}
check("validate catches 4 problems", #MonsterRigSpec.validate(bad :: any) == 4)

print(`monster_rigs: {passed} passed, {failed} failed`)
if failed > 0 then
	error("monster_rigs tests failed")
end
