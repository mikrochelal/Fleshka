--!strict
-- Purpose-built visual assemblies for the runtime task objects that have no saved map anchor.
local P = require(script.Parent.TaskArtParts)
local Electronics = require(script.Parent.TaskArtElectronics)
local Industrial = require(script.Parent.TaskArtIndustrial)
local Medical = require(script.Parent.TaskArtMedical)

local TaskArt = {}

local COLORS = {
	shell = Color3.fromRGB(38, 45, 49),
	edge = Color3.fromRGB(91, 103, 105),
	teal = Color3.fromRGB(55, 153, 160),
	cyan = Color3.fromRGB(79, 191, 194),
	amber = Color3.fromRGB(209, 146, 52),
	red = Color3.fromRGB(177, 53, 44),
	paper = Color3.fromRGB(213, 207, 183),
	ink = Color3.fromRGB(57, 63, 63),
	olive = Color3.fromRGB(103, 108, 72),
}

local function makePart(
	parent: Model,
	item: BasePart,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Size = size
	part.CFrame = item.CFrame * CFrame.new(offset)
	part.Color = color
	part.Material = material
	if shape then
		part.Shape = shape
	end
	part.Parent = parent
	return part
end

local function addDocument(model: Model, item: BasePart, id: string)
	local width = math.max(item.Size.X * 0.94, 1.25)
	local depth = math.max(item.Size.Z * 0.9, 0.9)
	local isLedger = id == "IncidentLog" or id == "OperatorLog"
	local isClipboard = id == "StartupMemo" or id == "FeederNote" or id == "ExaminationLog"
	local isTape = id == "TapeTranscript"
	local isSealed = id == "ArchiveCodeNote"
	local coverColor = if isLedger
		then COLORS.olive
		else if isSealed then COLORS.red else COLORS.shell
	local baseY = item.Size.Y * 0.5 + 0.035

	if isTape then
		local cassette = makePart(
			model,
			item,
			"CassetteCase",
			Vector3.new(width * 0.72, 0.16, depth * 0.7),
			Vector3.new(0, baseY, 0),
			COLORS.shell,
			Enum.Material.Metal,
			nil
		)
		cassette:SetAttribute("TaskArtifact", "TapeTranscript")
		for index = 1, 2 do
			local x = (index == 1 and -1 or 1) * width * 0.16
			local reel = makePart(
				model,
				item,
				"TapeReel_" .. index,
				Vector3.new(0.22, 0.06, 0.22),
				Vector3.new(x, baseY + 0.1, 0),
				COLORS.edge,
				Enum.Material.Metal,
				Enum.PartType.Ball
			)
			reel:SetAttribute("ReelIndex", index)
		end
	end

	local cover = makePart(
		model,
		item,
		"CoverBoard",
		Vector3.new(width, 0.07, depth),
		Vector3.new(0, baseY, 0),
		coverColor,
		Enum.Material.SmoothPlastic,
		nil
	)
	local page = makePart(
		model,
		item,
		"PaperSheet",
		Vector3.new(width * 0.9, 0.025, depth * 0.84),
		Vector3.new(0, baseY + 0.05, 0),
		COLORS.paper,
		Enum.Material.SmoothPlastic,
		nil
	)
	cover:SetAttribute("TaskArtifact", id)
	page:SetAttribute("TaskArtifact", id)

	if isLedger then
		makePart(
			model,
			item,
			"LedgerSpine",
			Vector3.new(0.14, 0.1, depth * 0.98),
			Vector3.new(-width * 0.43, baseY + 0.03, 0),
			COLORS.edge,
			Enum.Material.Metal,
			nil
		)
		for index = 1, 5 do
			makePart(
				model,
				item,
				"BindingRing_" .. index,
				Vector3.new(0.08, 0.1, 0.08),
				Vector3.new(-width * 0.43, baseY + 0.09, -depth * 0.35 + index * depth * 0.14),
				COLORS.amber,
				Enum.Material.Metal,
				Enum.PartType.Ball
			)
		end
	elseif isClipboard then
		makePart(
			model,
			item,
			"ClipboardClip",
			Vector3.new(width * 0.26, 0.07, 0.11),
			Vector3.new(0, baseY + 0.09, -depth * 0.42),
			COLORS.edge,
			Enum.Material.Metal,
			nil
		)
		makePart(
			model,
			item,
			"HazardHeader",
			Vector3.new(width * 0.82, 0.025, 0.1),
			Vector3.new(0, baseY + 0.07, -depth * 0.28),
			COLORS.amber,
			Enum.Material.Neon,
			nil
		)
	elseif isSealed then
		makePart(
			model,
			item,
			"SecuritySeal",
			Vector3.new(0.3, 0.07, 0.3),
			Vector3.new(width * 0.27, baseY + 0.09, depth * 0.2),
			COLORS.red,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
	else
		makePart(
			model,
			item,
			"FolderTab",
			Vector3.new(width * 0.24, 0.06, 0.16),
			Vector3.new(-width * 0.26, baseY + 0.07, -depth * 0.42),
			if id == "AdminDocument" then COLORS.amber else COLORS.teal,
			Enum.Material.SmoothPlastic,
			nil
		)
	end

	for index = 1, 4 do
		makePart(
			model,
			item,
			"PrintedLine_" .. index,
			Vector3.new(width * (0.52 + (index % 2) * 0.16), 0.012, 0.018),
			Vector3.new(0, baseY + 0.071, -depth * 0.2 + index * depth * 0.13),
			COLORS.ink,
			Enum.Material.SmoothPlastic,
			nil
		)
	end
end

local function addBattery(model: Model, item: BasePart, id: string)
	local width, height, depth = item.Size.X, item.Size.Y, item.Size.Z
	local accent = if id == "Battery_Lockers"
		then COLORS.teal
		elseif id == "Battery_Maintenance" then COLORS.amber
		else COLORS.olive
	makePart(
		model,
		item,
		"BatteryCase",
		Vector3.new(width * 0.86, height * 0.76, depth * 0.84),
		Vector3.new(0, 0, 0),
		COLORS.shell,
		Enum.Material.Metal,
		nil
	)
	for index = 1, 3 do
		local z = -depth * 0.25 + (index - 1) * depth * 0.25
		makePart(
			model,
			item,
			"CoolingRib_" .. index,
			Vector3.new(width * 0.9, height * 0.08, 0.07),
			Vector3.new(0, -height * 0.08, z),
			COLORS.edge,
			Enum.Material.Metal,
			nil
		)
	end
	makePart(
		model,
		item,
		"PositiveTerminal",
		Vector3.new(width * 0.2, height * 0.2, depth * 0.18),
		Vector3.new(-width * 0.2, height * 0.42, -depth * 0.2),
		COLORS.amber,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	makePart(
		model,
		item,
		"NegativeTerminal",
		Vector3.new(width * 0.2, height * 0.2, depth * 0.18),
		Vector3.new(width * 0.2, height * 0.42, -depth * 0.2),
		COLORS.edge,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	local indicator = makePart(
		model,
		item,
		"ChargeIndicator",
		Vector3.new(0.13, 0.13, 0.13),
		Vector3.new(0, height * 0.44, depth * 0.26),
		accent,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	indicator:SetAttribute("TaskArtifact", id)
end

local function addRadio(model: Model, item: BasePart)
	local sx, sy, sz = item.Size.X, item.Size.Y, item.Size.Z
	makePart(
		model,
		item,
		"RadioChassis",
		Vector3.new(sx * 0.92, sy * 0.78, sz * 0.88),
		Vector3.new(0, -sy * 0.05, 0),
		COLORS.shell,
		Enum.Material.Metal,
		nil
	)
	makePart(
		model,
		item,
		"FacePlate",
		Vector3.new(sx * 0.82, sy * 0.5, 0.06),
		Vector3.new(0, -sy * 0.02, -sz * 0.47),
		COLORS.edge,
		Enum.Material.Metal,
		nil
	)
	local display = makePart(
		model,
		item,
		"FrequencyDisplay",
		Vector3.new(sx * 0.38, sy * 0.18, 0.035),
		Vector3.new(-sx * 0.2, sy * 0.11, -sz * 0.51),
		COLORS.amber,
		Enum.Material.Neon,
		nil
	)
	display:SetAttribute("ScreenActive", true)
	for index = 1, 5 do
		makePart(
			model,
			item,
			"SpeakerSlot_" .. index,
			Vector3.new(sx * 0.22, 0.035, 0.025),
			Vector3.new(-sx * 0.24, -sy * 0.1 - index * sy * 0.065, -sz * 0.515),
			COLORS.shell,
			Enum.Material.Metal,
			nil
		)
	end
	for index = 1, 3 do
		makePart(
			model,
			item,
			"TuningKnob_" .. index,
			Vector3.new(0.18, 0.18, 0.18),
			Vector3.new(sx * 0.16 + (index - 2) * sx * 0.2, -sy * 0.16, -sz * 0.55),
			COLORS.edge,
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
	end
	makePart(
		model,
		item,
		"Antenna",
		Vector3.new(0.045, sy * 0.72, 0.045),
		Vector3.new(sx * 0.32, sy * 0.62, 0),
		COLORS.edge,
		Enum.Material.Metal,
		nil
	)
	makePart(
		model,
		item,
		"AntennaTip",
		Vector3.new(0.09, 0.09, 0.09),
		Vector3.new(sx * 0.32, sy * 1.0, 0),
		COLORS.amber,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
end

local function addElevatorPanel(model: Model, item: BasePart)
	local sx, sy, sz = item.Size.X, item.Size.Y, item.Size.Z
	makePart(
		model,
		item,
		"CallStationHousing",
		Vector3.new(sx * 0.84, sy * 0.9, sz * 0.8),
		Vector3.new(0, 0, 0),
		COLORS.shell,
		Enum.Material.Metal,
		nil
	)
	makePart(
		model,
		item,
		"InsetFace",
		Vector3.new(sx * 0.7, sy * 0.72, 0.05),
		Vector3.new(0, 0, -sz * 0.43),
		COLORS.edge,
		Enum.Material.Metal,
		nil
	)
	local screen = makePart(
		model,
		item,
		"Screen",
		Vector3.new(sx * 0.48, sy * 0.16, 0.035),
		Vector3.new(0, sy * 0.24, -sz * 0.47),
		COLORS.teal,
		Enum.Material.Neon,
		nil
	)
	screen:SetAttribute("ScreenActive", true)
	for index = 1, 2 do
		local y = sy * (index == 1 and 0.02 or -0.18)
		local button = makePart(
			model,
			item,
			"CallButton_" .. index,
			Vector3.new(0.34, 0.34, 0.1),
			Vector3.new(0, y, -sz * 0.5),
			if index == 1 then COLORS.amber else COLORS.teal,
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		button:SetAttribute("ButtonIndex", index)
	end
	makePart(
		model,
		item,
		"FloorArrowUp",
		Vector3.new(0.14, 0.14, 0.04),
		Vector3.new(-sx * 0.27, sy * 0.25, -sz * 0.49),
		COLORS.amber,
		Enum.Material.Neon,
		nil
	)
	makePart(
		model,
		item,
		"FloorArrowDown",
		Vector3.new(0.14, 0.14, 0.04),
		Vector3.new(sx * 0.27, sy * 0.25, -sz * 0.49),
		COLORS.teal,
		Enum.Material.Neon,
		nil
	)
end

local function addArchiveTerminal(model: Model, item: BasePart)
	local sx, sy, sz = item.Size.X, item.Size.Y, item.Size.Z
	makePart(
		model,
		item,
		"ArchiveHousing",
		Vector3.new(sx * 0.84, sy * 0.9, sz * 0.8),
		Vector3.zero,
		COLORS.shell,
		Enum.Material.Metal,
		nil
	)
	makePart(
		model,
		item,
		"ScreenBezel",
		Vector3.new(sx * 0.68, sy * 0.46, 0.12),
		Vector3.new(0, sy * 0.18, -sz * 0.4),
		COLORS.edge,
		Enum.Material.Metal,
		nil
	)
	local display = makePart(
		model,
		item,
		"ArchiveDisplay",
		Vector3.new(sx * 0.60, sy * 0.36, 0.04),
		Vector3.new(0, sy * 0.18, -sz * 0.47),
		COLORS.cyan,
		Enum.Material.Neon,
		nil
	)
	display:SetAttribute("TaskDisplay", true)
	display:SetAttribute("TaskArtifact", "ArchiveTerminal")
	makePart(
		model,
		item,
		"InputShelf",
		Vector3.new(sx * 0.62, 0.12, sz * 0.18),
		Vector3.new(0, -sy * 0.22, -sz * 0.39),
		COLORS.edge,
		Enum.Material.Metal,
		nil
	)
	for index = 1, 5 do
		local x = (index - 3) * sx * 0.09
		makePart(
			model,
			item,
			"ControlKey_" .. index,
			Vector3.new(0.24, 0.12, 0.16),
			Vector3.new(x, -sy * 0.20, -sz * 0.47),
			if index == 1 then COLORS.amber else COLORS.teal,
			Enum.Material.Neon,
			nil
		)
	end
	for index = 1, 4 do
		makePart(
			model,
			item,
			"VentSlot_" .. index,
			Vector3.new(sx * 0.08, 0.025, 0.025),
			Vector3.new(-sx * 0.28 + index * sx * 0.12, -sy * 0.37, -sz * 0.41),
			COLORS.edge,
			Enum.Material.Metal,
			nil
		)
	end
end
function TaskArt.build(model: Model, id: string, kind: string, item: BasePart)
	model:SetAttribute("TLS_TaskModelId", id)
	item.Transparency = 1
	item.CanCollide = false
	item.CanTouch = false
	local art = Instance.new("Model")
	art.Name = "TLS_ArtPreview"
	art.Parent = model
	local ctx: P.Context = { model = art, item = item, id = id, kind = kind }
	if id == "ElevatorPanel" then
		addElevatorPanel(art, item)
	elseif kind == "ArchiveTerminal" then
		addArchiveTerminal(art, item)
	elseif
		kind == "Document"
		or kind == "ClassifiedDoc"
		or kind == "PrisonerLog"
		or kind == "FinalLog"
	then
		addDocument(art, item, id)
	elseif kind == "Radio" then
		addRadio(art, item)
	elseif kind == "Battery" then
		addBattery(art, item, id)
	elseif Electronics.supports(kind) then
		Electronics.build(ctx)
	elseif Industrial.supports(kind) then
		Industrial.build(ctx)
	elseif Medical.supports(kind) then
		Medical.build(ctx)
	else
		error("No task art profile registered for " .. id .. " (" .. kind .. ")")
	end
end

return TaskArt
