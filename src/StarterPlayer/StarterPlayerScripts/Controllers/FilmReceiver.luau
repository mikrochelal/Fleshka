--!strict
-- The close shot needs a readable scale around the existing animated lamp.
local Receiver = {}
local dark = Color3.fromRGB(25, 34, 35)
local steel = Color3.fromRGB(137, 141, 127)
local ivory = Color3.fromRGB(194, 199, 164)
local glow = Color3.fromRGB(109, 158, 137)
local brass = Color3.fromRGB(176, 126, 69)

function Receiver.detail(root: Instance, face: BasePart)
	if root:FindFirstChild("ReceiverTrim") then
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = "ReceiverTrim"
	local function make(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: Color3,
		lit: boolean?,
		round: boolean?,
		angle: number?
	)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Name = name
		part.Color = color
		part.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
		part.Size = if round then Vector3.new(d, h, w) else Vector3.new(w, h, d)
		if round then
			part.Shape = Enum.PartType.Cylinder
		end
		local pos = face.CFrame * CFrame.new(x, y, face.Size.Z * 0.5 + z)
		part.CFrame = pos * CFrame.Angles(0, if round then math.pi / 2 else 0, angle or 0)
		part.Parent = holder
	end
	make("Enclosure", 0, 0, -0.224, 1.94, 1.03, 0.39, dark)
	make("FrequencyBand", 0.30, 0.16, 0.017, 1.05, 0.311, 0.033, dark)
	make("LuminousScale", 0.30, 0.121, 0.043, 0.955, 0.014, 0.014, glow, true)
	for i = 0, 20 do
		local h = if i % 5 == 0 then 0.105 else 0.044
		make("MHz", -0.156 + i * 0.046, 0.14 + h / 2, 0.045, 0.009, h, 0.012, ivory, true)
	end
	make("Needle", 0.376, 0.168, 0.061, 0.013, 0.234, 0.014, Color3.fromRGB(219, 105, 44), true)
	make("IndicatorRim", -0.35, 0.15, 0.02, 0.217, 0.217, 0.055, brass, false, true)
	make("IndicatorSeat", -0.35, 0.15, 0.055, 0.18, 0.18, 0.031, dark, false, true)
	for i = -4, 4 do
		make("Grille", -0.65, i * 0.068, 0.018, 0.256 - 0.004 * i ^ 2, 0.031, 0.033, dark)
	end
	for _, x in { -0.32, 0.603 } do
		make("Bezel", x, -0.21, 0.025, 0.31, 0.31, 0.041, steel, false, true)
		make("Knob", x, -0.21, 0.096, 0.258, 0.258, 0.125, dark, false, true)
		make("Index", x - 0.031, -0.155, 0.162, 0.016, 0.081, 0.013, ivory, true, false, 0.46)
	end
	for i = 0, 4 do
		make(
			"Key",
			-0.056 + i * 0.101,
			-0.22,
			0.058,
			0.086,
			0.146,
			0.11,
			if i == 0 then brass else steel
		)
	end
	for _, x in { -0.853, 0.853 } do
		for _, y in { -0.4, 0.4 } do
			make("Screw", x, y, 0.013, 0.048, 0.048, 0.024, steel, false, true)
		end
	end
	holder.Parent = root
end
return Receiver
