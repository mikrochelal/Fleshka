--!strict
-- THE LISTENER's body: a tall, elongated figure with oversized ears - built from plain
-- parts, no external assets. Anchored, no collision/queries/touch.

local Body = {}

Body.EYE_HEIGHT = 5.8

local COLOR = Color3.fromRGB(18, 16, 22)
local ROOT_NAME = "Root"
local GLOW_NAME = "Glow"

-- name, size, centre offset from the feet
local PARTS: { { any } } = {
	{ "LegLeft", Vector3.new(0.4, 3.2, 0.4), Vector3.new(-0.35, 1.6, 0) },
	{ "LegRight", Vector3.new(0.4, 3.2, 0.4), Vector3.new(0.35, 1.6, 0) },
	{ "Torso", Vector3.new(1.4, 2.0, 0.6), Vector3.new(0, 4.2, 0) },
	{ "ArmLeft", Vector3.new(0.35, 3.4, 0.35), Vector3.new(-0.95, 3.6, 0) },
	{ "ArmRight", Vector3.new(0.35, 3.4, 0.35), Vector3.new(0.95, 3.6, 0) },
	{ "Head", Vector3.new(1.2, 1.4, 1.1), Vector3.new(0, 5.8, 0) },
	{ "EarLeft", Vector3.new(0.8, 1.6, 0.15), Vector3.new(-1.3, 6.2, 0.2) },
	{ "EarRight", Vector3.new(0.8, 1.6, 0.15), Vector3.new(1.3, 6.2, 0.2) },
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

-- Returns an unparented model whose pivot is at the figure's feet, facing -Z.
function Body.build(): Model
	local model = Instance.new("Model")
	model.Name = "TheListener"
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Listener")

	local root = newPart(ROOT_NAME, Vector3.new(1, 1, 1), Vector3.new(0, 0.5, 0), model)
	root.Transparency = 1
	root.CastShadow = false
	root.PivotOffset = CFrame.new(0, -0.5, 0)
	model.PrimaryPart = root

	for _, definition in PARTS do
		newPart(definition[1], definition[2], definition[3], model)
	end

	-- Faint blue-white glow at chest height - reacts to sound.
	local glow = Instance.new("PointLight")
	glow.Name = GLOW_NAME
	glow.Color = Color3.fromRGB(100, 180, 220)
	glow.Range = 10
	glow.Brightness = 0.5
	glow.Shadows = false
	glow.Parent = model:FindFirstChild("Torso")

	return model
end

-- 0 = solid, 1 = invisible.
function Body.setTransparency(model: Model, transparency: number)
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= ROOT_NAME then
			child.Transparency = transparency
		end
	end
	local torso = model:FindFirstChild("Torso")
	local glow = torso and torso:FindFirstChild(GLOW_NAME)
	if glow and glow:IsA("PointLight") then
		glow.Enabled = transparency < 0.5
	end
end

-- Pulse the glow brightness (called when hearing something).
function Body.pulseGlow(model: Model, intensity: number)
	local torso = model:FindFirstChild("Torso")
	local glow = torso and torso:FindFirstChild(GLOW_NAME)
	if glow and glow:IsA("PointLight") then
		glow.Brightness = math.clamp(0.5 + intensity, 0, 2)
		task.delay(0.3, function()
			if glow and glow.Parent then
				glow.Brightness = 0.5
			end
		end)
	end
end

return Body
