--!strict
-- Research room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local has = Parts.has
local part = Parts.part
local console = Parts.console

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

	if has(name, "Cryo") then
		for capsule = -1, 1, 2 do
			part(
				parent,
				pivot,
				"CryoPod_" .. capsule,
				Vector3.new(1.0, 3.8, 1.0) * scale,
				Vector3.new(capsule * 1.0, 1.9 * scale, 0),
				metal,
				primary,
				true,
				Enum.PartType.Cylinder
			)
			part(
				parent,
				pivot,
				"PodWindow_" .. capsule,
				Vector3.new(0.48, 1.45, 0.1) * scale,
				Vector3.new(capsule * 1.0, 2.15 * scale, -0.54),
				Enum.Material.Glass,
				accent
			)
		end
		return true
	end

	if has(name, "AnimalLab") then
		for cage = 1, 2 do
			local x = (cage == 1 and -0.9 or 0.9)
			part(
				parent,
				pivot,
				"SpecimenCageBase_" .. cage,
				Vector3.new(1.55, 1.65, 1.5) * scale,
				Vector3.new(x, 0.825 * scale, 0),
				metal,
				primary,
				true
			)
			for bar = -1, 1 do
				part(
					parent,
					pivot,
					"CageBar_" .. cage .. "_" .. bar,
					Vector3.new(0.08, 1.7, 0.08) * scale,
					Vector3.new(x + bar * 0.45, 1.8, -0.8),
					metal,
					accent
				)
			end
		end
		return true
	end

	if has(name, "Faraday") then
		part(
			parent,
			pivot,
			"ShieldedTestFloor",
			Vector3.new(3.6, 0.2, 3.6) * scale,
			Vector3.new(0, 0.1 * scale, 0),
			metal,
			primary,
			true
		)
		for side = -1, 1, 2 do
			part(
				parent,
				pivot,
				"ShieldedMeshWall_" .. side,
				Vector3.new(0.14, 3.4, 3.6) * scale,
				Vector3.new(side * 1.7, 1.7 * scale, 0),
				metal,
				accent,
				false
			)
		end
		part(
			parent,
			pivot,
			"ShieldedMeshRoof",
			Vector3.new(3.6, 0.14, 3.6) * scale,
			Vector3.new(0, 3.4 * scale, 0),
			metal,
			secondary
		)
		return true
	end

	if has(name, "SignalArray") or has(name, "CentralArray") then
		for mast = 1, 3 do
			local x = (mast - 2) * 1.2
			part(
				parent,
				pivot,
				"AntennaMast_" .. mast,
				Vector3.new(0.22, 3.3, 0.22) * scale,
				Vector3.new(x, 1.65 * scale, 0),
				metal,
				primary,
				true
			)
			part(
				parent,
				pivot,
				"AntennaDish_" .. mast,
				Vector3.new(1.1, 0.22, 1.1) * scale,
				Vector3.new(x, 2.95 * scale, -0.15),
				metal,
				accent,
				false,
				Enum.PartType.Cylinder
			)
		end
		return true
	end

	if has(name, "Resonance") then
		part(
			parent,
			pivot,
			"ResonanceCoilSpindle",
			Vector3.new(0.38, 2.2, 0.38) * scale,
			Vector3.new(0, 1.1 * scale, 0),
			metal,
			primary,
			true
		)
		for ring = 1, 3 do
			part(
				parent,
				pivot,
				"ResonanceCoil_" .. ring,
				Vector3.new(2.6 - ring * 0.35, 0.32, 2.6 - ring * 0.35) * scale,
				Vector3.new(0, 0.45 * scale + ring * 0.55, 0),
				metal,
				if ring == 2 then accent else secondary,
				false,
				Enum.PartType.Cylinder
			)
		end
		return true
	end

	if has(name, "Cognitive") then
		part(
			parent,
			pivot,
			"TestSeat",
			Vector3.new(1.2, 0.6, 1.2) * scale,
			Vector3.new(0, 0.3 * scale, 0),
			metal,
			primary,
			true
		)
		console(
			parent,
			pivot * CFrame.new(0, 0, -1.15),
			palette,
			"CognitiveTestConsole",
			scale * 0.7
		)
		part(
			parent,
			pivot,
			"SensorArch",
			Vector3.new(0.18, 2.6, 2.4) * scale,
			Vector3.new(0, 1.3 * scale, 1.2),
			metal,
			accent
		)
		return true
	end

	return false
end

return Builder
