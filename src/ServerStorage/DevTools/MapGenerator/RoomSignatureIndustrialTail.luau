--!strict
-- IndustrialTail room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local has = Parts.has
local part = Parts.part

local Builder = {}

function Builder.build(parent: Instance, pivot: CFrame, room: Plan.Room, scale: number): boolean
	local palette = Parts.palette(room.theme or "")
	if not palette then
		return false
	end
	local name = room.name
	local metal = palette.material
	local primary = palette.primary
	local secondary = palette.secondary
	local accent = palette.accent

	if has(name, "Flooded") or has(name, "LowWater") then
		part(
			parent,
			pivot,
			"DrainPumpBase",
			Vector3.new(2.8, 0.5, 1.8) * scale,
			Vector3.new(0, 0.25 * scale, 0),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"DrainPumpMotor",
			Vector3.new(1.35, 1.25, 1.25) * scale,
			Vector3.new(-0.45, 1.0, 0),
			metal,
			secondary,
			true,
			Enum.PartType.Cylinder,
			Vector3.new(0, 0, 90)
		)
		part(
			parent,
			pivot,
			"SuctionPipe",
			Vector3.new(0.26, 3.1, 0.26) * scale,
			Vector3.new(0, 1.55, -0.75),
			metal,
			accent,
			false,
			Enum.PartType.Cylinder,
			Vector3.new(0, 0, 90)
		)
		return true
	end

	return false
end

return Builder
