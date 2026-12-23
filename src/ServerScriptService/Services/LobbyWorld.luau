--!strict
local World = require(script.Parent.WorldService)
local T = require(game:GetService("ReplicatedStorage").Config.ThemeConfig)
local Lobby = {}
local v = Vector3.new
function Lobby.build()
	local parent = World.runtimeFolder()
	if parent:FindFirstChild("Dispatch09") then
		return
	end
	local room = Instance.new("Model")
	room.Name = "Dispatch09"
	local function part(name: string, sz: Vector3, pos: Vector3, color: Color3, lit: boolean?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Name = name
		p.Size = sz
		p.CFrame = CFrame.new(pos)
		p.Color = color
		p.CanCollide = not lit
		p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
		p.Parent = room
		return p
	end
	local function lamp(p: Part, range: number)
		local l = Instance.new("PointLight")
		l.Range = range
		l.Brightness = 1.3
		l.Color = p.Color
		l.Parent = p
	end
	part("Deck", v(60, 2, 48), v(0, -1, 0), T.Steel)
	part("Roof", v(60, 1, 48), v(0, 16, 0), T.Ink)
	for _, sign in { -1, 1 } do
		part("Wall", v(1, 16, 48), v(sign * 30, 8, 0), T.Steel)
		part("Bulkhead", v(60, 16, 1), v(0, 8, sign * 24), T.Steel)
		for i = -2, 2 do
			local x = sign * 27
			part("Locker", v(4, 9, 5.7), v(x, 4.5, i * 6), T.Ink)
			part("Latch", v(0.15, 0.55, 1.3), v(x - sign * 2, 5, i * 6), T.Wait, true)
			part(
				"Pipe",
				v(56, 0.47, 0.47),
				v(0, 13 + i * 0.54, sign * 22),
				if i == 0 then T.Wait else T.Ink
			).Shape =
				Enum.PartType.Cylinder
			part("Stripe", v(1.7, 0.02, 0.28), v(sign * 10, 0.02, i * 3), T.Wait, true)
		end
		lamp(
			part(
				"Bar",
				v(12, 0.16, 1),
				v(12 * sign, 15, 2),
				if sign > 0 then T.Ready else T.Wait,
				true
			),
			30
		)
	end
	part("Console", v(19, 3, 9), v(0, 1.5, -4), T.Ink)
	for i = -3, 3 do
		part("Monitor", v(6, 5, 0.65), v(i * 6.4, 7, -23), T.Ink)
		for j = 1, 6 do
			part(
				"Trace",
				v(0.3, 0.4 + math.abs(math.sin(i + j)) * 2, 0.1),
				v(i * 6.4 + j * 0.65 - 2.25, 7, -22.6),
				if i == 0 then T.Wait else T.Ready,
				true
			)
		end
	end
	for i = -4, 4 do
		local x = i * 1.9
		part(
			"Sector",
			v(1.4, 0.06, 2.1),
			v(x, 3.05, -4 + i % 2),
			T.Sectors[string.char(69 + i)],
			true
		)
		part("Line", v(1.9, 0.05, 0.1), v(x, 3.04, -4), T.Letter, true)
	end
	lamp(part("Beacon", v(2, 0.25, 0.3), v(0, 3, -0.05), T.Ready, true), 14)
	room.Parent = parent
end
function Lobby.badge(p: Player)
	local char = p.Character
	local chest = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
	if not chest or not chest:IsA("BasePart") then
		return
	end
	local home = World.runtimeFolder()
	local name = "Patch_" .. p.UserId
	local previous = home:FindFirstChild(name)
	if previous and previous:IsA("SurfaceGui") then
		previous:Destroy()
	end
	local tag = Instance.new("SurfaceGui")
	tag.Name = name
	tag.Adornee = chest
	tag.Face = Enum.NormalId.Front
	tag.CanvasSize = Vector2.new(200, 180)
	tag.Parent = home
	local b = Instance.new("TextLabel")
	b.Position = UDim2.fromScale(0.62, 0.27)
	b.Size = UDim2.fromScale(0.28, 0.22)
	b.Text = tostring(p:GetAttribute("TLS_Badge") or "09")
	b.TextScaled = true
	b.BackgroundColor3 = T.Ink
	b.TextColor3 = T.Wait
	b.Font = Enum.Font.Code
	b.Parent = tag
end
function Lobby.spawn(p: Player, slot: number)
	if not p.Parent then
		return
	end
	local ok = pcall(function()
		p:LoadCharacterAsync()
	end)
	local char = p.Character
	if not ok or not char then
		return
	end
	local pos = v((slot % 6 - 2.5) * 5, 4, 11 + math.floor(slot / 6) * 6)
	char:PivotTo(CFrame.lookAt(pos, v(0, 4, -4)))
	Lobby.badge(p)
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = char
end
return Lobby
