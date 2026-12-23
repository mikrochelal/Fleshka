--!strict
-- THE COPY's body: a temporary placeholder built from plain parts - a tall, thin, almost
-- black figure. No external assets. Every part is anchored and has no collision, queries or
-- touch events: the server moves the whole model directly, and it can never block a
-- player, a raycast or an interaction.

local Body = {}
local MonsterModels = require(script.Parent.Parent.MonsterModels)

-- Height of the eyes above the feet, for sight checks.
Body.EYE_HEIGHT = 6.4

local COLOR = Color3.fromRGB(12, 12, 14)
local ROOT_NAME = "Root"
local GLOW_NAME = "Glow"

-- name, size, centre offset from the feet
local PARTS: { { any } } = {
	{ "LegLeft", Vector3.new(0.6, 3.4, 0.6), Vector3.new(-0.45, 1.7, 0) },
	{ "LegRight", Vector3.new(0.6, 3.4, 0.6), Vector3.new(0.45, 1.7, 0) },
	{ "Torso", Vector3.new(1.7, 2.3, 0.8), Vector3.new(0, 4.55, 0) },
	{ "ArmLeft", Vector3.new(0.45, 3.6, 0.45), Vector3.new(-1.15, 3.9, 0) },
	{ "ArmRight", Vector3.new(0.45, 3.6, 0.45), Vector3.new(1.15, 3.9, 0) },
	{ "Head", Vector3.new(1, 1.3, 1), Vector3.new(0, 6.4, 0) },
	{ "BrokenShoulderLeft", Vector3.new(0.92, 0.48, 0.9), Vector3.new(-0.88, 5.38, 0.02) },
	{ "BrokenShoulderRight", Vector3.new(0.58, 0.68, 0.84), Vector3.new(0.9, 5.32, 0) },
	{ "ChestShell", Vector3.new(1.15, 1.48, 0.12), Vector3.new(0, 4.5, -0.44) },
	{ "FacePlate", Vector3.new(0.76, 0.54, 0.1), Vector3.new(0, 6.42, -0.54) },
	{ "EyeLeft", Vector3.new(0.1, 0.07, 0.04), Vector3.new(-0.19, 6.47, -0.61) },
	{ "EyeRight", Vector3.new(0.1, 0.07, 0.04), Vector3.new(0.19, 6.47, -0.61) },
	{ "RibLeft", Vector3.new(0.4, 0.08, 0.12), Vector3.new(-0.28, 4.02, -0.48) },
	{ "RibRight", Vector3.new(0.4, 0.08, 0.12), Vector3.new(0.28, 4.02, -0.48) },
	{ "SignalScar", Vector3.new(0.07, 0.48, 0.04), Vector3.new(0.04, 4.55, -0.55) },
	{ "FingerLeft", Vector3.new(0.13, 0.72, 0.15), Vector3.new(-1.28, 1.85, -0.08) },
	{ "FingerRight", Vector3.new(0.13, 0.72, 0.15), Vector3.new(1.28, 1.85, -0.08) },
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
	local custom = if script:GetAttribute("UseImportedModel") == true
		then MonsterModels.clone("Copy")
		else nil
	if custom then
		custom.Name = "TheCopy"
		custom:SetAttribute("MonsterType", "Copy")
		return custom
	end

	local model = Instance.new("Model")
	model.Name = "TheCopy"
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Copy")
	model:SetAttribute("EyeHeight", Body.EYE_HEIGHT)

	local root = newPart(ROOT_NAME, Vector3.new(1, 1, 1), Vector3.new(0, 0.5, 0), model)
	root.Transparency = 1
	root.CastShadow = false
	root.PivotOffset = CFrame.new(0, -0.5, 0)
	model.PrimaryPart = root

	for _, definition in PARTS do
		local part = newPart(definition[1], definition[2], definition[3], model)
		if definition[1] == "EyeLeft" or definition[1] == "EyeRight" then
			part.Color = Color3.fromRGB(105, 174, 186)
			part.Material = Enum.Material.Neon
		elseif definition[1] == "SignalScar" then
			part.Color = Color3.fromRGB(38, 84, 92)
			part.Material = Enum.Material.Neon
		elseif definition[1]:match("Shoulder") or definition[1] == "ChestShell" then
			part.Color = Color3.fromRGB(22, 27, 31)
			part.Material = Enum.Material.Metal
		elseif definition[1] == "RibLeft" or definition[1] == "RibRight" then
			part.Color = Color3.fromRGB(61, 66, 68)
		end
	end

	-- An almost black figure is invisible in an unlit room. A faint cold glow at chest
	-- height lights the floor and walls around it, so its outline reads against them.
	local glow = Instance.new("PointLight")
	glow.Name = GLOW_NAME
	glow.Color = Color3.fromRGB(120, 140, 150)
	glow.Range = 11
	glow.Brightness = 0.7
	glow.Shadows = false
	glow.Parent = model:FindFirstChild("Torso")
	require(script.Parent.Parent.CopyFrame).mount(model)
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
	local torso = model:FindFirstChild("Torso")
	local glow = torso and torso:FindFirstChild(GLOW_NAME)
	if glow and glow:IsA("PointLight") then
		glow.Enabled = transparency < 0.5
	end
end

return Body
