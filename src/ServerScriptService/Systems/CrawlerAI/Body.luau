--!strict
-- THE CRAWLER's body: a low, wide, multi-limbed thing that fits in vents - built from
-- plain parts, no external assets. Anchored, no collision/queries/touch.

local Body = {}

Body.EYE_HEIGHT = 1.8

local COLOR = Color3.fromRGB(22, 16, 18)
local ROOT_NAME = "Root"
local GLOW_NAME = "Glow"

-- name, size, centre offset from the feet (very low to ground)
local PARTS: { { any } } = {
	{ "LegFL", Vector3.new(0.35, 1.2, 0.35), Vector3.new(-0.7, 0.6, -0.7) },
	{ "LegFR", Vector3.new(0.35, 1.2, 0.35), Vector3.new(0.7, 0.6, -0.7) },
	{ "LegML", Vector3.new(0.35, 1.2, 0.35), Vector3.new(-0.7, 0.6, 0) },
	{ "LegMR", Vector3.new(0.35, 1.2, 0.35), Vector3.new(0.7, 0.6, 0) },
	{ "LegRL", Vector3.new(0.35, 1.2, 0.35), Vector3.new(-0.7, 0.6, 0.7) },
	{ "LegRR", Vector3.new(0.35, 1.2, 0.35), Vector3.new(0.7, 0.6, 0.7) },
	{ "Body", Vector3.new(2.2, 0.8, 1.8), Vector3.new(0, 1.4, 0) },
	{ "Head", Vector3.new(1.0, 0.7, 1.0), Vector3.new(0, 1.8, 0.5) },
	{ "MandibleL", Vector3.new(0.4, 0.5, 0.2), Vector3.new(-0.4, 1.7, 1.0) },
	{ "MandibleR", Vector3.new(0.4, 0.5, 0.2), Vector3.new(0.4, 1.7, 1.0) },
}

local function newPart(name: string, size: Vector3, offset: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(offset)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Color = COLOR
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Returns an unparented model whose pivot is at the body's centre, facing -Z.
function Body.build(): Model
	local model = Instance.new("Model")
	model.Name = "TheCrawler"
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Crawler")

	local root = newPart(ROOT_NAME, Vector3.new(1, 1, 1), Vector3.new(0, 1.4, 0), model)
	root.Transparency = 1
	root.CastShadow = false
	root.PivotOffset = CFrame.new(0, -1.4, 0)
	model.PrimaryPart = root

	for _, definition in PARTS do
		newPart(definition[1], definition[2], definition[3], model)
	end

	-- Faint sickly green glow under the body.
	local glow = Instance.new("PointLight")
	glow.Name = GLOW_NAME
	glow.Color = Color3.fromRGB(80, 160, 60)
	glow.Range = 8
	glow.Brightness = 0.4
	glow.Shadows = false
	glow.Parent = model:FindFirstChild("Body")

	return model
end

-- 0 = solid, 1 = invisible.
function Body.setTransparency(model: Model, transparency: number)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= ROOT_NAME then
			child.Transparency = transparency
		end
	end
	local body = model:FindFirstChild("Body")
	local glow = body and body:FindFirstChild(GLOW_NAME)
	if glow and glow:IsA("PointLight") then
		glow.Enabled = transparency < 0.5
	end
end

-- Pulse the glow (called when sensing prey).
function Body.pulseGlow(model: Model, intensity: number)
	local body = model:FindFirstChild("Body")
	local glow = body and body:FindFirstChild(GLOW_NAME)
	if glow and glow:IsA("PointLight") then
		glow.Brightness = math.clamp(0.4 + intensity, 0, 1.5)
		task.delay(0.3, function()
			if glow and glow.Parent then
				glow.Brightness = 0.4
			end
		end)
	end
end

return Body
