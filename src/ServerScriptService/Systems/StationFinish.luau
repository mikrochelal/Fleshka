--!strict
-- The elevator landing is the material reference for all fourteen departments.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Config.ApproachConfig)
local Theme = require(RS.Config.ThemeConfig)
local Finish = {}
local v, cf = Vector3.new, CFrame.new
local function rgb(q: { number }): Color3
	return Color3.fromRGB(q[1], q[2], q[3])
end
local high, low, line, deck, lamp, brass =
	rgb(C.Primary), rgb(C.Base), rgb(C.Line), rgb(C.Deck), rgb(C.Warm), rgb(C.Wayfinding)
local metal, concrete = Enum.Material.Metal, Enum.Material.Concrete
local function detail(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = material or metal
	p.Size = size
	p.Color = color
	p.CFrame = frame
	p.Parent = parent
	return p
end
local function walls(parent: Instance, room: Instance, base: CFrame, zone: BasePart, accent: Color3)
	local shell = room:FindFirstChild("Walls")
	if not shell then
		return
	end
	for _, w in shell:GetChildren() do
		if not w:IsA("BasePart") then
			continue
		end
		w.MaterialVariant = ""
		w.Material = concrete
		w.Color = high:Lerp(accent, 0.055)
		w.Reflectance = 0
		local sign = w:FindFirstChild("Sign")
		if sign and sign:IsA("SurfaceGui") then
			sign.LightInfluence = 0.28
			sign.MaxDistance = 60
			local label = sign:FindFirstChildOfClass("TextLabel")
			if label then
				-- Retain the sector code and emergency color while separating the type from light walls.
				label.BackgroundColor3 = rgb(C.SignBoard)
				label.BackgroundTransparency = 0.06
				label.TextColor3 = label.TextColor3:Lerp(rgb(C.SignInk), 0.42)
				label.TextTransparency = 0
			end
		end
		local d = w.Size
		local span = math.max(d.X, d.Z)
		if d.Y < zone.Size.Y - 0.1 or span < 0.7 then
			continue
		end
		local alongX = d.X > d.Z
		local rel = base:PointToObjectSpace(w.Position)
		local inward = if alongX then v(0, 0, -math.sign(rel.Z)) else v(-math.sign(rel.X), 0, 0)
		local anchor = base * cf(v(rel.X, 0, rel.Z) + inward * (math.min(d.X, d.Z) / 2))
		local function layer(name: string, y: number, height: number, depth: number, color: Color3)
			local length = span - 0.025
			local size = if alongX then v(length, height, depth) else v(depth, height, length)
			detail(
				parent,
				name,
				anchor * cf(inward * depth / 2 + v(0, y, 0)),
				size,
				color,
				concrete
			)
		end
		layer("LowerEnamel", 1.75, 3.5, 0.035, low:Lerp(accent, 0.16))
		layer("Divider", 3.5, 0.12, 0.06, line:Lerp(accent, 0.07))
	end
end
local function services(parent: Instance, base: CFrame, size: Vector3, accent: Color3)
	local long = math.max(size.X, size.Z)
	local width = math.min(size.X, size.Z)
	if long < 13 or width < 9 then
		return
	end
	local frame = base * CFrame.Angles(0, if size.X > size.Z then math.pi / 2 else 0, 0)
	local length = long - 2.6
	local side = math.min(width * 0.32, width / 2 - 2)
	local top = size.Y - 0.72
	-- A single run and a few thin hangers replace per-tile dressing.
	local pipe = detail(
		parent,
		"Insulated",
		frame * cf(-side, top, 0) * CFrame.Angles(0, math.pi / 2, 0),
		v(length, 0.57, 0.57),
		high:Lerp(line, 0.24),
		Enum.Material.Fabric
	)
	pipe.Shape = Enum.PartType.Cylinder
	if long >= 22 then
		detail(parent, "CableTray", frame * cf(side, top, 0), v(0.82, 0.17, length), rgb(C.Conduit))
		detail(parent, "Harness", frame * cf(side, top + 0.19, 0), v(0.49, 0.23, length), line)
		local count = math.clamp(math.floor(long / 12), 2, 8)
		for i = 1, count do
			local along = length * ((i - 0.5) / count - 0.5)
			detail(parent, "Hanger", frame * cf(-side, top - 0.32, along), v(0.87, 0.1, 0.13), line)
		end
	end
	if width <= 18 or long >= width * 1.6 then
		detail(
			parent,
			"WalkLine",
			frame * cf(-side, 0.013, 0),
			v(0.14, 0.023, length - 1),
			brass:Lerp(accent, 0.22),
			Enum.Material.SmoothPlastic
		)
		detail(
			parent,
			"Grate",
			frame * cf(0, 0.015, -length * 0.26),
			v(1.55, 0.025, 1.55),
			line,
			Enum.Material.DiamondPlate
		)
	end
end
local function fixtures(parent: Instance, room: Instance, zone: BasePart, accent: Color3)
	local lights = room:FindFirstChild("Lights")
	if not lights then
		return
	end
	for _, p in lights:GetChildren() do
		if not p:IsA("BasePart") or not p:HasTag("TLS_Light") then
			continue
		end
		local l = p:FindFirstChildWhichIsA("Light")
		if not l or not l:IsA("PointLight") then
			continue
		end
		local backup = p:GetAttribute("Circuit") == "Emergency"
		l.Color = if backup then Color3.fromRGB(255, 191, 138) else lamp:Lerp(accent, 0.2)
		l.Brightness = math.clamp(1.48 + 0.072 * (zone.Size.Y - 10), 1.46, 2.1)
		l.Range = math.clamp(zone.Size.Y + math.min(zone.Size.X, zone.Size.Z) * 0.46, 20, 34)
		if room.Name:sub(1, 1) == "A" and not backup then
			l.Brightness *= C.EntranceLightScale
			l.Range *= C.EntranceRangeScale
		end
		l.Shadows = false
		p:SetAttribute("FixtureTint", l.Color)
		if l.Enabled then
			p.Color = l.Color
		end
		local size = p.Size
		local horizontal = size.X > size.Z
		local d = math.max(size.X, size.Z)
		local w = math.min(size.X, size.Z)
		local f = p.CFrame * CFrame.Angles(0, if horizontal then 0 else math.pi / 2, 0)
		for _, sign in { -1, 1 } do
			detail(
				parent,
				"LampCage",
				f * cf(0, -0.05, sign * (w / 2 + 0.06)),
				v(d + 0.26, size.Y + 0.18, 0.12),
				line
			)
			detail(
				parent,
				"Strap",
				f * cf(sign * d * 0.31, -size.Y / 2 - 0.045, 0),
				v(0.07, 0.07, w + 0.22),
				line
			)
		end
	end
end
function Finish.dress(
	parent: Instance,
	room: Instance,
	zone: BasePart,
	floor: BasePart,
	base: CFrame
)
	local key = room.Name:sub(1, 1)
	local accent = Theme.Sectors[key] or low
	if Theme.Sectors[key] then
		zone:SetAttribute("LightingArea", key)
	end
	floor.Color = deck:Lerp(accent, 0.055)
	floor.Reflectance = 0
	if floor.Material ~= Enum.Material.DiamondPlate then
		floor.MaterialVariant = ""
		floor.Material = concrete
	end
	local ceiling = room:FindFirstChild("Ceiling")
	if ceiling and ceiling:IsA("BasePart") then
		ceiling.Color = rgb(C.Ceiling)
		ceiling.MaterialVariant = ""
		ceiling.Material = concrete
		ceiling.Reflectance = 0
	end
	walls(parent, room, base, zone, accent)
	fixtures(parent, room, zone, accent)
	if room.Name ~= "A_Elevator" and room.Name ~= "A_Lobby" then
		services(parent, base, zone.Size, accent)
	end
end
return Finish
