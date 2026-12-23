--!strict
local Layout = require("../src/ServerStorage/DevTools/MapGenerator/Layout")
local Shell = require("../src/ServerStorage/DevTools/MapGenerator/Plan")
local Plan = require("../src/ReplicatedStorage/Shared/SectorPlan")
local Sketch = require("../src/ReplicatedStorage/Shared/SectorSketch")
local C = require("../src/ReplicatedStorage/Config/SectorConfig")
local Trials = require("../src/ReplicatedStorage/Config/TrialConfig")
local Props = require("../src/ServerScriptService/Data/PropList")
local Placement = require("../src/ServerScriptService/Systems/WorldProps/Placement")
local inventory: { [string]: Plan.Spec } =
	require("../src/ServerScriptService/Data/SectorInventory") :: any
local builders: { [string]: (any) -> () } = {}
local function register(group: { [string]: (any) -> () })
	for k, fn in group do
		assert(not builders[k], k)
		builders[k] = fn
	end
end
register(require("../src/ReplicatedStorage/Config/StationInstruments"))
register(require("../src/ReplicatedStorage/Config/StationMachinery"))
register(require("../src/ReplicatedStorage/Config/StationWards"))
register(require("../src/ReplicatedStorage/Config/StationStores"))

local used, letters, missing = {}, {}, {}
local count, total = 0, 0
for _, room in Shell.build(Layout).rooms do
	local name = room.room.name
	local spec = assert(inventory[name], name)
	assert(#spec.plate > 0 and builders[spec.kind], name)
	local f = room.floor
	local blocked = Plan.reserved(C, name, f.sx, f.sz, Trials.Rooms, Props, Placement)
	local walls: { Plan.Rect } = {}
	for _, w in room.walls do
		if w.sy >= room.zone.sy - 0.1 and not w.sign and math.min(w.sx, w.sz) <= 1.1 then
			table.insert(walls, { x = w.x - f.x, z = w.z - f.z, sx = w.sx, sz = w.sz })
		end
	end
	for _, prop in Layout.props do
		if prop.room == name then
			table.insert(
				blocked,
				{ x = prop.x - f.x, z = prop.z - f.z, sx = prop.sx, sz = prop.sz }
			)
		end
	end
	local placed = Plan.pick(C, walls, blocked, spec.kind, spec.face, nil)
	if not placed then
		table.insert(missing, name)
		continue
	end
	assert(Plan.clear(placed.bounds, blocked, C.ServiceGap), name)
	assert(placed.scale >= C.MinimumScale and placed.scale <= 1)
	assert(placed.nx * placed.x + placed.nz * placed.z < 0, name)
	assert(math.abs(placed.bounds.x) + placed.bounds.sx / 2 <= f.sx / 2 + 0.001, name)
	assert(math.abs(placed.bounds.z) + placed.bounds.sz / 2 <= f.sz / 2 + 0.001, name)
	local again = Plan.pick(C, walls, blocked, spec.kind, spec.face, nil)
	assert(again and again.x == placed.x and again.z == placed.z)
	count += 1
	total += 1
	letters[name:sub(1, 1)] = true
	used[spec.kind] = true
	if spec.second then
		local other = Plan.pick(C, walls, blocked, spec.second, nil, placed)
		if other then
			assert(Plan.clear(other.bounds, blocked, C.ServiceGap))
			assert(
				Plan.clear(other.bounds, { placed.bounds }, C.ServiceGap)
					and other.face ~= placed.face
			)
			used[spec.second] = true
			total += 1
		end
	end
end
local n, forms = 0, 0
for _ in letters do
	n += 1
end
print("Sector walls", count, total, n, "Missing", table.concat(missing, ", "))
local errors = 0
local materials =
	{ Metal = true, Neon = true, Fabric = true, Concrete = true, SmoothPlastic = true, Wood = true }
for kind, draw in builders do
	local p = Sketch.new("TEST")
	draw(p)
	local width = C.Widths[kind] or C.Width
	for _, e in p.pieces do
		local ca, sa = math.abs(math.cos(e.angle)), math.abs(math.sin(e.angle))
		local x = math.abs(e.x) + (ca * e.w + sa * e.h) * 0.5
		local y = (sa * e.w + ca * e.h) * 0.5
		if
			x > width * 0.5 + 0.001
			or e.y - y < -0.001
			or e.y + y > C.Height + 0.001
			or e.z - e.d / 2 < -0.001
			or e.z + e.d / 2 > C.Depth + 0.001
		then
			print("Out of bounds", kind, e.name, x, e.y - y, e.y + y, e.z - e.d / 2, e.z + e.d / 2)
			errors += 1
		end
		assert(math.min(e.w, e.h, e.d) > 0)
		assert(C.Palette[e.color] or e.color == "Sector", kind .. e.color)
		assert(materials[e.material], kind .. e.material)
	end
	assert(used[kind] and #p.pieces >= 10, kind)
	forms += 1
end
assert(Plan.pick(C, { { x = 0, z = -6, sx = 1.5, sz = 1 } }, {}, "Tools", nil, nil) == nil)
assert(
	Plan.pick(
		C,
		{ { x = 0, z = -6, sx = 15, sz = 1 } },
		{ { x = 0, z = 0, sx = 24, sz = 24 } },
		"Tools",
		nil,
		nil
	) == nil
)
assert(errors == 0 and forms == 21 and n == 14 and count == #Layout.rooms and #missing == 0)
print("Sector dressing passed", forms, "designs")
