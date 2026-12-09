--!strict
-- Unit tests for the door rules: `luau tests/doors.luau`

local Rules = require("../src/ServerScriptService/Systems/DoorSystem/Rules")
local PassagePlacement = require("../src/ServerStorage/DevTools/MapGenerator/PassagePlacement")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 0.001
end

local ordinaryInitial = Rules.initialState(false, true)
check("ordinary door starts unlocked", not ordinaryInitial.locked)
check("ordinary door starts physically open", ordinaryInitial.isOpen)
local storyInitial = Rules.initialState(true, true)
check("story gate starts locked", storyInitial.locked)
check("story gate starts physically closed", not storyInitial.isOpen)

-- Status lights use panel-local coordinates and follow the panel's actual width axis.
local xWide = { x = 10, y = 4, z = 30, sx = 4, sy = 7.4, sz = 0.4 }
local leftX = PassagePlacement.statusLightPosition(xWide, -1)
local rightX = PassagePlacement.statusLightPosition(xWide, 1)
check("X-wide panel left light follows width", close(leftX.x, 8.2) and close(leftX.z, 30))
check("X-wide panel right light follows width", close(rightX.x, 11.8) and close(rightX.z, 30))
check("X-wide panel lights sit on the header", close(leftX.y, 7.95) and close(rightX.y, 7.95))

local zWide = { x = -6, y = -2, z = 12, sx = 0.4, sy = 7.4, sz = 5 }
local leftZ = PassagePlacement.statusLightPosition(zWide, -1)
local rightZ = PassagePlacement.statusLightPosition(zWide, 1)
check("Z-wide panel left light follows width", close(leftZ.x, -6) and close(leftZ.z, 9.7))
check("Z-wide panel right light follows width", close(rightZ.x, -6) and close(rightZ.z, 14.3))
check("Z-wide panel lights use local height", close(leftZ.y, 1.95) and close(rightZ.y, 1.95))

print(`doors: {total - failures}/{total} checks passed`)
if failures > 0 then
	error(`{failures} door test(s) failed`)
end
