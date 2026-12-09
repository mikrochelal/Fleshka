--!strict
-- Distinct control, research, communication and data equipment silhouettes.

local P = require(script.Parent.TaskArtParts)
local C = P.Colors

type Profile = { style: string, accent: Color3, screens: number, keys: number }

local PROFILES: { [string]: Profile } = {
	AccessTerminal = { style = "access", accent = C.amber, screens = 1, keys = 8 },
	CommConsole = { style = "bridge", accent = C.cyan, screens = 2, keys = 10 },
	Switchgear = { style = "switchgear", accent = C.amber, screens = 0, keys = 4 },
	SwitchGear = { style = "switchgear", accent = C.green, screens = 0, keys = 4 },
	AnalysisConsole = { style = "analysis", accent = C.cyan, screens = 3, keys = 8 },
	DocumentTerminal = { style = "records", accent = C.amber, screens = 1, keys = 6 },
	MonitorWall = { style = "monitorwall", accent = C.green, screens = 6, keys = 0 },
	PersonalRadio = { style = "radio", accent = C.amber, screens = 1, keys = 3 },
	TemperatureControl = { style = "thermostat", accent = C.blue, screens = 1, keys = 3 },
	Keypad = { style = "keypad", accent = C.red, screens = 0, keys = 12 },
	TapePlayer = { style = "tape", accent = C.amber, screens = 0, keys = 4 },
	PlaybackTerminal = { style = "playback", accent = C.cyan, screens = 1, keys = 5 },
	RadioDesk = { style = "radioDesk", accent = C.amber, screens = 2, keys = 7 },
	ServerTerminal = { style = "server", accent = C.cyan, screens = 1, keys = 8 },
	AntennaAlignment = { style = "antenna", accent = C.amber, screens = 1, keys = 4 },
	SignalMeter = { style = "meter", accent = C.green, screens = 0, keys = 2 },
	CoolingSystem = { style = "cooling", accent = C.blue, screens = 0, keys = 0 },
	CheckInTerminal = { style = "checkin", accent = C.green, screens = 1, keys = 2 },
	TriageTerminal = { style = "triage", accent = C.red, screens = 1, keys = 5 },
	PatientMonitor = { style = "patientMonitor", accent = C.green, screens = 1, keys = 3 },
	CallButton = { style = "callButton", accent = C.red, screens = 0, keys = 1 },
	DispensingTerminal = { style = "dispenser", accent = C.green, screens = 1, keys = 4 },
	ArchiveTerminal = { style = "archive", accent = C.cyan, screens = 1, keys = 5 },
	SecurityTerminal = { style = "security", accent = C.red, screens = 1, keys = 12 },
	DataRecoveryTerminal = { style = "recovery", accent = C.amber, screens = 2, keys = 5 },
	CellLogTerminal = { style = "cellLog", accent = C.red, screens = 1, keys = 6 },
	SignalAnalyzer = { style = "spectrometer", accent = C.cyan, screens = 2, keys = 6 },
	ResearchTerminal = { style = "research", accent = C.blue, screens = 1, keys = 8 },
	ElevatorPanel = { style = "elevator", accent = C.teal, screens = 1, keys = 2 },
}

local function build(ctx: P.Context, profile: Profile)
	local sx, sy, sz = ctx.item.Size.X, ctx.item.Size.Y, ctx.item.Size.Z
	local width = math.max(sx * 0.88, 0.55)
	local height = math.max(sy * 0.84, 0.7)
	local depth = math.max(sz * 0.74, 0.24)
	local front = -sz * 0.42
	P.part(
		ctx,
		"EquipmentHousing",
		Vector3.new(width, height, depth),
		Vector3.zero,
		C.shell,
		Enum.Material.Metal
	)
	P.part(
		ctx,
		"ReinforcedRim",
		Vector3.new(width * 1.04, 0.08, depth * 1.04),
		Vector3.new(0, -height * 0.43, 0),
		C.edge
	)

	if profile.style == "switchgear" then
		for i = 1, 4 do
			local x = (i - 2.5) * width * 0.19
			P.part(
				ctx,
				"BreakerSlot_" .. i,
				Vector3.new(width * 0.14, height * 0.46, 0.09),
				Vector3.new(x, 0, front),
				C.edge
			)
			P.part(
				ctx,
				"BreakerHandle_" .. i,
				Vector3.new(width * 0.055, height * 0.26, 0.16),
				Vector3.new(x, -height * 0.05, front - 0.08),
				if i == 4 then C.red else C.amber,
				Enum.Material.Metal
			)
			P.indicator(ctx, "StatusLamp_" .. i, Vector3.new(x, height * 0.34, front - 0.09), C.red)
		end
	elseif profile.style == "cooling" then
		P.part(
			ctx,
			"FanGuard",
			Vector3.new(width * 0.82, height * 0.72, 0.12),
			Vector3.new(0, 0.05, front),
			C.edge
		)
		P.cylinder(
			ctx,
			"FanHub",
			Vector3.new(0.26, 0.26, 0.18),
			Vector3.new(0, 0.05, front - 0.1),
			C.amber,
			CFrame.Angles(0, 0, math.pi / 2)
		)
		for i = 1, 4 do
			local angle = (i - 1) * math.pi / 2
			P.part(
				ctx,
				"FanBlade_" .. i,
				Vector3.new(width * 0.12, height * 0.38, 0.08),
				Vector3.new(
					math.cos(angle) * width * 0.17,
					0.05 + math.sin(angle) * height * 0.17,
					front - 0.1
				),
				C.blue,
				Enum.Material.Metal,
				nil,
				CFrame.Angles(0, 0, angle)
			)
		end
	else
		local screenCount = profile.screens
		if screenCount > 0 then
			local maxScreens = math.min(screenCount, 3)
			local screenWidth = math.min(width * (if maxScreens == 1 then 0.62 else 0.26), 3.2)
			local screenHeight =
				math.min(height * (if profile.style == "monitorwall" then 0.24 else 0.34), 1.2)
			local rows = if profile.style == "monitorwall" then 2 else 1
			for i = 1, math.min(screenCount, 6) do
				local col = (i - 1) % maxScreens
				local row = math.floor((i - 1) / maxScreens)
				local x = (col - (maxScreens - 1) / 2) * screenWidth * 1.2
				local y = if rows == 2
					then height * 0.16 - row * screenHeight * 1.18
					else height * 0.18
				P.screen(
					ctx,
					"Display_" .. i,
					Vector2.new(screenWidth, screenHeight),
					Vector3.new(x, y, front - 0.08),
					profile.accent
				)
			end
		end
		if
			profile.style == "access"
			or profile.style == "security"
			or profile.style == "keypad"
			or profile.style == "cellLog"
		then
			local rows = math.max(1, math.ceil(profile.keys / 3))
			for i = 1, profile.keys do
				local col = (i - 1) % 3
				local row = math.floor((i - 1) / 3)
				P.part(
					ctx,
					"Key_" .. i,
					Vector3.new(0.16, 0.13, 0.08),
					Vector3.new((col - 1) * 0.23, -height * 0.16 - row * 0.22, front - 0.13),
					if i == profile.keys then profile.accent else C.edge,
					Enum.Material.Metal
				)
			end
		else
			for i = 1, math.min(profile.keys, 10) do
				local x = (i - (math.min(profile.keys, 10) + 1) / 2) * math.min(width * 0.075, 0.3)
				P.part(
					ctx,
					"ControlKey_" .. i,
					Vector3.new(0.16, 0.1, 0.09),
					Vector3.new(x, -height * 0.28, front - 0.13),
					if i == 1 then profile.accent else C.edge,
					Enum.Material.Metal
				)
			end
		end
		local knobCount = if profile.style == "radio" or profile.style == "radioDesk" then 3 else 2
		for i = 1, knobCount do
			local x = width * (0.28 + i * 0.08)
			P.part(
				ctx,
				"TuningKnob_" .. i,
				Vector3.new(0.16, 0.16, 0.13),
				Vector3.new(x, -height * 0.12, front - 0.12),
				C.amber,
				Enum.Material.Metal,
				Enum.PartType.Ball
			)
		end
	end

	if profile.style == "radio" then
		for i = 1, 5 do
			P.part(
				ctx,
				"SpeakerSlot_" .. i,
				Vector3.new(width * 0.16, 0.035, 0.04),
				Vector3.new(-width * 0.28, -height * 0.05 - i * 0.09, front - 0.1),
				C.edge
			)
		end
	elseif profile.style == "antenna" then
		P.part(
			ctx,
			"SignalWhip",
			Vector3.new(0.05, height * 0.5, 0.05),
			Vector3.new(width * 0.38, height * 0.65, 0),
			C.edge
		)
		P.indicator(ctx, "SignalPeak", Vector3.new(width * 0.38, height * 0.93, 0), profile.accent)
	elseif profile.style == "server" or profile.style == "recovery" then
		for i = 1, 5 do
			P.part(
				ctx,
				"DriveBay_" .. i,
				Vector3.new(width * 0.2, 0.08, 0.08),
				Vector3.new(
					-width * 0.32 + ((i - 1) % 2) * width * 0.42,
					height * 0.25 - math.floor((i - 1) / 2) * 0.2,
					front - 0.1
				),
				C.edge
			)
			P.indicator(
				ctx,
				"DriveLight_" .. i,
				Vector3.new(
					-width * 0.24 + ((i - 1) % 2) * width * 0.42,
					height * 0.25 - math.floor((i - 1) / 2) * 0.2,
					front - 0.16
				),
				if i % 2 == 0 then C.green else profile.accent,
				0.09
			)
		end
	end
	P.indicator(
		ctx,
		"PowerLamp",
		Vector3.new(width * 0.4, height * 0.38, front - 0.12),
		profile.accent
	)
end

local Electronics = {}

function Electronics.supports(kind: string): boolean
	return PROFILES[kind] ~= nil
end

function Electronics.build(ctx: P.Context)
	local profile = PROFILES[ctx.kind]
	assert(profile, "missing electronics profile for " .. ctx.kind)
	build(ctx, profile)
end

return Electronics
