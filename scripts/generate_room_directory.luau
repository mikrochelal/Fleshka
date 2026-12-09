--!strict
-- Regenerate docs/ROOM_DIRECTORY.md from the authored map layout.

local Layout = require("../src/ServerStorage/DevTools/MapGenerator/Layout")

local areaNames: { [string]: string } = {}
for _, area in Layout.areas do
	areaNames[area.id] = area.name
end

local neighbors: { [string]: { string } } = {}
local doorCount = 0
for _, connection in Layout.connections do
	neighbors[connection.a] = neighbors[connection.a] or {}
	neighbors[connection.b] = neighbors[connection.b] or {}
	table.insert(neighbors[connection.a], connection.b)
	table.insert(neighbors[connection.b], connection.a)
	if connection.door then
		doorCount += 1
	end
end

local function safe(value: string): string
	return value:gsub("|", "\\|"):gsub("\n", " ")
end

print("# STATION-09 room directory")
print("")
print(
	string.format(
		"Generated from `src/ServerStorage/DevTools/MapGenerator/Layout.luau` (layout v%d):",
		Layout.version
	)
)
print(
	string.format(
		"**%d rooms** in %d zones, %d doors, %d archways.",
		#Layout.rooms,
		#Layout.areas,
		doorCount,
		#Layout.connections - doorCount
	)
)
print("")
print("Room sizes are width × depth × ceiling height, in studs. Connections are room names.")

for _, area in Layout.areas do
	print("")
	print(string.format("## %s — %s", area.id, area.name))
	print("")
	print("| # | Room | Size | Purpose | Connections |")
	print("| -: | ---- | ---- | ------- | ----------- |")
	for index, room in Layout.rooms do
		if room.area == area.id then
			local width = room.x1 - room.x0
			local depth = room.z1 - room.z0
			local purpose = Layout.purposes[room.name] or "Unspecified room purpose."
			local linkedRooms = neighbors[room.name] or {}
			print(
				string.format(
					"| %d | `%s` | %g × %g × %g | %s | %s |",
					room.roomNumber or index,
					room.name,
					width,
					depth,
					room.height,
					safe(purpose),
					table.concat(linkedRooms, ", ")
				)
			)
		end
	end
end
