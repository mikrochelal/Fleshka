--!strict
-- The legacy yard was built directly on top of unrelated terrain. Move the
-- surface stage and its paired cabin together before the timeline caches pivots.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Config.ApproachConfig)
local World = require(script.Parent.WorldService)
local Exterior = {}
local cf, v, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local snow = Enum.Material.Snow
local steel = Enum.Material.Metal
local function dress(home: Model, origin: CFrame)
	local function part(
		name: string,
		rel: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CastShadow = solid == true
		p.CanTouch = false
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.Name = name
		p.CFrame = origin * rel
		p.Size = size
		p.Material = mat
		p.Color = color
		p.Parent = home
		return p
	end
	local function lamp(at: Vector3, tint: Color3, intensity: number, range: number)
		local holder = part("Pool", cf(at), v(0.1, 0.1, 0.1), tint, steel)
		holder.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color = tint
		light.Range = range
		light.Brightness = intensity
		light.Parent = holder
	end
	part(
		"Snowfield",
		cf(0, -1.03, -36),
		v(700, 2, 700),
		rgb(table.unpack(C.Exterior.Snow)),
		snow,
		true
	)
	local cold = rgb(173, 190, 207)
	local dark = rgb(60, 73, 81)
	local warm = rgb(255, 201, 133)
	for _, side in { -1, 1 } do
		part("Track", cf(3 + side * 2.65, 0.064, -50), v(0.6, 0.017, 65), rgb(142, 153, 162), snow)
		for i = 0, 3 do
			local rel = cf(3 + side * 5.2, -0.41, -24 - i * 15.3)
			part(
				"Snowbank",
				rel * CFrame.Angles(0, 0.025 * side, -0.19 * side),
				v(2.5, 1.63, 15.8),
				cold,
				snow
			)
		end
		for i = 1, 3 do
			local x = side * (78 + i * 17)
			local z = -160 + i * 62
			-- Layered ridgelines beyond the fence hide the edge of the exterior.
			local rotation = CFrame.Angles(0, 0.25 * side, side * 0.21)
			part(
				"Slope",
				cf(x, 5, z) * rotation,
				v(65, 29, 106),
				rgb(99, 114, 130),
				Enum.Material.Slate
			)
			part("Snowcap", cf(x - side * 3, 19, z) * rotation, v(65, 2, 106), cold, snow)
		end
	end
	for i = -2, 2 do
		local angle = 0.22 * math.sin(2.4 * i + 1)
		local rel = cf(i * 55, -5 + 4 * math.cos(3 * i), 120 - 9 * i) * CFrame.Angles(0, 0, angle)
		part("Ridge", rel, v(80, 55 + 8 * i, 72), rgb(111, 124, 138), Enum.Material.Slate)
		part("Snowcap", rel * cf(0, 28 + i * 4, 0), v(80, 2.4, 72), cold, snow)
	end
	for _, z in { -35, -66 } do
		part("Pole", cf(-6, 7.5, z), v(0.28, 15, 0.28), dark, steel)
		part("Arm", cf(-4.6, 14.7, z), v(3, 0.18, 0.2), dark, steel)
		part("Housing", cf(-3.1, 14.56, z), v(1.7, 0.32, 0.85), dark, steel)
		part("Bulb", cf(-3.1, 14.37, z), v(1.44, 0.09, 0.71), warm, Enum.Material.Neon)
		lamp(v(-3.1, 13.8, z), warm, C.Exterior.Street, 24)
	end
	lamp(v(5.5, 9, -21), warm, C.Exterior.Entry, 25)
	lamp(v(18.6, 7.3, -86), rgb(195, 218, 250), C.Exterior.Gate, 22)
	lamp(v(-6, 16, -24), rgb(194, 216, 239), C.Exterior.Sky, 32)
	lamp(v(2, 7, -6), warm, C.Exterior.Vehicle, 16)
end

function Exterior.prepare(state: Instance)
	local root = World.runtimeFolder()
	if root:FindFirstChild("WinterYard") then
		return
	end
	local collider = World.getTagged("TLS_SurfaceDoorCollider")[1]
	local site = collider and collider.Parent
	if not site or not site:IsA("Model") then
		return
	end
	local track = site:FindFirstChild("PlowedTrack")
	if not track or not track:IsA("BasePart") then
		return
	end
	for _, panel in World.getTagged("TLS_SurfaceDoorPanel") do
		local cabin = panel.Parent
		if cabin and cabin:IsA("Model") and cabin ~= site and cabin.Parent == site.Parent then
			local delta = v(0, C.SurfaceLift, 0)
			local yard = Instance.new("Model")
			yard.Name = "WinterYard"
			yard.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			dress(yard, cf(track.Position + delta - v(3, 0.03, -50)))
			yard.Parent = root
			site:PivotTo(site:GetPivot() + delta)
			cabin:PivotTo(cabin:GetPivot() + delta)
			state:SetAttribute("SurfaceOffset", delta)
			print("[TLS:Approach] Winter yard and departure cabin aligned")
			return
		end
	end
end
return Exterior
