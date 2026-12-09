--!strict
-- Signal room-specific set-pieces.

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

	if has(name, "Signal") or has(name, "DeepCore") or has(name, "ContainmentLock") then
		part(
			parent,
			pivot,
			"SignalAnchor",
			Vector3.new(3.2, 0.45, 3.2) * scale,
			Vector3.new(0, 0.225 * scale, 0),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"SignalResonator",
			Vector3.new(0.85, 4.0, 0.85) * scale,
			Vector3.new(0, 2.45 * scale, 0),
			metal,
			secondary,
			true,
			Enum.PartType.Cylinder
		)
		for pylon = 1, 3 do
			local x = (pylon - 2) * 1.35
			part(
				parent,
				pivot,
				"ResonatorPylon_" .. pylon,
				Vector3.new(0.26, 2.8, 0.26) * scale,
				Vector3.new(x, 1.4 * scale, 1.25),
				metal,
				accent,
				true
			)
		end
		return true
	end

	return false
end

return Builder
