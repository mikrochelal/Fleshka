--!strict
-- Private, bounded 3D sets for distant scenery. No edits to the live station.
local Players = game:GetService("Players")
local T = require(game:GetService("ReplicatedStorage").Config.ThemeConfig)
local Stage = {}
local v = Vector3.new
local cf = CFrame.new
function Stage.build(parent: ScreenGui, id: string, slot: number): any
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BorderSizePixel = 0
	view.BackgroundColor3 = T.Ink
	view.Ambient = Color3.fromRGB(90, 115, 126)
	view.LightColor = T.Letter
	view.LightDirection = v(-0.5, -1, -0.38)
	local world = Instance.new("WorldModel")
	world.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 53
	camera.Parent = view
	view.CurrentCamera = camera
	local function block(size: Vector3, pos: Vector3, color: Color3, lit: boolean?): Part
		local p = Instance.new("Part")
		p.Size = size
		p.Anchored = true
		p.CFrame = cf(pos)
		p.Color = color
		p.CastShadow = false
		p.CanCollide = false
		p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
		p.Parent = world
		return p
	end
	local exterior = id == "Echo"
	local faces: { BasePart } = {}
	local party = Players:GetPlayers()
	table.sort(party, function(a, b)
		return a.UserId < b.UserId
	end)
	for i, p in party do
		local char = p.Character
		if not char or p:GetAttribute("TLS_Dead") then
			continue
		end
		local h = char:FindFirstChild("HumanoidRootPart")
		if not h or not h:IsA("BasePart") then
			continue
		end
		local stand = cf((i - (#party + 1) / 2) * 2.65, 3, 1) * CFrame.Angles(0, math.pi, 0)
		for _, obj in char:GetChildren() do
			if not obj:IsA("BasePart") or obj == h or not obj.Archivable then
				continue
			end
			local copy = obj:Clone()
			for _, child in copy:GetChildren() do
				if
					not child:IsA("Decal")
					and not child:IsA("DataModelMesh")
					and not child:IsA("SurfaceAppearance")
				then
					child:Destroy()
				end
			end
			copy.Anchored = true
			copy.LocalTransparencyModifier = 0
			copy.CFrame = stand * h.CFrame:ToObjectSpace(obj.CFrame)
			copy.Parent = world
			if obj.Name == "Head" then
				table.insert(faces, copy)
			end
		end
	end
	local radio = block(v(0.72, 1.3, 0.42), v(1, 0.7, 4), T.Ink)
	block(v(0.06, 0.68, 0.06), v(0.78, 1.66, 4), T.Steel)
	block(v(0.43, 0.11, 0.08), v(1, 1, 4.23), T.Wait, true)
	for i = 1, 5 do
		block(v(0.48, 0.025, 0.05), v(1, 0.35 + i * 0.09, 4.23), T.Steel)
	end
	local ribs: { Part } = {}
	local doors: { Part } = {}
	local shadow: { Part } = {}
	local function silhouette(scale: number, origin: Vector3)
		for _, d in
			{
				{ 1.7, 3, 0.75, 0, 4.5, 0 },
				{ 0.9, 1.6, 0.9, 0.28, 6.6, -0.12 },
				{ 0.46, 4, 0.46, -1.12, 3.98, 0 },
				{ 0.46, 4.85, 0.46, 1.14, 3.5, 0 },
				{ 0.6, 3, 0.55, -0.51, 1.5, 0 },
				{ 0.6, 3, 0.55, 0.51, 1.5, 0 },
			}
		do
			table.insert(
				shadow,
				block(
					v(d[1], d[2], d[3]) * scale,
					origin + v(d[4], d[5], d[6]) * scale,
					Color3.fromRGB(3, 5, 7)
				)
			)
		end
	end
	if exterior then
		view.BackgroundColor3 = Color3.fromRGB(172, 192, 202)
		block(v(320, 2, 340), v(0, -1, 0), T.Letter)
		for i = -10, 10 do
			local peak = block(
				v(32, 32, 29),
				v(i * 13, -9 + math.sin(i * 17) * 6, -85 + math.sin(i) * 17),
				Color3.fromRGB(112, 143, 158)
			)
			peak.CFrame *= CFrame.Angles(0.21, 0, 0.68)
		end
		for _ = 1, 36 do
			table.insert(ribs, block(v(0.055, 0.095, 0.055), v(0, 0, 0), T.Letter, true))
		end
	else
		block(v(15, 0.4, 15), v(0, -0.2, 0), T.Steel)
		block(v(15, 0.5, 15), v(0, 10, 0), T.Ink)
		for _, sign in { -1, 1 } do
			block(v(0.4, 10, 15), v(7 * sign, 5, 0), T.Steel)
			block(v(0.12, 8, 0.35), v(6.7 * sign, 5, -4), T.Wait, true)
			table.insert(doors, block(v(7, 10, 0.4), v(10.5 * sign, 5, -6), T.Steel))
			for j = 0, 5 do
				block(v(0.3, 10, 0.19), v(6.71 * sign, 5, j * 2.35 - 6), T.Ink)
			end
		end
		for _ = 1, 10 do
			table.insert(ribs, block(v(19, 0.25, 1), v(0, 0, -12), T.Ready, true))
		end
		if id == "Deeper" then
			silhouette(4.5, v(0, -55, -28))
			block(v(48, 55, 0.5), v(0, -44, -32), T.Wait, true)
		else
			silhouette(1.13, v(0, 0, -11))
		end
	end
	view.Parent = parent
	local shift = (slot - 2.5) * 0.37
	local function step(t: number, shot: string)
		if id == "Breach" then
			local drop = 7 * (1 - math.clamp(t / 2.6, 0, 1) ^ 2)
			for _, piece in shadow do
				local rest = piece:GetAttribute("Rest") or piece.Position
				piece:SetAttribute("Rest", rest)
				piece.Position = (rest :: Vector3) + v(0, drop, 0)
			end
		end
		local from = v(shift + math.sin(t * 0.21) * 2.3, 4.8, 9.5)
		local aim = v(0, 3.4, 0)
		for i, p in ribs do
			if exterior then
				p.Position =
					v((i * 71 + t * 0.9) % 28 - 14, (i * 4.37 - t * 1.6) % 13, -(i * 7 % 25) + 7)
			else
				p.Position = v(0, (i * 9 + t * 6) % 90 - 70, -14)
			end
		end
		if id == "Seal" then
			for i, p in doors do
				p.Position = v(
					(if i == 1 then -1 else 1) * (10.5 - 7 * math.clamp((t - 5) / 4, 0, 1)),
					5,
					-6 + math.exp(-math.abs(t - 11) * 4) * 0.36
				)
			end
		end
		if shot == "Radio" or shot == "Voices" then
			aim = radio.Position
			from = aim + v(shift + 0.58, 1.38, 2.1 + math.sin(t * 0.45) * 0.34)
		elseif shot == "Face" and #faces > 0 then
			aim = faces[(math.floor(t / 3) + slot) % #faces + 1].Position
			from = aim + v(shift, 0.1, 2.48)
		elseif shot == "Shaft" or shot == "Below" or shot == "Shape" then
			from = v(shift, -2, -7)
			aim = v(0, -60, -14 - math.max(0, t - 36) * 0.86)
			view.Ambient = Color3.fromRGB(54, 63, 69)
		elseif shot == "Horizon" then
			from = v(shift, 4, 0)
			aim = v(8, 7, -90)
		elseif shot == "Snow" then
			from = v(12 - t * 0.6, 5.6, 16)
		elseif shot == "Impact" or shot == "Seal" then
			from = v(shift, 4, -2)
			aim = v(0, 4, -6)
		elseif shot == "Breach" or shot == "Shadow" then
			from = v(shift, 4, -1)
			aim = v(0, 4, -12)
		end
		camera.CFrame = CFrame.lookAt(from, aim)
	end
	return { view = view, step = step }
end
return Stage
