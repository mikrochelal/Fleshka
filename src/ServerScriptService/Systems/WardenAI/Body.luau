--!strict
-- THE WARDEN's body: a heavy, armored figure with a distinct helm - built from plain
-- parts, no external assets. Anchored, no collision/queries/touch.

local ServerStorage = game:GetService("ServerStorage")

local Body = {}
local MonsterModels = require(script.Parent.Parent.MonsterModels)

Body.EYE_HEIGHT = 6.8

local COLOR = Color3.fromRGB(14, 14, 16)
local ROOT_NAME = "Root"
local GLOW_NAME = "Glow"

-- name, size, centre offset from the feet
local PARTS: { { any } } = {
	{ "LegLeft", Vector3.new(0.8, 3.6, 0.8), Vector3.new(-0.5, 1.8, 0) },
	{ "LegRight", Vector3.new(0.8, 3.6, 0.8), Vector3.new(0.5, 1.8, 0) },
	{ "Torso", Vector3.new(2.2, 2.6, 1.2), Vector3.new(0, 5.1, 0) },
	{ "ArmLeft", Vector3.new(0.55, 3.8, 0.55), Vector3.new(-1.5, 4.5, 0) },
	{ "ArmRight", Vector3.new(0.55, 3.8, 0.55), Vector3.new(1.5, 4.5, 0) },
	{ "Head", Vector3.new(1.3, 1.5, 1.2), Vector3.new(0, 6.8, 0) },
	{ "Helm", Vector3.new(1.6, 1.2, 1.5), Vector3.new(0, 7.2, 0.1) },
	{ "Pauldrons", Vector3.new(3.0, 0.6, 1.4), Vector3.new(0, 6.2, 0) },
	{ "Plate1", Vector3.new(1.8, 0.4, 1.0), Vector3.new(0, 3.8, 0) },
	{ "Plate2", Vector3.new(1.6, 0.4, 0.9), Vector3.new(0, 3.2, 0) },
	{ "Plate3", Vector3.new(1.4, 0.4, 0.8), Vector3.new(0, 2.6, 0) },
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
	part.Material = Enum.Material.Metal
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildFromArtTemplate(): Model?
	local assets = ServerStorage:FindFirstChild("TLS_ArtAssets")
	local template = assets and assets:FindFirstChild("WardenRigTemplate")
	if not template or not template:IsA("Model") then
		return nil
	end

	local model = template:Clone()
	local root = model:FindFirstChild(ROOT_NAME)
	if not root or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end

	model.Name = "TheWarden"
	model.PrimaryPart = root
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Warden")
	model:SetAttribute("ArtSource", "StudioRigTemplate")
	if type(model:GetAttribute("EyeHeight")) ~= "number" then
		model:SetAttribute("EyeHeight", Body.EYE_HEIGHT)
	end
	return model
end

-- Returns an unparented model whose pivot is at the figure's feet, facing -Z.
function Body.build(): Model
	local custom = MonsterModels.clone("Warden")
	if custom then
		custom.Name = "TheWarden"
		custom:SetAttribute("MonsterType", "Warden")
		return custom
	end

	local artModel = buildFromArtTemplate()
	if artModel then
		return artModel
	end

	local model = Instance.new("Model")
	model.Name = "TheWarden"
	model:SetAttribute("Placeholder", true)
	model:SetAttribute("MonsterType", "Warden")
	model:SetAttribute("ArtSource", "CodeFallback")
	model:SetAttribute("EyeHeight", Body.EYE_HEIGHT)

	local root = newPart(ROOT_NAME, Vector3.new(1, 1, 1), Vector3.new(0, 0.5, 0), model)
	root.Transparency = 1
	root.CastShadow = false
	root.PivotOffset = CFrame.new(0, -0.5, 0)
	model.PrimaryPart = root

	for _, definition in PARTS do
		local part = newPart(definition[1], definition[2], definition[3], model)
		if
			definition[1]:sub(1, 5) == "Plate"
			or definition[1] == "Helm"
			or definition[1] == "Pauldrons"
		then
			part.Material = Enum.Material.Metal
			part.Reflectance = 0.15
		end
	end

	-- Deep red glow in the helm's "eyes".
	local glow = Instance.new("PointLight")
	glow.Name = GLOW_NAME
	glow.Color = Color3.fromRGB(200, 40, 40)
	glow.Range = 12
	glow.Brightness = 0.6
	glow.Shadows = false
	glow.Parent = model:FindFirstChild("Helm")

	return model
end

function Body.eyeHeight(model: Model): number
	local height = model:GetAttribute("EyeHeight")
	return if type(height) == "number" and height > 0 then height else Body.EYE_HEIGHT
end

-- 0 = solid, 1 = invisible.
function Body.setTransparency(model: Model, transparency: number)
	for _, child in model:GetDescendants() do
		if
			child:IsA("BasePart")
			and child.Name ~= ROOT_NAME
			and not child:GetAttribute("TLS_RigBone")
		then
			child.Transparency = transparency
			if
				child.Name == "Helm"
				or child.Name == "Pauldrons"
				or child.Name:sub(1, 5) == "Plate"
			then
				child.Reflectance = (1 - transparency) * 0.15
			end
		elseif child:IsA("SurfaceGui") then
			child.Enabled = transparency < 0.5
		elseif child:IsA("PointLight") then
			child.Enabled = transparency < 0.5
		end
	end
end

-- Pulse the glow (called when detecting intruder).
function Body.pulseGlow(model: Model, intensity: number)
	local glow = model:FindFirstChild(GLOW_NAME, true)
	if glow and glow:IsA("PointLight") then
		glow.Brightness = math.clamp(0.6 + intensity, 0, 2)
		task.delay(0.4, function()
			if glow and glow.Parent then
				glow.Brightness = 0.6
			end
		end)
	end
end

return Body
