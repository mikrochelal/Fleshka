--!strict
-- THE CRAWLER's body: a low, wide, multi-limbed thing that fits in vents - built from
-- plain parts, no external assets. Anchored, no collision/queries/touch.

local Body = {}
local MonsterModels = require(script.Parent.Parent.MonsterModels)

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
	{ "Head", Vector3.new(1.0, 0.7, 1.0), Vector3.new(0, 1.8, -0.62) },
	{ "MandibleL", Vector3.new(0.4, 0.5, 0.2), Vector3.new(-0.4, 1.7, -1.12) },
	{ "MandibleR", Vector3.new(0.4, 0.5, 0.2), Vector3.new(0.4, 1.7, -1.12) },
	{ "Carapace", Vector3.new(1.86, 0.34, 1.4), Vector3.new(0, 1.86, 0.24) },
	{ "ShoulderShellLeft", Vector3.new(0.76, 0.34, 0.68), Vector3.new(-0.75, 1.3, -0.45) },
	{ "ShoulderShellRight", Vector3.new(0.76, 0.34, 0.68), Vector3.new(0.75, 1.3, -0.45) },
	{ "EyeLeft", Vector3.new(0.16, 0.12, 0.08), Vector3.new(-0.26, 1.94, -1.14) },
	{ "EyeCenter", Vector3.new(0.16, 0.12, 0.08), Vector3.new(0, 2.02, -1.16) },
	{ "EyeRight", Vector3.new(0.16, 0.12, 0.08), Vector3.new(0.26, 1.94, -1.14) },
	{ "FangLeft", Vector3.new(0.13, 0.32, 0.12), Vector3.new(-0.24, 1.46, -1.24) },
	{ "FangRight", Vector3.new(0.13, 0.32, 0.12), Vector3.new(0.24, 1.46, -1.24) },
	{ "TailSegment1", Vector3.new(0.8, 0.52, 0.72), Vector3.new(0, 1.36, 1.0) },
	{ "TailSegment2", Vector3.new(0.58, 0.42, 0.58), Vector3.new(0, 1.22, 1.56) },
	{ "TailStinger", Vector3.new(0.2, 0.34, 0.22), Vector3.new(0, 1.16, 1.95) },
	{ "SpineLeft", Vector3.new(0.12, 0.46, 0.14), Vector3.new(-0.48, 2.04, 0.26) },
	{ "SpineRight", Vector3.new(0.12, 0.46, 0.14), Vector3.new(0.48, 2.04, 0.26) },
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
	local custom = MonsterModels.clone("Crawler")
	if custom then
		custom.Name = "TheCrawler"
		custom:SetAttribute("MonsterType", "Crawler")
		return custom
	end

	local model = Instance.new("Model")
	model.Name = "TheCrawler"
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Crawler")
	model:SetAttribute("EyeHeight", Body.EYE_HEIGHT)

	local root = newPart(ROOT_NAME, Vector3.new(1, 1, 1), Vector3.new(0, 1.4, 0), model)
	root.Transparency = 1
	root.CastShadow = false
	root.PivotOffset = CFrame.new(0, -1.4, 0)
	model.PrimaryPart = root

	for _, definition in PARTS do
		local part = newPart(definition[1], definition[2], definition[3], model)
		if definition[1]:match("Eye") then
			part.Shape = Enum.PartType.Ball
			part.Color = Color3.fromRGB(193, 69, 49)
			part.Material = Enum.Material.Neon
		elseif
			definition[1]:match("Tail")
			or definition[1]:match("Shell")
			or definition[1] == "Carapace"
		then
			part.Color = Color3.fromRGB(43, 30, 32)
			part.Material = Enum.Material.Metal
		elseif definition[1]:match("Fang") or definition[1] == "TailStinger" then
			part.Color = Color3.fromRGB(127, 115, 93)
		elseif definition[1]:match("Spine") then
			part.Color = Color3.fromRGB(91, 48, 45)
			part.Material = Enum.Material.Metal
		end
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

function Body.eyeHeight(model: Model): number
	local height = model:GetAttribute("EyeHeight")
	return if type(height) == "number" and height > 0 then height else Body.EYE_HEIGHT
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
