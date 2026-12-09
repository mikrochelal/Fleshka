--!strict
-- Ruined room-specific set-pieces.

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

	if
		has(name, "Rubble")
		or has(name, "Collapse")
		or has(name, "Subsidence")
		or has(name, "Breach")
		or has(name, "DamagedCrossing")
	then
		part(
			parent,
			pivot,
			"FallenSlab",
			Vector3.new(3.3, 0.42, 2.0) * scale,
			Vector3.new(0.2, 0.57 * scale + 0.02, 0),
			Enum.Material.Concrete,
			primary,
			true,
			Enum.PartType.Wedge,
			Vector3.new(0, 0, 12)
		)
		part(
			parent,
			pivot,
			"ExposedSupport",
			Vector3.new(0.26, 3.6, 0.26) * scale,
			Vector3.new(-0.15, 1.2, -1.0),
			metal,
			secondary,
			false,
			Enum.PartType.Cylinder,
			Vector3.new(0, 0, 90)
		)
		part(
			parent,
			pivot,
			"LooseDebris",
			Vector3.new(0.9, 0.45, 0.8) * scale,
			Vector3.new(1.2, 0.22, 1.05),
			Enum.Material.Concrete,
			secondary,
			true
		)
		return true
	end

	return false
end

return Builder
