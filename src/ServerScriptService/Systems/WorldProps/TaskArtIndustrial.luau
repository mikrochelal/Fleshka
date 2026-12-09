--!strict
-- Power, freight, containment and heavy storage equipment silhouettes.

local P = require(script.Parent.TaskArtParts)
local C = P.Colors

local KINDS: { [string]: boolean } = {
	MainLever = true,
	HiddenCache = true,
	FileCabinets = true,
	BackupTape = true,
	MainGenerator = true,
	FanHousing = true,
	FuelGauge = true,
	FuelValve = true,
	TransformerBreaker = true,
	HighVoltageWarning = true,
	FreightPlatform = true,
	ObservationWindow = true,
	SignalCore = true,
	ContainmentOverride = true,
	MastLadder = true,
}

local function build(ctx: P.Context)
	local sx, sy, sz = ctx.item.Size.X, ctx.item.Size.Y, ctx.item.Size.Z
	local width, height, depth =
		math.max(sx * 0.88, 0.7), math.max(sy * 0.82, 0.6), math.max(sz * 0.8, 0.24)
	local front = -sz * 0.42
	local bulky = ctx.kind == "MainGenerator"
		or ctx.kind == "FileCabinets"
		or ctx.kind == "FreightPlatform"

	if ctx.kind == "MainLever" then
		P.part(
			ctx,
			"LeverPanel",
			Vector3.new(width * 0.8, height * 0.9, depth * 0.72),
			Vector3.zero,
			C.shell,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"LeverSlot",
			Vector3.new(width * 0.12, height * 0.58, 0.1),
			Vector3.new(0, 0, front),
			C.edge
		)
		local hinge = P.part(
			ctx,
			"Hinge",
			Vector3.new(0.18, 0.18, 0.18),
			Vector3.new(0, -height * 0.18, front - 0.13),
			C.amber,
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
		local arm = P.part(
			ctx,
			"LeverArm",
			Vector3.new(0.16, height * 0.56, 0.16),
			Vector3.new(0, height * 0.07, front - 0.16),
			C.edge,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"LeverGrip",
			Vector3.new(width * 0.38, 0.18, 0.2),
			Vector3.new(0, height * 0.34, front - 0.16),
			C.red,
			Enum.Material.Metal,
			Enum.PartType.Cylinder,
			CFrame.Angles(0, 0, math.pi / 2)
		)
		hinge:SetAttribute("TaskArtifact", "MainLeverPivot")
		arm:SetAttribute("LeverMotionPart", true)
		P.indicator(
			ctx,
			"StatusDisplay",
			Vector3.new(width * 0.3, height * 0.3, front - 0.1),
			C.red
		)
	elseif ctx.kind == "TransformerBreaker" then
		P.part(
			ctx,
			"BreakerCabinet",
			Vector3.new(width, height, depth),
			Vector3.zero,
			C.shell,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"BreakerFace",
			Vector3.new(width * 0.78, height * 0.78, 0.12),
			Vector3.new(0, 0, front - 0.04),
			C.edge,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"HighVoltagePlate",
			Vector3.new(width * 0.3, 0.24, 0.06),
			Vector3.new(0, height * 0.32, front - 0.12),
			C.amber,
			Enum.Material.Neon
		)
		P.indicator(
			ctx,
			"StatusDisplay",
			Vector3.new(width * 0.29, height * 0.16, front - 0.12),
			C.red
		)
		P.part(
			ctx,
			"LeverPivot",
			Vector3.new(0.2, 0.2, 0.2),
			Vector3.new(0, -height * 0.16, front - 0.16),
			C.amber,
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
		P.part(
			ctx,
			"SwitchHandle",
			Vector3.new(0.15, height * 0.34, 0.15),
			Vector3.new(0, -height * 0.01, front - 0.18),
			C.edge,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"Grip",
			Vector3.new(width * 0.32, 0.17, 0.19),
			Vector3.new(0, height * 0.13, front - 0.18),
			C.red,
			Enum.Material.Metal,
			Enum.PartType.Cylinder,
			CFrame.Angles(0, 0, math.pi / 2)
		)
	elseif ctx.kind == "MainGenerator" then
		P.part(
			ctx,
			"GeneratorSkid",
			Vector3.new(width, 0.28, depth),
			Vector3.new(0, -height * 0.42, 0),
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"EngineBlock",
			Vector3.new(width * 0.78, height * 0.58, depth * 0.7),
			Vector3.new(0, -height * 0.04, 0),
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		for i = 1, 4 do
			local x = (i - 2.5) * width * 0.17
			P.cylinder(
				ctx,
				"CylinderHead_" .. i,
				Vector3.new(depth * 0.58, height * 0.12, height * 0.12),
				Vector3.new(x, height * 0.3, 0),
				C.edge
			)
			P.indicator(
				ctx,
				"IgnitionLamp_" .. i,
				Vector3.new(x, height * 0.39, -depth * 0.36),
				if i == 1 then C.green else C.amber,
				0.13
			)
		end
		P.part(
			ctx,
			"Alternator",
			Vector3.new(width * 0.24, height * 0.42, depth * 0.54),
			Vector3.new(width * 0.36, -height * 0.08, 0),
			C.blue,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"ExhaustPipe",
			Vector3.new(0.18, height * 0.56, 0.18),
			Vector3.new(-width * 0.34, height * 0.44, 0),
			C.edge
		)
		P.part(
			ctx,
			"NamePlate",
			Vector3.new(width * 0.34, 0.34, 0.06),
			Vector3.new(0, height * 0.12, -depth * 0.38),
			C.amber,
			Enum.Material.Neon
		)
	elseif ctx.kind == "FanHousing" then
		P.part(
			ctx,
			"FanCasing",
			Vector3.new(width, height, depth),
			Vector3.zero,
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"RotorRing",
			Vector3.new(width * 0.78, height * 0.78, 0.14),
			Vector3.new(0, 0, front),
			C.edge,
			Enum.Material.Metal
		)
		P.cylinder(
			ctx,
			"FanHub",
			Vector3.new(0.3, 0.3, 0.2),
			Vector3.new(0, 0, front - 0.12),
			C.amber,
			CFrame.Angles(0, 0, math.pi / 2)
		)
		for i = 1, 6 do
			local angle = (i - 1) * math.pi / 3
			P.part(
				ctx,
				"RotorBlade_" .. i,
				Vector3.new(width * 0.14, height * 0.35, 0.08),
				Vector3.new(
					math.cos(angle) * width * 0.18,
					math.sin(angle) * height * 0.18,
					front - 0.13
				),
				C.blue,
				Enum.Material.Metal,
				nil,
				CFrame.Angles(0, 0, angle)
			)
		end
	elseif ctx.kind == "FuelGauge" then
		P.part(
			ctx,
			"GaugeHousing",
			Vector3.new(width * 0.86, height * 0.78, depth * 0.7),
			Vector3.zero,
			C.shell
		)
		P.cylinder(
			ctx,
			"GaugeBezel",
			Vector3.new(width * 0.64, height * 0.64, 0.16),
			Vector3.new(0, 0, front),
			C.edge,
			CFrame.Angles(0, 0, math.pi / 2)
		)
		P.part(
			ctx,
			"GaugeFace",
			Vector3.new(width * 0.48, height * 0.48, 0.05),
			Vector3.new(0, 0, front - 0.12),
			C.paper,
			Enum.Material.SmoothPlastic
		)
		P.part(
			ctx,
			"GaugeNeedle",
			Vector3.new(0.07, height * 0.3, 0.04),
			Vector3.new(0, height * 0.04, front - 0.16),
			C.red,
			Enum.Material.Neon
		)
		P.indicator(ctx, "GaugeHub", Vector3.new(0, -height * 0.1, front - 0.18), C.amber)
	elseif ctx.kind == "FuelValve" then
		P.part(
			ctx,
			"PipeBody",
			Vector3.new(width * 0.32, height * 0.24, depth),
			Vector3.zero,
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.cylinder(
			ctx,
			"ValveStem",
			Vector3.new(0.2, height * 0.42, 0.2),
			Vector3.new(0, height * 0.23, 0),
			C.amber
		)
		P.cylinder(
			ctx,
			"HandWheelHub",
			Vector3.new(0.2, 0.2, 0.2),
			Vector3.new(0, height * 0.5, 0),
			C.red
		)
		for i = 1, 4 do
			local angle = (i - 1) * math.pi / 2
			P.part(
				ctx,
				"HandWheelSpoke_" .. i,
				Vector3.new(width * 0.48, 0.11, 0.1),
				Vector3.new(
					math.cos(angle) * width * 0.2,
					height * 0.5 + math.sin(angle) * height * 0.2,
					0
				),
				C.edge,
				Enum.Material.Metal,
				nil,
				CFrame.Angles(0, 0, angle)
			)
		end
	elseif ctx.kind == "HiddenCache" then
		P.part(
			ctx,
			"CacheCrate",
			Vector3.new(width, height, depth),
			Vector3.zero,
			C.olive,
			Enum.Material.Wood,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"ReinforcedLid",
			Vector3.new(width * 1.04, 0.12, depth * 1.04),
			Vector3.new(0, height * 0.48, 0),
			C.edge
		)
		for i = 1, 3 do
			P.part(
				ctx,
				"InventorySlot_" .. i,
				Vector3.new(width * 0.12, height * 0.18, 0.1),
				Vector3.new((i - 2) * width * 0.24, 0, -depth * 0.51),
				C.amber,
				Enum.Material.Metal
			)
		end
	elseif ctx.kind == "FileCabinets" then
		P.part(
			ctx,
			"CabinetFrame",
			Vector3.new(width, height, depth),
			Vector3.zero,
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		for i = 1, 4 do
			local y = height * 0.36 - (i - 1) * height * 0.22
			P.part(
				ctx,
				"Drawer_" .. i,
				Vector3.new(width * 0.86, height * 0.17, 0.08),
				Vector3.new(0, y, -depth * 0.48),
				C.edge
			)
			P.part(
				ctx,
				"LabelSlot_" .. i,
				Vector3.new(width * 0.3, 0.07, 0.04),
				Vector3.new(0, y, -depth * 0.55),
				C.paper,
				Enum.Material.SmoothPlastic
			)
			P.part(
				ctx,
				"DrawerHandle_" .. i,
				Vector3.new(width * 0.34, 0.06, 0.12),
				Vector3.new(0, y - 0.1, -depth * 0.56),
				C.amber
			)
		end
	elseif ctx.kind == "BackupTape" then
		P.part(
			ctx,
			"TapeCase",
			Vector3.new(width, height * 0.62, depth),
			Vector3.new(0, -height * 0.1, 0),
			C.shell,
			Enum.Material.Metal
		)
		for i = 1, 2 do
			P.cylinder(
				ctx,
				"Reel_" .. i,
				Vector3.new(width * 0.2, width * 0.2, 0.1),
				Vector3.new((i == 1 and -1 or 1) * width * 0.22, -height * 0.08, -depth * 0.53),
				C.amber,
				CFrame.Angles(0, 0, math.pi / 2)
			)
		end
		P.part(
			ctx,
			"TapeLabel",
			Vector3.new(width * 0.28, height * 0.16, 0.05),
			Vector3.new(0, -height * 0.1, -depth * 0.54),
			C.paper,
			Enum.Material.SmoothPlastic
		)
	elseif ctx.kind == "HighVoltageWarning" then
		P.part(
			ctx,
			"WarningPlaque",
			Vector3.new(width, height, 0.12),
			Vector3.zero,
			C.amber,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"HazardInset",
			Vector3.new(width * 0.68, height * 0.64, 0.04),
			Vector3.new(0, 0, -0.09),
			C.red,
			Enum.Material.Neon
		)
		P.part(
			ctx,
			"LightningMark",
			Vector3.new(width * 0.14, height * 0.48, 0.05),
			Vector3.new(0, 0, -0.13),
			C.paper,
			Enum.Material.Neon
		)
	elseif ctx.kind == "FreightPlatform" then
		P.part(
			ctx,
			"LiftDeck",
			Vector3.new(width, 0.3, depth),
			Vector3.new(0, -height * 0.36, 0),
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"DeckWarningStripe",
			Vector3.new(width * 0.86, 0.025, depth * 0.08),
			Vector3.new(0, -height * 0.19, -depth * 0.35),
			C.amber,
			Enum.Material.Neon
		)
		for _, x in { -1, 1 } do
			P.part(
				ctx,
				"GuideRail_" .. x,
				Vector3.new(0.16, height * 0.68, 0.16),
				Vector3.new(x * width * 0.44, 0, depth * 0.42),
				C.edge,
				Enum.Material.Metal,
				nil,
				nil,
				true
			)
		end
		P.indicator(ctx, "LiftReady", Vector3.new(0, height * 0.28, -depth * 0.4), C.green)
	elseif ctx.kind == "ObservationWindow" then
		P.part(
			ctx,
			"WindowFrame",
			Vector3.new(width, height, 0.28),
			Vector3.zero,
			C.edge,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		P.part(
			ctx,
			"ArmoredGlass",
			Vector3.new(width * 0.78, height * 0.72, 0.06),
			Vector3.new(0, 0, -0.17),
			C.blue,
			Enum.Material.Glass
		)
		P.part(
			ctx,
			"CrossBrace",
			Vector3.new(0.06, height * 0.72, 0.04),
			Vector3.new(0, 0, -0.21),
			C.edge
		)
	elseif ctx.kind == "SignalCore" then
		P.part(
			ctx,
			"ContainmentCradle",
			Vector3.new(width, height * 0.28, depth),
			Vector3.new(0, -height * 0.34, 0),
			C.shell,
			Enum.Material.Metal,
			nil,
			nil,
			true
		)
		local core = P.part(
			ctx,
			"SignalCore",
			Vector3.new(width * 0.4, height * 0.48, width * 0.4),
			Vector3.new(0, height * 0.12, 0),
			C.cyan,
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		core:SetAttribute("TaskArtifact", ctx.id)
		for i = 1, 3 do
			P.part(
				ctx,
				"ContainmentBand_" .. i,
				Vector3.new(width * 0.72, 0.1, depth * 0.76),
				Vector3.new(0, height * 0.15 + (i - 2) * height * 0.14, 0),
				C.edge,
				Enum.Material.Metal
			)
		end
	elseif ctx.kind == "ContainmentOverride" then
		P.part(ctx, "OverrideBox", Vector3.new(width, height, depth), Vector3.zero, C.shell)
		P.part(
			ctx,
			"EmergencyGuard",
			Vector3.new(width * 0.58, height * 0.62, 0.1),
			Vector3.new(0, 0, front),
			C.red,
			Enum.Material.Metal
		)
		P.part(
			ctx,
			"OverrideHandle",
			Vector3.new(0.16, height * 0.48, 0.18),
			Vector3.new(0, 0, front - 0.13),
			C.amber,
			Enum.Material.Metal
		)
		P.indicator(
			ctx,
			"MasterWarning",
			Vector3.new(width * 0.34, height * 0.34, front - 0.12),
			C.red
		)
	elseif ctx.kind == "MastLadder" then
		for _, x in { -1, 1 } do
			P.part(
				ctx,
				"LadderRail_" .. x,
				Vector3.new(0.18, height, 0.18),
				Vector3.new(x * width * 0.42, 0, 0),
				C.edge,
				Enum.Material.Metal,
				nil,
				nil,
				true
			)
		end
		for i = 1, 7 do
			P.part(
				ctx,
				"LadderRung_" .. i,
				Vector3.new(width * 0.84, 0.12, 0.14),
				Vector3.new(0, -height * 0.42 + (i - 1) * height * 0.14, 0),
				C.amber,
				Enum.Material.Metal,
				nil,
				nil,
				true
			)
		end
	end
	if bulky then
		ctx.model:SetAttribute("TLS_CollisionModel", true)
	end
end

local Industrial = {}

function Industrial.supports(kind: string): boolean
	return KINDS[kind] == true
end

function Industrial.build(ctx: P.Context)
	assert(KINDS[ctx.kind], "missing industrial profile for " .. ctx.kind)
	build(ctx)
end

return Industrial
