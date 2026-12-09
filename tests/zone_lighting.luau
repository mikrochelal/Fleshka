--!strict
-- Unit tests for Shared/ZoneLighting and Config/ZoneLightingConfig (standalone Luau CLI).
-- NOTE for integration: match the require style used by the existing tests in this folder.
local ZoneLighting = require("../src/ReplicatedStorage/Shared/ZoneLighting")
local Config = require("../src/ReplicatedStorage/Config/ZoneLightingConfig")

local passed, failed = 0, 0
local function check(name: string, cond: boolean)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

local function v(x: number, y: number, z: number)
	return { x = x, y = y, z = z }
end

for _, area in { "I", "J", "K", "L", "M", "N" } do
	check(`stable zone id {area} is recognized`, ZoneLighting.normalizeArea(area) == area)
	check(
		`zone sample resolves to {area}`,
		ZoneLighting.areaAt({ { area = area, localPos = v(0, 0, 0), size = v(10, 10, 10) } })
			== area
	)
end

-- areaAt
check("no zones -> nil", ZoneLighting.areaAt({}) == nil)
for legacy, id in
	{
		Entrance = "A",
		Corridors = "B",
		Laboratory = "C",
		CommCenter = "D",
		Medical = "E",
		Archives = "F",
		Power = "G",
		Containment = "H",
	}
do
	check(`legacy zone name {legacy} maps to {id}`, ZoneLighting.normalizeArea(legacy) == id)
	check(
		`legacy zone sample resolves to {id}`,
		ZoneLighting.areaAt({ { area = legacy, localPos = v(0, 0, 0), size = v(10, 10, 10) } })
			== id
	)
end
check(
	"outside -> nil",
	ZoneLighting.areaAt({ { area = "A", localPos = v(20, 0, 0), size = v(10, 10, 10) } }) == nil
)
check(
	"inside -> A",
	ZoneLighting.areaAt({ { area = "A", localPos = v(4, 0, -4), size = v(10, 10, 10) } }) == "A"
)
check("smallest wins", ZoneLighting.areaAt({
	{ area = "B", localPos = v(1, 1, 1), size = v(200, 20, 40) },
	{ area = "C", localPos = v(1, 1, 1), size = v(20, 20, 20) },
}) == "C")
check(
	"edge counts as inside",
	ZoneLighting.areaAt({ { area = "H", localPos = v(5, 5, 5), size = v(10, 10, 10) } }) == "H"
)

-- pickTier
check(
	"override wins",
	ZoneLighting.pickTier({ override = "High", touch = true, keyboard = false, savedQuality = 1 })
		== "High"
)
check(
	"bad override ignored",
	ZoneLighting.pickTier({ override = "Ultra", touch = false, keyboard = true, savedQuality = 10 })
		== "High"
)
check(
	"phone -> Low",
	ZoneLighting.pickTier({ touch = true, keyboard = false, savedQuality = 10 }) == "Low"
)
check(
	"auto PC -> Medium",
	ZoneLighting.pickTier({ touch = false, keyboard = true, savedQuality = 0 }) == "Medium"
)
check(
	"quality 2 -> Low",
	ZoneLighting.pickTier({ touch = false, keyboard = true, savedQuality = 2 }) == "Low"
)
check(
	"quality 5 -> Medium",
	ZoneLighting.pickTier({ touch = false, keyboard = true, savedQuality = 5 }) == "Medium"
)
check(
	"quality 9 -> High",
	ZoneLighting.pickTier({ touch = false, keyboard = true, savedQuality = 9 }) == "High"
)

-- every preset in the config is valid and every area A-N exists
for _, area in { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N" } do
	check("preset exists " .. area, Config.Presets[area] ~= nil)
end
for name, preset in Config.Presets do
	local problems = ZoneLighting.validate(name, preset :: any)
	check("preset valid " .. name .. " " .. table.concat(problems, "; "), #problems == 0)
end
for name, preset in Config.Overrides do
	local problems = ZoneLighting.validate(name, preset :: any)
	check("override valid " .. name .. " " .. table.concat(problems, "; "), #problems == 0)
end
check("default preset exists", Config.Presets[Config.Default] ~= nil)
check("validate catches bad value", #ZoneLighting.validate("X", { fogDensity = 2 }) > 0)

print(`zone_lighting: {passed} passed, {failed} failed`)
if failed > 0 then
	error("zone_lighting tests failed")
end
