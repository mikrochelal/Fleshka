--!strict
-- Shared, grounded primitives used by the room-signature prop builders.

export type Palette = {
	primary: Color3,
	secondary: Color3,
	accent: Color3,
	material: Enum.Material,
}

local PALETTES: { [string]: Palette } = {
	industrial = {
		primary = Color3.fromRGB(54, 59, 62),
		secondary = Color3.fromRGB(83, 78, 66),
		accent = Color3.fromRGB(150, 112, 62),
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
		accent = Color3.fromRGB(128, 145, 127),
		material = Enum.Material.Metal,
	},
	research = {
		primary = Color3.fromRGB(49, 58, 64),
		secondary = Color3.fromRGB(72, 81, 85),
		accent = Color3.fromRGB(83, 132, 145),
		material = Enum.Material.Metal,
	},
	ruined = {
		primary = Color3.fromRGB(57, 57, 54),
		secondary = Color3.fromRGB(79, 74, 66),
		accent = Color3.fromRGB(145, 66, 54),
		material = Enum.Material.CorrodedMetal,
	},
	signal = {
		primary = Color3.fromRGB(42, 44, 54),
		secondary = Color3.fromRGB(66, 68, 80),
		accent = Color3.fromRGB(117, 92, 116),
		material = Enum.Material.CorrodedMetal,
	},
}

local Parts = {}

function Parts.palette(theme: string): Palette?
	return PALETTES[theme]
end

function Parts.has(name: string, word: string): boolean
	return string.find(name, word, 1, true) ~= nil
end

function Parts.part(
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
	local result = Instance.new("Part")
	result.Name = name
	result.Anchored = true
	result.Size = size
	result.Material = material
	result.Color = color
	result.CanCollide = collidable == true
	result.CanQuery = false
	result.CanTouch = false
	result.CastShadow = false
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		result.Shape = shape
	end
	local angles = rotation or Vector3.zero
	result.CFrame = pivot
		* CFrame.new(offset)
		* CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
	result.Parent = parent
	return result
end

function Parts.console(
	parent: Instance,
	pivot: CFrame,
	palette: Palette,
	label: string,
	scale: number
): ()
	Parts.part(
		parent,
		pivot,
		label .. "Cabinet",
		Vector3.new(2.2, 1.6, 0.9) * scale,
		Vector3.new(0, 0.8 * scale, 0),
		palette.material,
		palette.primary,
		true
	)
	Parts.part(
		parent,
		pivot,
		label .. "Display",
		Vector3.new(1.65, 0.75, 0.08) * scale,
		Vector3.new(0, 1.55 * scale, -0.5),
		Enum.Material.Glass,
		palette.accent
	)
	Parts.part(
		parent,
		pivot,
		label .. "Pedestal",
		Vector3.new(1.7, 0.16, 0.55) * scale,
		Vector3.new(0, 1.95 * scale, 0.12),
		palette.material,
		palette.secondary
	)
end

function Parts.bed(
	parent: Instance,
	pivot: CFrame,
	palette: Palette,
	scale: number,
	label: string
): ()
	Parts.part(
		parent,
		pivot,
		label .. "Frame",
		Vector3.new(2.8, 0.42, 4.2) * scale,
		Vector3.new(0, 0.21 * scale, 0),
		palette.material,
		palette.primary,
		true
	)
	Parts.part(
		parent,
		pivot,
		label .. "Mattress",
		Vector3.new(2.55, 0.38, 3.95) * scale,
		Vector3.new(0, 0.61 * scale, 0),
		Enum.Material.Fabric,
		palette.secondary,
		true
	)
	Parts.part(
		parent,
		pivot,
		label .. "HeadPanel",
		Vector3.new(2.75, 1.15, 0.16) * scale,
		Vector3.new(0, 1.0 * scale, -2.0),
		palette.material,
		palette.accent
	)
end

function Parts.rack(
	parent: Instance,
	pivot: CFrame,
	palette: Palette,
	scale: number,
	label: string
): ()
	for shelf = 0, 2 do
		Parts.part(
			parent,
			pivot,
			label .. "Shelf_" .. shelf,
			Vector3.new(3.0, 0.18, 0.8) * scale,
			Vector3.new(0, 0.6 * scale + shelf * 1.25 * scale, 0),
			palette.material,
			palette.secondary,
			shelf == 0
		)
	end
	for side = -1, 1, 2 do
		Parts.part(
			parent,
			pivot,
			label .. "Upright_" .. side,
			Vector3.new(0.16, 3.3, 0.72) * scale,
			Vector3.new(side * 1.42, 1.65 * scale, 0),
			palette.material,
			palette.primary
		)
	end
end

function Parts.airlock(parent: Instance, pivot: CFrame, palette: Palette, scale: number): ()
	Parts.part(
		parent,
		pivot,
		"PressureControlCabinet",
		Vector3.new(1.15, 2.6, 0.65) * scale,
		Vector3.new(2.1, 1.3 * scale, -1.6),
		palette.material,
		palette.primary,
		true
	)
	Parts.part(
		parent,
		pivot,
		"StatusGlass",
		Vector3.new(0.62, 0.72, 0.08) * scale,
		Vector3.new(2.1, 1.78 * scale, -1.96),
		Enum.Material.Glass,
		palette.accent
	)
	Parts.part(
		parent,
		pivot,
		"DeconCanister",
		Vector3.new(0.75, 2.25, 0.75) * scale,
		Vector3.new(-2.0, 1.125 * scale, 1.5),
		palette.material,
		palette.secondary,
		true,
		Enum.PartType.Cylinder
	)
end

return Parts
