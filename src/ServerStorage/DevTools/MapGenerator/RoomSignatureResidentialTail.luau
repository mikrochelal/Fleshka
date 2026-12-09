--!strict
-- ResidentialTail room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local has = Parts.has
local part = Parts.part
local bed = Parts.bed

local Builder = {}

function Builder.build(parent: Instance, pivot: CFrame, room: Plan.Room, scale: number): boolean
	local palette = Parts.palette(room.theme or "")
	if not palette then
		return false
	end
	local name = room.name
	local metal = palette.material
	local secondary = palette.secondary

	if has(name, "EmergencyShelter") or has(name, "AbandonedDorm") then
		bed(parent, pivot, palette, scale * 0.9, "EmergencyCot")
		part(
			parent,
			pivot,
			"SupplyCrate",
			Vector3.new(1.2, 1.0, 1.2) * scale,
			Vector3.new(1.5, 0.5, 1.25),
			metal,
			secondary,
			true
		)
		return true
	end

	return false
end

return Builder
