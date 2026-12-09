--!strict
-- ResearchTail room-specific set-pieces.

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

	if
		has(name, "Experiment")
		or has(name, "Prototype")
		or has(name, "TestChamber")
		or has(name, "Anomaly")
	then
		part(
			parent,
			pivot,
			"ExperimentPlatform",
			Vector3.new(3.4, 0.45, 3.4) * scale,
			Vector3.new(0, 0.225 * scale, 0),
			metal,
			primary,
			true
		)
		part(
			parent,
			pivot,
			"ContainmentVessel",
			Vector3.new(1.65, 2.8, 1.65) * scale,
			Vector3.new(0, 1.85 * scale, 0),
			Enum.Material.Glass,
			secondary,
			true,
			Enum.PartType.Cylinder
		)
		console(
			parent,
			pivot * CFrame.new(1.2, 0, -1.0),
			palette,
			"ExperimentConsole",
			scale * 0.58
		)
		return true
	end

	return false
end

return Builder
