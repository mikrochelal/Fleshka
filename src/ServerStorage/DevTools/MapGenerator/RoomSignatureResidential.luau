--!strict
-- Residential room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local has = Parts.has
local part = Parts.part
local console = Parts.console
local rack = Parts.rack

local Builder = {}

function Builder.build(parent: Instance, pivot: CFrame, room: Plan.Room, scale: number): boolean
	local palette = Parts.palette(room.theme or "")
	if not palette then
		return false
	end
	local name = room.name
	local wood = Enum.Material.Wood
	local metal = palette.material
	local primary = palette.primary
	local secondary = palette.secondary
	local accent = palette.accent

	if has(name, "TransitJunction") then
		console(parent, pivot * CFrame.new(0, 0, -1.35), palette, "RouteControl", scale * 0.8)
		part(
			parent,
			pivot,
			"PipeBridge",
			Vector3.new(0.28, 3.8, 0.28) * scale,
			Vector3.new(0, 2.8, 1.0),
			metal,
			accent,
			false,
			Enum.PartType.Cylinder,
			Vector3.new(0, 0, 90)
		)
		return true
	end

	if has(name, "Kitchen") then
		part(
			parent,
			pivot,
			"ColdStoreCabinet",
			Vector3.new(1.8, 3.8, 1.8) * scale,
			Vector3.new(-1.25, 1.9, 0),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"ColdStoreDoor",
			Vector3.new(1.55, 3.45, 0.1) * scale,
			Vector3.new(-1.25, 1.9, -0.96),
			metal,
			secondary
		)
		part(
			parent,
			pivot,
			"PreparationCounter",
			Vector3.new(3.0, 0.9, 1.25) * scale,
			Vector3.new(1.1, 0.46, 0.3),
			metal,
			secondary,
			true
		)
		return true
	end

	if has(name, "MessHall") or has(name, "CommonRoom") or has(name, "StaffLounge") then
		part(
			parent,
			pivot,
			"DiningTable",
			Vector3.new(3.8, 0.22, 2.0) * scale,
			Vector3.new(0, 1.45, 0),
			wood,
			primary,
			true
		)
		for legX = -1, 1, 2 do
			for legZ = -1, 1, 2 do
				part(
					parent,
					pivot,
					`DiningTableLeg_{legX}_{legZ}`,
					Vector3.new(0.16, 1.45, 0.16) * scale,
					Vector3.new(legX * 1.65, 0.725 * scale, legZ * 0.78),
					wood,
					secondary,
					true
				)
			end
		end
		for side = -1, 1, 2 do
			part(
				parent,
				pivot,
				"Bench_" .. side,
				Vector3.new(3.3, 0.55, 0.7) * scale,
				Vector3.new(0, 0.35, side * 1.35),
				wood,
				secondary,
				true
			)
		end
		return true
	end

	if has(name, "Shower") then
		for stall = 1, 3 do
			local x = (stall - 2) * 1.45
			part(
				parent,
				pivot,
				"ShowerPartition_" .. stall,
				Vector3.new(0.1, 2.7, 1.8) * scale,
				Vector3.new(x, 1.35 * scale, 0.35),
				metal,
				secondary
			)
			part(
				parent,
				pivot,
				"ShowerHead_" .. stall,
				Vector3.new(0.22, 0.22, 0.22) * scale,
				Vector3.new(x, 2.65, -0.45),
				metal,
				accent,
				false,
				Enum.PartType.Ball
			)
		end
		return true
	end

	if has(name, "Laundry") then
		for washer = 1, 2 do
			local x = (washer == 1 and -0.85 or 0.85)
			part(
				parent,
				pivot,
				"WasherBody_" .. washer,
				Vector3.new(1.25, 1.7, 1.2) * scale,
				Vector3.new(x, 0.85 * scale, 0),
				metal,
				primary,
				true
			)
			part(
				parent,
				pivot,
				"WasherWindow_" .. washer,
				Vector3.new(0.68, 0.12, 0.68) * scale,
				Vector3.new(x, 0.9 * scale, -0.63),
				Enum.Material.Glass,
				accent,
				false,
				Enum.PartType.Cylinder,
				Vector3.new(90, 0, 0)
			)
		end
		return true
	end

	if has(name, "DutyOfficer") then
		part(
			parent,
			pivot,
			"OfficerDesk",
			Vector3.new(3.2, 0.22, 1.6) * scale,
			Vector3.new(0, 1.25, -0.35),
			wood,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"DeskPedestal",
			Vector3.new(0.45, 1.2, 1.15) * scale,
			Vector3.new(-1.1, 0.6, -0.35),
			wood,
			secondary,
			true
		)
		console(parent, pivot * CFrame.new(0, 0, 0.35), palette, "DutyTerminal", scale * 0.72)
		return true
	end

	if
		has(name, "Storage")
		or has(name, "Records")
		or has(name, "Supply")
		or has(name, "Archive")
	then
		rack(parent, pivot, palette, scale, "DepartmentRack")
		return true
	end

	return false
end

return Builder
