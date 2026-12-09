--!strict
-- Shared primitives for small, runtime-only task props.

export type Context = { model: Model, item: BasePart, id: string, kind: string }

local P = {}

P.Colors = table.freeze({
	shell = Color3.fromRGB(38, 45, 49),
	edge = Color3.fromRGB(91, 103, 105),
	teal = Color3.fromRGB(55, 153, 160),
	cyan = Color3.fromRGB(79, 191, 194),
	amber = Color3.fromRGB(209, 146, 52),
	red = Color3.fromRGB(177, 53, 44),
	paper = Color3.fromRGB(213, 207, 183),
	ink = Color3.fromRGB(57, 63, 63),
	olive = Color3.fromRGB(103, 108, 72),
	white = Color3.fromRGB(190, 197, 194),
	blue = Color3.fromRGB(65, 123, 164),
	green = Color3.fromRGB(67, 151, 105),
})

function P.part(
	ctx: Context,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	rotation: CFrame?,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = canCollide == true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Size = size
	part.CFrame = ctx.item.CFrame * CFrame.new(offset) * (rotation or CFrame.identity)
	part.Color = color
	part.Material = material or Enum.Material.Metal
	if shape then
		part.Shape = shape
	end
	part.Parent = ctx.model
	return part
end

function P.screen(ctx: Context, name: string, size: Vector2, offset: Vector3, color: Color3)
	local depth = math.max(ctx.item.Size.Z * 0.045, 0.04)
	P.part(
		ctx,
		name .. "Bezel",
		Vector3.new(size.X * 1.12, size.Y * 1.16, depth * 2),
		offset + Vector3.new(0, 0, depth * 0.55),
		P.Colors.edge,
		Enum.Material.Metal
	)
	local display = P.part(
		ctx,
		name,
		Vector3.new(size.X, size.Y, depth * 0.5),
		offset - Vector3.new(0, 0, depth * 0.55),
		color,
		Enum.Material.Neon
	)
	display:SetAttribute("TaskDisplay", true)
	display:SetAttribute("TaskArtifact", ctx.id)
	return display
end

function P.indicator(ctx: Context, name: string, offset: Vector3, color: Color3, scale: number?)
	return P.part(
		ctx,
		name,
		Vector3.one * (scale or 0.14),
		offset,
		color,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
end

function P.cylinder(
	ctx: Context,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	rotation: CFrame?
)
	return P.part(
		ctx,
		name,
		size,
		offset,
		color,
		Enum.Material.Metal,
		Enum.PartType.Cylinder,
		rotation
	)
end

return P
