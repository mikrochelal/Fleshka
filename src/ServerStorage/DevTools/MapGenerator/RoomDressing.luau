--!strict
-- Builds a compact, collision-aware set piece for each expansion room. All geometry is
-- made from Roblox primitives; no external asset IDs or runtime gameplay dependencies.

local Plan = require(script.Parent.Plan)
local RoomSignatures = require(script.Parent.RoomSignatures)

type Palette = {
	primary: Color3,
	secondary: Color3,
	accent: Color3,
	material: Enum.Material,
}

local PALETTES: { [string]: Palette } = {
	industrial = {
		primary = Color3.fromRGB(54, 59, 62),
		secondary = Color3.fromRGB(83, 78, 66),
		accent = Color3.fromRGB(125, 102, 65),
		material = Enum.Material.Metal,
	},
	residential = {
		primary = Color3.fromRGB(62, 60, 57),
		secondary = Color3.fromRGB(88, 82, 72),
		accent = Color3.fromRGB(105, 97, 82),
		material = Enum.Material.Wood,
	},
	medical = {
		primary = Color3.fromRGB(67, 74, 69),
		secondary = Color3.fromRGB(98, 102, 94),
		accent = Color3.fromRGB(104, 119, 106),
		material = Enum.Material.Metal,
	},
	research = {
		primary = Color3.fromRGB(49, 58, 64),
		secondary = Color3.fromRGB(72, 81, 85),
		accent = Color3.fromRGB(83, 112, 121),
		material = Enum.Material.Metal,
	},
	ruined = {
		primary = Color3.fromRGB(57, 57, 54),
		secondary = Color3.fromRGB(79, 74, 66),
		accent = Color3.fromRGB(96, 77, 61),
		material = Enum.Material.Concrete,
	},
	signal = {
		primary = Color3.fromRGB(42, 44, 54),
		secondary = Color3.fromRGB(66, 68, 80),
		accent = Color3.fromRGB(88, 104, 126),
		material = Enum.Material.CorrodedMetal,
	},
}

local function addPart(
	parent: Instance,
	pivot: CFrame,
	name: string,
	size: Vector3,
	offset: Vector3,
	material: Enum.Material,
	color: Color3,
	collidable: boolean?,
	shape: Enum.PartType?,
	rotation: Vector3?
): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Material = material
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = collidable == true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	if shape then
		part.Shape = shape
	end
	local angles = rotation or Vector3.zero
	part.CFrame = pivot
		* CFrame.new(offset)
		* CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
	part.Parent = parent
	return part
end

local function addScreen(parent: Instance, pivot: CFrame, palette: Palette, scale: number)
	local frame = addPart(
		parent,
		pivot,
		"InstrumentConsole",
		Vector3.new(1.4, 1.4, 0.8) * scale,
		Vector3.new(1.05, 0.9, -1.15),
		palette.material,
		palette.secondary,
		true
	)
	addPart(
		parent,
		pivot,
		"InactiveDisplay",
		Vector3.new(1.05, 0.78, 0.08) * scale,
		Vector3.new(1.05, 1.02, -1.57),
		Enum.Material.Glass,
		palette.accent
	)
	return frame
end

local function buildSetPiece(
	parent: Instance,
	pivot: CFrame,
	room: Plan.Room,
	palette: Palette,
	scale: number,
	variation: number
)
	local theme = room.theme
	if theme == "industrial" then
		addPart(
			parent,
			pivot,
			"PumpSkid",
			Vector3.new(4.2, 0.45, 3.8) * scale,
			Vector3.new(0, 0.3, 0),
			palette.material,
			palette.primary,
			true
		)
		addPart(
			parent,
			pivot,
			"MotorHousing",
			Vector3.new(1.8, 1.65, 1.6) * scale,
			Vector3.new(-0.75, 1.35, 0.55),
			palette.material,
			palette.secondary,
			true
		)
		addPart(
			parent,
			pivot,
			"PressureTank",
			Vector3.new(1.25, 3.1, 1.25) * scale,
			Vector3.new(1.2, 0.525 + 1.55 * scale, -0.75),
			palette.material,
			palette.primary,
			true,
			Enum.PartType.Cylinder
		)
		addPart(
			parent,
			pivot,
			"PressureCap",
			Vector3.new(1.35, 0.2, 1.35) * scale,
			Vector3.new(1.2, 0.525 + 3.2 * scale, -0.75),
			palette.material,
			palette.secondary,
			false,
			Enum.PartType.Cylinder
		)
		addScreen(parent, pivot, palette, scale)
		for index = 1, 1 + variation % 2 do
			addPart(
				parent,
				pivot,
				`ServicePipe_{index}`,
				Vector3.new(0.32, 2.8, 0.32) * scale,
				Vector3.new(-0.1, 2.7 + index * 0.48, 1.45),
				palette.material,
				palette.secondary,
				false,
				Enum.PartType.Cylinder,
				Vector3.new(0, 0, 90)
			)
		end
	elseif theme == "residential" then
		addPart(
			parent,
			pivot,
			"BunkFrame",
			Vector3.new(3.35, 0.65, 4.8) * scale,
			Vector3.new(0, 0.55, 0),
			palette.material,
			palette.primary,
			true
		)
		addPart(
			parent,
			pivot,
			"WornMattress",
			Vector3.new(3.05, 0.48, 4.45) * scale,
			Vector3.new(0, 1.08, 0),
			Enum.Material.Fabric,
			palette.secondary,
			true
		)
		addPart(
			parent,
			pivot,
			"FoldedBlanket",
			Vector3.new(2.9, 0.18, 1.75) * scale,
			Vector3.new(0, 1.36, 1.1),
			Enum.Material.Fabric,
			palette.accent
		)
		addPart(
			parent,
			pivot,
			"BedsideLocker",
			Vector3.new(1.0, 1.5, 1.0) * scale,
			Vector3.new(1.55, 0.95, -1.15),
			palette.material,
			palette.secondary,
			true
		)
		addPart(
			parent,
			pivot,
			"LockerHandle",
			Vector3.new(0.35, 0.08, 0.06) * scale,
			Vector3.new(1.55, 1.0, -1.68),
			Enum.Material.Metal,
			palette.accent
		)
	elseif theme == "medical" then
		addPart(
			parent,
			pivot,
			"TreatmentTrolleyBase",
			Vector3.new(3.3, 0.4, 4.7) * scale,
			Vector3.new(0, 0.55, 0),
			palette.material,
			palette.primary,
			true
		)
		addPart(
			parent,
			pivot,
			"TrolleyMattress",
			Vector3.new(3.0, 0.5, 4.35) * scale,
			Vector3.new(0, 1.0, 0),
			Enum.Material.Fabric,
			palette.secondary,
			true
		)
		for side = -1, 1, 2 do
			addPart(
				parent,
				pivot,
				`BedRail_{side}`,
				Vector3.new(0.12, 0.55, 3.7) * scale,
				Vector3.new(side * 1.45, 1.48, 0),
				palette.material,
				palette.accent
			)
		end
		addScreen(parent, pivot, palette, scale * 0.8)
		addPart(
			parent,
			pivot,
			"InstrumentTray",
			Vector3.new(1.0, 0.12, 0.8) * scale,
			Vector3.new(-1.35, 1.55, -1.45),
			palette.material,
			palette.secondary
		)
	elseif theme == "research" then
		addPart(
			parent,
			pivot,
			"ContainmentBase",
			Vector3.new(3.8, 0.5, 3.8) * scale,
			Vector3.new(0, 0.35, 0),
			palette.material,
			palette.primary,
			true
		)
		addPart(
			parent,
			pivot,
			"TestCylinder",
			Vector3.new(2.0, 3.8, 2.0) * scale,
			Vector3.new(-0.45, 0.6 + 1.9 * scale, 0.25),
			Enum.Material.Glass,
			palette.secondary,
			true,
			Enum.PartType.Cylinder
		)
		addPart(
			parent,
			pivot,
			"CylinderCollarTop",
			Vector3.new(2.2, 0.22, 2.2) * scale,
			Vector3.new(-0.45, 0.6 + 3.91 * scale, 0.25),
			palette.material,
			palette.accent,
			false,
			Enum.PartType.Cylinder
		)
		addPart(
			parent,
			pivot,
			"CylinderCollarBottom",
			Vector3.new(2.2, 0.22, 2.2) * scale,
			Vector3.new(-0.45, 0.6 + 0.11 * scale, 0.25),
			palette.material,
			palette.accent,
			false,
			Enum.PartType.Cylinder
		)
		addScreen(parent, pivot, palette, scale * 0.9)
		addPart(
			parent,
			pivot,
			"CableRun",
			Vector3.new(0.18, 3.0, 0.18) * scale,
			Vector3.new(1.45, 2.0, 1.25),
			palette.material,
			palette.secondary
		)
	elseif theme == "ruined" then
		addPart(
			parent,
			pivot,
			"DebrisSlab",
			Vector3.new(4.2, 0.35, 2.7) * scale,
			Vector3.new(0, 0.22, 0),
			Enum.Material.Concrete,
			palette.primary,
			true
		)
		for index = 1, 3 do
			local width = (0.8 + (index + variation) % 3 * 0.35) * scale
			local height = (0.35 + index % 2 * 0.25) * scale
			addPart(
				parent,
				pivot,
				`ConcreteFragment_{index}`,
				Vector3.new(width, height, 0.9 * scale),
				Vector3.new(-1.0 + index * 0.72, 0.4 + height / 2, 0.15 + (index % 2) * 0.55),
				Enum.Material.Concrete,
				palette.secondary,
				false,
				Enum.PartType.Wedge
			)
		end
		addPart(
			parent,
			pivot,
			"ExposedPipe",
			Vector3.new(0.28, 3.6, 0.28) * scale,
			Vector3.new(0, 1.05, -1.15),
			Enum.Material.CorrodedMetal,
			palette.accent,
			false,
			Enum.PartType.Cylinder,
			Vector3.new(0, 0, 90)
		)
	elseif theme == "signal" then
		addPart(
			parent,
			pivot,
			"CoreAnchor",
			Vector3.new(4.0, 0.5, 4.0) * scale,
			Vector3.new(0, 0.35, 0),
			palette.material,
			palette.primary,
			true
		)
		addPart(
			parent,
			pivot,
			"SignalColumn",
			Vector3.new(1.3, 4.6, 1.3) * scale,
			Vector3.new(0, 0.6 + 2.3 * scale, 0),
			palette.material,
			palette.secondary,
			true,
			Enum.PartType.Cylinder
		)
		for index = 1, 4 do
			local angle = math.rad((index - 1) * 90 + variation * 12)
			local x, z = math.cos(angle) * 1.65, math.sin(angle) * 1.65
			addPart(
				parent,
				pivot,
				`ArrayPylon_{index}`,
				Vector3.new(0.36, 3.6, 0.36) * scale,
				Vector3.new(x, 0.6 + 1.8 * scale, z),
				palette.material,
				palette.secondary,
				true
			)
		end
		addPart(
			parent,
			pivot,
			"ReceiverConsole",
			Vector3.new(1.4, 1.25, 0.8) * scale,
			Vector3.new(1.25, 0.82, -1.45),
			palette.material,
			palette.accent,
			true
		)
		addPart(
			parent,
			pivot,
			"DeadStatusScreen",
			Vector3.new(1.0, 0.55, 0.08) * scale,
			Vector3.new(1.25, 1.08, -1.88),
			Enum.Material.Glass,
			palette.secondary
		)
	end
end

local RoomDressing = {}

function RoomDressing.build(layout: Plan.Layout, room: Plan.Room, parent: Instance)
	if not room.theme or not room.roomNumber then
		return
	end
	local palette = PALETTES[room.theme]
	if not palette then
		return
	end

	local variation = room.variation or 0
	local width, depth = room.x1 - room.x0, room.z1 - room.z0
	local scale = math.clamp(math.min(width, depth) / 24, 0.78, 1.18)
	local x = room.x0 + (if variation % 2 == 0 then 3.5 else width - 3.5)
	local z = room.z0 + (if variation < 2 then 3.5 else depth - 3.5)
	local pivot = CFrame.new(layout.origin.x + x, layout.origin.y, layout.origin.z + z)
		* CFrame.Angles(0, math.rad(variation * 90), 0)

	local dressing = Instance.new("Folder")
	dressing.Name = "RoomSetPieces"
	dressing.Parent = parent

	if room.layoutRole ~= "corridor" and room.layoutRole ~= "passage" then
		local assembly = Instance.new("Model")
		assembly.Name = string.format("Room%03d_%s", room.roomNumber, room.theme)
		assembly:SetAttribute("RoomNumber", room.roomNumber)
		assembly:SetAttribute("Theme", room.theme)
		assembly:SetAttribute("Variation", variation)
		assembly:SetAttribute("RoomName", room.name)
		assembly.Parent = dressing
		-- Signature props use a fixed, floor-tested scale so room-size variation cannot lift them.
		if not RoomSignatures.build(assembly, pivot, room, 1) then
			buildSetPiece(assembly, pivot, room, palette, scale, variation)
		end
	end

	-- Number plate at a fixed corner, clear of the centered doorway and floor path.
	local plate = addPart(
		dressing,
		CFrame.new(
			layout.origin.x + room.x0 + 2.1,
			layout.origin.y + room.height - 2.0,
			layout.origin.z + room.z0 + 0.65
		),
		string.format("RoomNumberPlate_%03d", room.roomNumber),
		Vector3.new(2.3, 1.25, 0.16),
		Vector3.zero,
		Enum.Material.Metal,
		Color3.fromRGB(37, 40, 43),
		false
	)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "RoomNumber"
	gui.Face = Enum.NormalId.Back
	gui.PixelsPerStud = 48
	gui.LightInfluence = 1
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Name = "Number"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = string.format("ST-09   %03d", room.roomNumber)
	label.TextColor3 = Color3.fromRGB(164, 174, 178)
	label.TextScaled = true
	label.Parent = gui
end

return RoomDressing
