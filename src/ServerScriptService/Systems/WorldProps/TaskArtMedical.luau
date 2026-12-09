--!strict
-- Medical instruments, cold storage and patient handling props.

local P = require(script.Parent.TaskArtParts)
local C = P.Colors

local KINDS: { [string]: boolean } = {
	Medkit = true,
	FrozenSample = true,
	ExamTable = true,
	IsolationCell = true,
	BodyLocker = true,
	AnesthesiaMachine = true,
}

local function build(ctx: P.Context)
	local sx, sy, sz = ctx.item.Size.X, ctx.item.Size.Y, ctx.item.Size.Z
	local width, height, depth =
		math.max(sx * 0.88, 0.65), math.max(sy * 0.82, 0.55), math.max(sz * 0.82, 0.25)
	local front = -sz * 0.44
	if ctx.kind == "Medkit" then
		P.part(
			ctx,
			"MedicalCase",
			Vector3.new(width, height * 0.76, depth),
			Vector3.new(0, -height * 0.08, 0),
			C.white,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"CaseLid",
			Vector3.new(width * 1.02, 0.13, depth * 1.02),
			Vector3.new(0, height * 0.34, 0),
			C.edge
		)
		P.part(
			ctx,
			"CarryHandle",
			Vector3.new(width * 0.38, 0.1, 0.12),
			Vector3.new(0, height * 0.49, 0),
			C.shell
		)
		P.part(
			ctx,
			"MedicalCrossVertical",
			Vector3.new(width * 0.12, height * 0.38, 0.05),
			Vector3.new(0, 0, front),
			C.red,
			Enum.Material.Neon
		)
		P.part(
			ctx,
			"MedicalCrossHorizontal",
			Vector3.new(width * 0.34, height * 0.12, 0.05),
			Vector3.new(0, 0, front - 0.02),
			C.red,
			Enum.Material.Neon
		)
	elseif ctx.kind == "FrozenSample" then
		P.part(
			ctx,
			"CryoBase",
			Vector3.new(width, height * 0.3, depth),
			Vector3.new(0, -height * 0.34, 0),
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		local vial = P.cylinder(
			ctx,
			"CryoVial",
			Vector3.new(width * 0.38, height * 0.56, width * 0.38),
			Vector3.new(0, height * 0.08, 0),
			C.cyan
		)
		vial.Material = Enum.Material.Glass
		vial.Transparency = 0.22
		P.part(
			ctx,
			"VialCap",
			Vector3.new(width * 0.45, 0.15, width * 0.45),
			Vector3.new(0, height * 0.39, 0),
			C.edge
		)
		for i = 1, 3 do
			P.indicator(
				ctx,
				"CryoStatus_" .. i,
				Vector3.new((i - 2) * width * 0.25, -height * 0.31, front),
				C.blue,
				0.09
			)
		end
	elseif ctx.kind == "ExamTable" then
		P.part(
			ctx,
			"TableBase",
			Vector3.new(width * 0.72, 0.18, depth * 0.62),
			Vector3.new(0, -height * 0.36, 0),
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"HydraulicColumn",
			Vector3.new(width * 0.18, height * 0.6, depth * 0.18),
			Vector3.new(0, -height * 0.04, 0),
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"PaddedExaminationSurface",
			Vector3.new(width, 0.2, depth),
			Vector3.new(0, height * 0.31, 0),
			C.white,
			Enum.Material.SmoothPlastic,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"HeadRest",
			Vector3.new(width * 0.24, 0.16, depth * 0.3),
			Vector3.new(0, height * 0.43, -depth * 0.31),
			C.blue,
			Enum.Material.SmoothPlastic
		)
		for _, x in { -1, 1 } do
			P.part(
				ctx,
				"SafetyRail_" .. x,
				Vector3.new(0.1, height * 0.35, 0.1),
				Vector3.new(x * width * 0.44, height * 0.25, 0),
				C.edge
			)
		end
	elseif ctx.kind == "IsolationCell" then
		P.part(
			ctx,
			"CellFloor",
			Vector3.new(width, 0.18, depth),
			Vector3.new(0, -height * 0.42, 0),
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"CellRearWall",
			Vector3.new(width, height, 0.18),
			Vector3.new(0, 0, depth * 0.42),
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		for i = 1, 7 do
			local x = (i - 4) * width * 0.12
			P.part(
				ctx,
				"SecurityBar_" .. i,
				Vector3.new(0.1, height * 0.92, 0.1),
				Vector3.new(x, 0, -depth * 0.32),
				C.edge,
				Enum.Material.Metal,
				nil,
				nil,
				true
			)
		end
		P.part(
			ctx,
			"ObservationSlot",
			Vector3.new(width * 0.52, height * 0.12, 0.08),
			Vector3.new(0, height * 0.25, -depth * 0.36),
			C.amber,
			Enum.Material.Neon
		)
	elseif ctx.kind == "BodyLocker" then
		P.part(
			ctx,
			"MortuaryDrawerFrame",
			Vector3.new(width, height, depth),
			Vector3.zero,
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		for i = 1, 3 do
			local y = height * 0.28 - (i - 1) * height * 0.28
			P.part(
				ctx,
				"ColdDrawer_" .. i,
				Vector3.new(width * 0.82, height * 0.22, 0.1),
				Vector3.new(0, y, front),
				C.edge,
				Enum.Material.Metal,
				nil,
				nil,
				true
			)
			P.part(
				ctx,
				"DrawerGrip_" .. i,
				Vector3.new(width * 0.34, 0.07, 0.12),
				Vector3.new(0, y, front - 0.08),
				C.amber
			)
		end
		P.indicator(
			ctx,
			"TemperatureLamp",
			Vector3.new(width * 0.36, height * 0.39, front - 0.12),
			C.blue
		)
	elseif ctx.kind == "AnesthesiaMachine" then
		P.part(
			ctx,
			"MachineBase",
			Vector3.new(width, 0.25, depth * 0.72),
			Vector3.new(0, -height * 0.4, 0),
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		for _, x in { -1, 1 } do
			P.part(
				ctx,
				"Caster_" .. x,
				Vector3.new(0.16, 0.16, 0.16),
				Vector3.new(x * width * 0.36, -height * 0.49, -depth * 0.24),
				C.shell,
				Enum.Material.Metal,
				Enum.PartType.Ball
			)
		end
		P.part(
			ctx,
			"VaporizerColumn",
			Vector3.new(width * 0.62, height * 0.55, depth * 0.5),
			Vector3.new(0, -height * 0.02, 0),
			C.white,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"FlowMeter",
			Vector3.new(width * 0.46, height * 0.2, 0.06),
			Vector3.new(0, height * 0.24, front),
			C.cyan,
			Enum.Material.Neon
		)
		for i = 1, 3 do
			P.cylinder(
				ctx,
				"GasCanister_" .. i,
				Vector3.new(width * 0.12, height * 0.45, width * 0.12),
				Vector3.new((i - 2) * width * 0.28, -height * 0.02, depth * 0.24),
				if i == 2 then C.green else C.blue
			)
		end
		P.part(
			ctx,
			"BreathingHose",
			Vector3.new(0.08, height * 0.5, 0.08),
			Vector3.new(width * 0.42, height * 0.22, front),
			C.edge,
			Enum.Material.Rubber
		)
	end
	if ctx.kind == "ExamTable" or ctx.kind == "IsolationCell" or ctx.kind == "BodyLocker" then
		ctx.model:SetAttribute("TLS_CollisionModel", true)
	end
end

local Medical = {}

function Medical.supports(kind: string): boolean
	return KINDS[kind] == true
end

function Medical.build(ctx: P.Context)
	assert(KINDS[ctx.kind], "missing medical profile for " .. ctx.kind)
	build(ctx)
end

return Medical
