--!strict
-- Builds the runtime breaker panel's readable, self-lit faceplate and physical lever.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PowerConfig = require(ReplicatedStorage.Config.PowerConfig)

local BreakerArt = {}

local function makePart(
	parent: Model,
	anchor: BasePart,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = size
	part.CFrame = anchor.CFrame * CFrame.new(offset)
	part.Color = color
	part.Material = material or Enum.Material.Metal
	part.Parent = parent
	return part
end

local function addNameplate(face: BasePart, breakerName: string)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "BreakerIdentification"
	surface.Adornee = face
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(480, 640)
	surface.LightInfluence = 0
	surface.AlwaysOnTop = false
	surface.Parent = face

	local label = Instance.new("TextLabel")
	label.Name = "BreakerLabel"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(17, 22, 23)
	label.BackgroundTransparency = 0.08
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.Text = `{breakerName}\nEMERGENCY POWER`
	label.TextColor3 = Color3.fromRGB(255, 202, 112)
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextStrokeColor3 = Color3.fromRGB(35, 22, 8)
	label.TextStrokeTransparency = 0.45
	label.Parent = surface

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.08, 0)
	padding.PaddingRight = UDim.new(0.08, 0)
	padding.PaddingTop = UDim.new(0.08, 0)
	padding.PaddingBottom = UDim.new(0.08, 0)
	padding.Parent = label
end

local function addStatusDisplay(display: BasePart)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "BreakerStatus"
	surface.Adornee = display
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(480, 120)
	surface.LightInfluence = 0
	surface.AlwaysOnTop = false
	surface.Parent = display

	local label = Instance.new("TextLabel")
	label.Name = "StatusText"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(17, 22, 23)
	label.BackgroundTransparency = 0.05
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.Text = "OFF"
	label.TextColor3 = Color3.fromRGB(255, 202, 112)
	label.TextScaled = true
	label.TextWrapped = true
	label.Parent = surface
end

function BreakerArt.build(parent: Model, anchor: BasePart, id: number, name: string, size: Vector3)
	local front = -size.Z / 2 - 0.12
	local housingBackOffset = (size.Z - PowerConfig.BreakerHousingDepth) / 2
	makePart(
		parent,
		anchor,
		"PanelHousing",
		Vector3.new(2.85, 3.8, PowerConfig.BreakerHousingDepth),
		Vector3.new(0, 0, housingBackOffset),
		Color3.fromRGB(64, 72, 74)
	)

	local face = makePart(
		parent,
		anchor,
		"PanelFace",
		Vector3.new(2.58, 3.45, 0.1),
		Vector3.new(0, 0, front + 0.08),
		Color3.fromRGB(91, 101, 101)
	)
	addNameplate(face, name)

	makePart(
		parent,
		anchor,
		"WarningBar",
		Vector3.new(2.36, 0.16, 0.08),
		Vector3.new(0, 1.48, front),
		Color3.fromRGB(255, 174, 64),
		Enum.Material.Neon
	)
	local display = makePart(
		parent,
		anchor,
		"StatusDisplay",
		Vector3.new(1.65, 0.38, 0.08),
		Vector3.new(0, 0.96, front),
		Color3.fromRGB(177, 53, 44),
		Enum.Material.Neon
	)
	addStatusDisplay(display)

	local pivot = makePart(
		parent,
		anchor,
		"LeverPivot",
		Vector3.new(0.3, 0.3, 0.3),
		Vector3.new(0, 0.03, front - 0.06),
		Color3.fromRGB(198, 169, 112),
		Enum.Material.Metal
	)
	pivot.Shape = Enum.PartType.Ball
	makePart(
		parent,
		anchor,
		"SwitchHandle",
		Vector3.new(0.24, 0.98, 0.2),
		Vector3.new(0, 0.42, front - 0.11),
		Color3.fromRGB(142, 151, 148)
	)
	makePart(
		parent,
		anchor,
		"Grip",
		Vector3.new(0.68, 0.22, 0.24),
		Vector3.new(0, 0.89, front - 0.11),
		Color3.fromRGB(220, 111, 58),
		Enum.Material.Metal
	)

	for index = 1, 3 do
		local light = makePart(
			parent,
			anchor,
			"FuseLight_" .. index,
			Vector3.new(0.19, 0.19, 0.1),
			Vector3.new(-0.74 + (index - 1) * 0.74, -1.38, front),
			Color3.fromRGB(210, 72, 48),
			Enum.Material.Neon
		)
		light.Shape = Enum.PartType.Ball
		if index == 2 then
			local locator = Instance.new("PointLight")
			locator.Name = "BreakerLocatorLight"
			locator.Color = light.Color
			locator.Range = PowerConfig.BreakerLocatorRange
			locator.Brightness = PowerConfig.BreakerLocatorBrightness
			locator.Shadows = false
			locator.Parent = light
		end
	end

	parent:SetAttribute("PanelId", id)
end

function BreakerArt.setStatus(anchor: BasePart, text: string, color: Color3)
	local model = anchor:FindFirstAncestorWhichIsA("Model")
	local art = model and model:FindFirstChild("TLS_ArtPreview")
	local display = art and art:FindFirstChild("StatusDisplay", true)
	local surface = display and display:FindFirstChild("BreakerStatus")
	local label = surface and surface:FindFirstChild("StatusText")
	if label and label:IsA("TextLabel") then
		label.Text = text
		label.TextColor3 = color
	end
end

return BreakerArt
