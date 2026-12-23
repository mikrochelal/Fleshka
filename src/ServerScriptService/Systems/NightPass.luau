--!strict
-- STATIC / 09. The same art pass can be baked into a new map or run once on a
-- saved Station09. All placements use the room's own floor as their reference.
local NightPass = {}
local World = require(script.Parent.Parent.Services.WorldService)
local output: Instance

local rgb, v = Color3.fromRGB, Vector3.new
local metal, neon = Enum.Material.Metal, Enum.Material.Neon
local Finish = require(script.Parent.StationFinish)
local steel, ink, frost = rgb(122, 126, 122), rgb(55, 61, 57), rgb(194, 188, 144)
local amber = rgb(192, 147, 72)
local function trim(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or metal
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function wash(p: Part, color: Color3, intensity: number, radius: number)
	local l = Instance.new("PointLight")
	l.Name = "Battery"
	l.Color = color
	l.Brightness = intensity
	l.Range = radius
	l.Shadows = false
	l.Parent = p
end
local function sign(p: Part, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Plate"
	gui.Face = Enum.NormalId.Left
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 44
	gui.LightInfluence = 0.15
	gui.MaxDistance = 50
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Readout"
	label.Text = text
	label.Size = UDim2.fromScale(0.92, 0.72)
	label.Position = UDim2.fromScale(0.04, 0.14)
	label.Font = Enum.Font.Code
	label.TextColor3 = color
	label.TextScaled = true
	label.BackgroundTransparency = 1
	label.Parent = gui
end
local function arrival(parent: Instance, base: CFrame, lift: boolean)
	if lift then
		local signBase =
			trim(parent, "Level", base * CFrame.new(6.76, 8.52, 0), v(0.3, 1.02, 6.1), ink)
		sign(signBase, "09   /   A", frost)
		for _, side in { -1, 1 } do
			local edge = base * CFrame.new(6.81, 4.2, side * 4.68)
			trim(parent, "Reveal", edge, v(0.16, 8.4, 0.84), steel)
			local bulb = trim(
				parent,
				"DoorLamp",
				edge * CFrame.new(-0.15, 2.38, 0),
				v(0.18, 0.54, 0.28),
				rgb(255, 215, 154),
				neon
			)
			wash(bulb, rgb(253, 217, 168), 0.66, 9)
			trim(
				parent,
				"Sill",
				base * CFrame.new(6.12, 0.018, side * 1.94),
				v(0.23, 0.03, 3.8),
				amber
			)
		end
	else
		-- Emergency route. End at the checkpoint; a broken branch leads to the incident log.
		for _, s in { -1, 1 } do
			for j = -4, 4 do
				trim(
					parent,
					"Lane",
					base * CFrame.new(j * 3.62, 0.018, s * 3.14),
					v(3.38, 0.032, 0.12),
					if j % 3 == 0 then frost else amber,
					metal
				)
			end
			for _, x in { -12, 0, 12 } do
				trim(
					parent,
					"Trunk",
					base * CFrame.new(x, 13.45, s * 9.5),
					v(0.42, 0.65, 18.96),
					ink
				)
			end
			for j = 1, 3 do
				trim(
					parent,
					"Chevron",
					base
						* CFrame.new(-12 + j * 1.3, 0.029, s * 0.49)
						* CFrame.Angles(0, -s * 0.63, 0),
					v(0.18, 0.035, 1.2),
					rgb(149, 152, 130)
				)
			end
		end
		for j = 1, 5 do
			trim(
				parent,
				"Branch",
				base * CFrame.new(3.6, 0.02, -3.3 - j * 1.92),
				v(0.12, 0.036, 0.97),
				amber,
				neon
			)
		end
		local taskLamp = trim(
			parent,
			"TaskBar",
			base * CFrame.new(3.6, 8.34, -15.2),
			v(3.6, 0.11, 0.4),
			amber,
			neon
		)
		wash(taskLamp, rgb(233, 174, 107), 1.55, 11)
		trim(parent, "Hood", base * CFrame.new(3.6, 8.56, -15.2), v(4.1, 0.32, 0.87), ink)
		for _, s in { -1, 1 } do
			trim(
				parent,
				"Drop",
				base * CFrame.new(3.6 + 1.56 * s, 11.35, -15.2),
				v(0.07, 5.33, 0.07),
				steel
			)
		end
		local plate =
			trim(parent, "StationID", base * CFrame.new(16.81, 5.7, 6.43), v(0.3, 3.1, 4.2), ink)
		sign(plate, "09", frost)
		trim(
			parent,
			"Signal",
			base * CFrame.new(16.58, 3.96, 6.43),
			v(0.08, 0.09, 4.2),
			frost,
			neon
		)
	end
end
local function dress(room: Instance, zone: BasePart, floor: BasePart)
	local base = floor.CFrame * CFrame.new(0, floor.Size.Y * 0.5, 0)
	local folder = Instance.new("Folder")
	folder.Name = room.Name
	folder.Parent = output
	Finish.dress(folder, room, zone, floor, base)
	if
		room.Name == "A_Elevator"
		and math.abs(floor.Size.X - 16) < 0.01
		and math.abs(floor.Size.Z - 20) < 0.01
	then
		arrival(folder, base, true)
	end
	if
		room.Name == "A_Lobby"
		and math.abs(floor.Size.X - 36) < 0.01
		and math.abs(floor.Size.Z - 40) < 0.01
	then
		arrival(folder, base, false)
	end
end
function NightPass.apply(): number
	local count = 0
	for _, zone in World.getTagged("TLS_Zone") do
		if not zone:IsA("BasePart") or not zone:HasTag("TLS_Zone") then
			continue
		end
		local room = zone.Parent
		if not room or room:FindFirstChild("Static09") or output:FindFirstChild(room.Name) then
			continue
		end
		local floor = room:FindFirstChild("Floor")
		if not floor or not floor:IsA("BasePart") then
			continue
		end
		dress(room, zone, floor)
		count += 1
	end
	return count
end

function NightPass.Start(_self: any)
	if not require(script.Parent.Parent.Services.SessionService).getDescentState() then
		return
	end
	World.onReady(function()
		local home = World.runtimeFolder()
		if home:FindFirstChild("Static09") then
			return
		end
		output = Instance.new("Folder")
		output.Name = "Static09"
		output.Parent = home
		local count = NightPass.apply()
		print("[Signal09] Decorated rooms", count, "finish instances", #output:GetDescendants())
	end)
end
return NightPass
