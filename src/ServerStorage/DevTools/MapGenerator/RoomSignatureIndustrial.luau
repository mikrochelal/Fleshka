--!strict
-- Industrial room-specific set-pieces.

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
	local metal = palette.material
	local primary = palette.primary
	local secondary = palette.secondary
	local accent = palette.accent

	if has(name, "Relay") or has(name, "Switchgear") then
		rack(parent, pivot, palette, scale * 0.82, "RelayRack")
		console(parent, pivot * CFrame.new(0, 0, -0.65), palette, "RelayTestPanel", scale * 0.7)
		return true
	end

	if has(name, "Cable") or has(name, "Conduit") then
		for reel = 1, 3 do
			local x = (reel - 2) * 1.25
			part(
				parent,
				pivot,
				"CableReelAxle_" .. reel,
				Vector3.new(0.24, 0.85, 0.85) * scale,
				Vector3.new(x, 0.8, 0),
				metal,
				accent,
				false,
				Enum.PartType.Cylinder,
				Vector3.new(0, 0, 90)
			)
			part(
				parent,
				pivot,
				"CableReelDrum_" .. reel,
				Vector3.new(0.95, 0.45, 0.95) * scale,
				Vector3.new(x, 0.5 * scale, 0),
				metal,
				primary,
				true,
				Enum.PartType.Cylinder,
				Vector3.new(0, 0, 90)
			)
		end
		return true
	end

	if
		has(name, "WaterTreatment")
		or has(name, "Filter")
		or has(name, "Sump")
		or has(name, "Pump")
	then
		for tank = 1, 2 do
			local x = (tank == 1 and -1.05 or 1.05)
			part(
				parent,
				pivot,
				"ProcessTank_" .. tank,
				Vector3.new(1.2, 2.6, 1.2) * scale,
				Vector3.new(x, 1.3 * scale, 0.2),
				metal,
				primary,
				true,
				Enum.PartType.Cylinder
			)
			part(
				parent,
				pivot,
				"TankCap_" .. tank,
				Vector3.new(1.35, 0.18, 1.35) * scale,
				Vector3.new(x, 2.69 * scale, 0.2),
				metal,
				accent,
				false,
				Enum.PartType.Cylinder
			)
		end
		console(parent, pivot * CFrame.new(0, 0, -1.1), palette, "PumpControl", scale * 0.55)
		return true
	end

	if
		has(name, "Compressor")
		or has(name, "Steam")
		or has(name, "Valve")
		or has(name, "HeatExchanger")
		or has(name, "Cooling")
	then
		part(
			parent,
			pivot,
			"PressureTank",
			Vector3.new(1.5, 3.2, 1.5) * scale,
			Vector3.new(-1.0, 1.6 * scale, 0.2),
			metal,
			primary,
			true,
			Enum.PartType.Cylinder
		)
		part(
			parent,
			pivot,
			"HeatExchangeBlock",
			Vector3.new(2.3, 1.8, 1.15) * scale,
			Vector3.new(1.0, 0.95, 0.2),
			metal,
			secondary,
			true
		)
		for pipe = -1, 1 do
			part(
				parent,
				pivot,
				"ManifoldPipe_" .. pipe,
				Vector3.new(0.24, 2.8, 0.24) * scale,
				Vector3.new(0, (2.35 + pipe * 0.45) * scale, 0.55),
				metal,
				accent,
				false,
				Enum.PartType.Cylinder,
				Vector3.new(0, 0, 90)
			)
		end
		return true
	end

	return false
end

return Builder
