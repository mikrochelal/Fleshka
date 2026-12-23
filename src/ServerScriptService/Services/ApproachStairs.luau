--!strict
-- All surfaces use the old floor's local frame. The stair has a single walkable
-- slope, separate non-colliding steps and a full enclosure below the rooms.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Config.ApproachConfig)
local Plan = require(RS.Shared.ApproachPlan)
local Stairs = {}
local v, cf = Vector3.new, CFrame.new
local function rgb(q: { number }): Color3
	return Color3.fromRGB(q[1], q[2], q[3])
end
local steel, upper, lower, line, deck, lamp, brass =
	rgb(C.Conduit),
	rgb(C.Primary),
	rgb(C.Base),
	rgb(C.Line),
	rgb(C.Deck),
	rgb(C.Warm),
	rgb(C.Wayfinding)

local function label(part: Part, normal: Enum.NormalId, text: string)
	local face = Instance.new("SurfaceGui")
	face.Face = normal
	face.CanvasSize = Vector2.new(600, 110)
	face.LightInfluence = 0.25
	face.MaxDistance = 58
	face.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.RobotoMono
	t.TextColor3 = lamp
	t.TextScaled = true
	t.Text = text
	t.Parent = face
end

function Stairs.build(home: Instance, base: CFrame)
	local p = Plan.make(C)
	local w, h, z = C.Width, C.Drop, C.Side
	local half = C.RoomWidth / 2
	local depth = C.RoomDepth / 2
	local function part(
		name: string,
		offset: CFrame,
		size: Vector3,
		color: Color3,
		solid: boolean?,
		material: Enum.Material?
	): Part
		local a = Instance.new("Part")
		a.Name = name
		a.Anchored = true
		a.Size = size
		a.CFrame = base * offset
		a.Material = material or Enum.Material.Metal
		a.Color = color
		a.CanCollide = solid == true
		a.CanQuery = solid == true
		a.CanTouch = false
		a.CastShadow = solid == true
		a.Parent = home
		return a
	end
	local function light(at: CFrame, range: number, power: number)
		local panel = part("ServiceLight", at, v(0.25, 0.22, 2.4), lamp, false, Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Brightness = power
		l.Range = range
		l.Color = lamp
		l.Parent = panel
	end
	-- Replace only the walking surface around the stair well, for this run.
	local function floor(x0: number, x1: number, z0: number, z1: number)
		part(
			"Apron",
			cf((x0 + x1) / 2, -0.5, (z0 + z1) / 2),
			v(x1 - x0, 1, z1 - z0),
			deck,
			true,
			Enum.Material.Concrete
		)
	end
	floor(-half, half, -depth, p.north)
	floor(-half, half, p.south, depth)
	floor(C.Top, half, p.north, p.south)
	local throat = (p.start + p.portal) / 2
	part(
		"Threshold",
		cf(throat - 0.18, -h - 0.25, z),
		v(C.Foot + 0.38, 0.5, w),
		deck,
		true,
		Enum.Material.Concrete
	)
	local run = cf(p.center, -h / 2, z) * CFrame.Angles(0, 0, p.angle)
	local ramp = part("Ramp", run * cf(0, -0.2, 0), v(p.length, 0.4, w), deck, true)
	ramp.Transparency = 1
	for i = 1, C.Steps do
		local x = p.start + (i - 0.5) * p.tread
		local y = -h + (i - 0.5) * p.rise
		part(
			"Tread",
			cf(x, y - p.rise / 2, z),
			v(p.tread + 0.01, p.rise + 0.01, w),
			if i % 2 == 0 then steel else deck,
			false,
			Enum.Material.DiamondPlate
		)
		part(
			"Edge",
			cf(x - p.tread / 2 + 0.047, y + 0.012, z),
			v(0.09, 0.02, w - 0.04),
			if i == 1 or i == C.Steps then brass else line
		)
	end
	local length = C.Top - p.portal
	local mid = (C.Top + p.portal) / 2
	for _, side in { -1, 1 } do
		local edge = z + side * (w / 2 + 0.1)
		part(
			"StairWall",
			cf(mid, -h / 2, edge),
			v(length, h, 0.2),
			upper,
			true,
			Enum.Material.Concrete
		)
		part("Enamel", run * cf(0, 1.35, side * (w / 2 - 0.025)), v(p.length, 3, 0.05), lower)
		part("GrabRail", run * cf(0, 2.32, side * (w / 2 - 0.18)), v(p.length, 0.11, 0.12), line)
		local sideWidth = (8 - w) / 2
		part(
			"Reveal",
			cf(p.portal, -h + 5, z + side * (w + sideWidth) / 2),
			v(0.5, 10, sideWidth),
			upper,
			true,
			Enum.Material.Concrete
		)
	end
	part(
		"Header",
		cf(p.portal, -h + C.Clearance + (h - C.Clearance) / 2, z),
		v(0.5, h - C.Clearance, w + 0.4),
		upper,
		true,
		Enum.Material.Concrete
	)
	part("EndCap", cf(C.Top + 0.1, -h / 2, z), v(0.2, h - 2, w), upper, true)
	local roof = (-half - p.portal)
	part("Roof", cf(p.portal + roof / 2, -1.12, z), v(roof, 0.24, w + 0.4), line, true)
	-- Low solid curb and two rails leave the door and all four spawn slots clear.
	local guard = p.hole - 1.6
	local x = -half + guard / 2
	part("Guard", cf(x, 1.48, p.south + 0.07), v(guard, 2.96, 0.14), lower, true)
	part("Rail", cf(x, 3.01, p.south + 0.07), v(guard, 0.09, 0.18), brass)
	part("TopEdge", cf(C.Top + 0.1, 0.015, z), v(0.18, 0.03, w), brass)
	local entrance = part("GateSign", cf(p.portal - 0.29, -h + 8.45, z), v(0.12, 1.1, 6), line)
	label(entrance, Enum.NormalId.Left, "A  /  LOBBY    ↑")
	local north = part("LandingSign", cf(half - 1.14, 4.9, z), v(0.12, 1, 4.5), line)
	label(north, Enum.NormalId.Left, "A  /  09    →")
	light(cf(p.portal - 0.43, -h + 7.82, z), 14, C.StairLights[1])
	light(cf(-half - 0.7, -1.64, z), 16, C.StairLights[2])
	light(cf(C.Top + 1.6, 7.88, z), 13, C.StairLights[3])
end

-- Physical wayfinding lies flush with the film floor and turns into the open branch.
function Stairs.route(home: Instance, base: CFrame)
	local p = Plan.make(C)
	local function strip(at: CFrame, size: Vector3)
		local a = Instance.new("Part")
		a.Anchored = true
		a.Name = "Guide"
		a.Material = Enum.Material.SmoothPlastic
		a.Color = brass
		a.CanCollide = false
		a.CanTouch = false
		a.CanQuery = false
		a.CastShadow = false
		a.Size = size
		a.CFrame = base * at
		a.Parent = home
	end
	local x = p.portal - 14.9
	strip(cf(x, -C.Drop + 0.019, C.Side + 15.2), v(0.16, 0.025, 30.4))
	strip(cf(x + 7.4, -C.Drop + 0.019, C.Side), v(14.8, 0.025, 0.16))
	for _, d in { 1.8, 3.1 } do
		for _, sign in { -1, 1 } do
			strip(
				cf(x + d, -C.Drop + 0.032, C.Side + sign * 0.43) * CFrame.Angles(0, sign * 0.65, 0),
				v(1.48, 0.025, 0.14)
			)
		end
	end
end
return Stairs
