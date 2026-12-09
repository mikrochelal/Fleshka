--!strict
-- Medical room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local has = Parts.has
local part = Parts.part
local console = Parts.console
local bed = Parts.bed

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

	if has(name, "Imaging") then
		bed(parent, pivot, palette, scale * 0.9, "ImagingTable")
		part(
			parent,
			pivot,
			"ScannerGantry",
			Vector3.new(0.55, 3.3, 2.8) * scale,
			Vector3.new(1.2, 1.65 * scale, -0.2),
			metal,
			secondary,
			true
		)
		return true
	end

	if has(name, "Dental") then
		part(
			parent,
			pivot,
			"DentalChairBase",
			Vector3.new(1.1, 0.8, 1.1) * scale,
			Vector3.new(0, 0.4 * scale, 0.2),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"DentalSeat",
			Vector3.new(1.7, 0.5, 2.0) * scale,
			Vector3.new(0, 1.05 * scale, 0.15),
			Enum.Material.Fabric,
			secondary,
			true
		)
		part(
			parent,
			pivot,
			"DentalBack",
			Vector3.new(1.55, 1.8, 0.35) * scale,
			Vector3.new(0, 1.75 * scale, -0.75),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"ExamLamp",
			Vector3.new(0.75, 0.16, 0.75) * scale,
			Vector3.new(0.7, 3.15 * scale, -0.6),
			metal,
			accent,
			false,
			Enum.PartType.Cylinder
		)
		return true
	end

	if has(name, "Rehab") then
		for side = -1, 1, 2 do
			part(
				parent,
				pivot,
				"TherapyRail_" .. side,
				Vector3.new(0.14, 0.15, 4.5) * scale,
				Vector3.new(side * 1.1, 0.85, 0),
				metal,
				accent,
				true
			)
			for post = -1, 1, 2 do
				part(
					parent,
					pivot,
					"RailPost_" .. side .. "_" .. post,
					Vector3.new(0.14, 0.85, 0.14) * scale,
					Vector3.new(side * 1.1, 0.42, post * 1.9),
					metal,
					primary,
					true
				)
			end
		end
		return true
	end

	if has(name, "CleanRoom") or has(name, "Decon") then
		part(
			parent,
			pivot,
			"DeconWashBasin",
			Vector3.new(2.6, 0.45, 1.0) * scale,
			Vector3.new(0, 1.05 * scale, 0),
			metal,
			secondary,
			true
		)
		for shower = -1, 1, 2 do
			part(
				parent,
				pivot,
				"DeconShower" .. shower,
				Vector3.new(0.15, 2.6, 0.15) * scale,
				Vector3.new(shower * 1.2, 1.3 * scale, -0.35),
				metal,
				primary,
				true
			)
		end
		return true
	end

	if has(name, "Autoclave") then
		part(
			parent,
			pivot,
			"AutoclaveVessel",
			Vector3.new(1.8, 3.0, 1.8) * scale,
			Vector3.new(0, 1.5 * scale, 0),
			metal,
			primary,
			true,
			Enum.PartType.Cylinder
		)
		part(
			parent,
			pivot,
			"AutoclaveDoor",
			Vector3.new(1.0, 0.1, 1.0) * scale,
			Vector3.new(0, 1.5 * scale, -0.95),
			metal,
			accent,
			false,
			Enum.PartType.Cylinder,
			Vector3.new(90, 0, 0)
		)
		return true
	end

	if
		has(name, "Triage")
		or has(name, "Recovery")
		or has(name, "Treatment")
		or has(name, "ObservationWard")
	then
		bed(parent, pivot, palette, scale, "ClinicalBed")
		console(parent, pivot * CFrame.new(1.5, 0, -0.6), palette, "BedsideMonitor", scale * 0.58)
		return true
	end

	return false
end

return Builder
