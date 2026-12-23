--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local root = script.Parent.Parent
local TapeRoute = {}
-- An optional short path. Story objectives still work if the party ignores this path.
local function sideStory()
	local service = require(root.Services.SessionService)
	local world = require(root.Services.WorldService)
	local outer = world.runtimeFolder()
	if outer:FindFirstChild("Tapes09") then
		return
	end
	local props = Instance.new("Folder")
	props.Name = "Tapes09"
	props.Parent = outer
	local rooms: any = {}
	for _, id in { "A_Elevator", "A_Lobby", "A_AdminOffice", "A_Lockers", "A_SecurityBooth" } do
		rooms[id] = world.getRoomFolder(id)
		if not rooms[id] or not rooms[id]:FindFirstChild("Floor") then
			props:Destroy()
			return
		end
	end
	local tl = require(ReplicatedStorage.Shared.FilmPackage).timeline()
	local tracker = ReplicatedStorage.TheDescent.State
	local switches = {}
	local count = 0
	local closed = false
	local choice = ""
	local function changed(key)
		tracker:SetAttribute("Note", key)
		tracker:SetAttribute("NoteTime", workspace:GetServerTimeNow())
	end
	local function part(
		parent: Instance,
		name: string,
		cf: CFrame,
		sz: Vector3,
		col: Color3,
		mat: Enum.Material?
	)
		local a = Instance.new("Part")
		a.Name = name
		a.Size = sz
		a.Material = mat or Enum.Material.Metal
		a.Color = col
		a.Anchored = true
		a.CanCollide = false
		a.CanTouch = false
		a.CanQuery = false
		a.CFrame = cf
		a.Parent = parent
		return a
	end
	local v, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB
	local amber, blue, red = rgb(239, 168, 79), rgb(97, 206, 210), rgb(210, 66, 47)
	local function station(
		room: string,
		key: string,
		offset: Vector3,
		action: string,
		tint: Color3,
		yaw: number
	)
		local base = rooms[room].Floor
		local cf = base.CFrame
			* CFrame.new(offset + v(0, base.Size.Y / 2, 0))
			* CFrame.Angles(0, math.rad(yaw), 0)
		local deck = part(props, key, cf, v(2.1, 1.33, 0.47), rgb(24, 33, 37))
		part(
			deck,
			"Uplink",
			cf * CFrame.new(0, 0.49, -0.25),
			v(1.91, 0.08, 0.09),
			tint,
			Enum.Material.Neon
		)
		for j = -1, 1 do
			part(
				deck,
				"Meter",
				cf * CFrame.new(j * 0.52, -0.05, -0.26),
				v(0.27, 0.35 + 0.14 * j, 0.08),
				tint,
				Enum.Material.Neon
			)
		end
		local l = Instance.new("PointLight")
		l.Brightness = 0.69
		l.Range = 6
		l.Color = tint
		l.Parent = deck
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Signal09"
		prompt:SetAttribute("Lex", action)
		prompt.ObjectText = "S-09  /  " .. key
		prompt.ActionText = tl.word(action)
		prompt.MaxActivationDistance = 6.5
		prompt.HoldDuration = if key == "UP" then 2.4 else 0.72
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = deck
		switches[key] = prompt
		prompt.Triggered:Connect(function(p)
			local char = p.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if
				closed
				or not prompt.Enabled
				or not service.isPlaying()
				or not hrp
				or not hrp:IsA("BasePart")
				or not hum
				or hum.Health <= 0
				or (hrp.Position - deck.Position).Magnitude > 8
			then
				return
			end
			if key == "CAM" then
				if
					(tonumber(p:GetAttribute("MonitorAt")) or 0) + 5 < workspace:GetServerTimeNow()
				then
					p:SetAttribute("MonitorAt", workspace:GetServerTimeNow())
				end
				return
			end
			if key == "UP" then
				if count < 1 and choice == "" then
					return
				end
				closed = true
				for _, a in switches do
					a.Enabled = false
				end
				local result = tl.resolve(choice, count)

				tracker:SetAttribute("SideResult", result)
				require(root.Services.SceneService).play("Recording", p, nil)
				changed("Turn")
				return
			end
			if action == "Record" then
				prompt.Enabled = false
				count += 1
				tracker:SetAttribute("TapeCount", count)
				tracker:SetAttribute(key, true)
				changed("T" .. tostring(count))
				require(root.Services.SceneService).play("Recording", p, nil)
				l.Enabled = false
				for _, q in deck:GetChildren() do
					if q:IsA("BasePart") then
						q.Material = Enum.Material.Metal
						q.Color = rgb(60, 65, 63)
					end
				end
				if count == 1 then
					task.delay(6, function()
						if count == 1 and choice == "" and service.isPlaying() then
							changed("Lie")
						end
					end)
				end
			else
				choice = key
				tracker:SetAttribute("Choice", choice)
				changed("Turn")
				for _, id in { "TX", "CUT" } do
					switches[id].Enabled = false
				end
			end
			switches.UP.Enabled = true
		end)
	end
	-- On solid walls, not in doorways. Offsets relative to the original floors.
	station("A_Elevator", "UP", v(-3, 3.6, 8.7), "Leave", blue, 0)
	station("A_Lobby", "T1", v(-9, 3.6, 18.7), "Record", amber, 0)
	station("A_AdminOffice", "T2", v(3, 3.6, -10.7), "Record", amber, 180)
	station("A_Lockers", "T3", v(10.7, 3.6, 2), "Record", amber, 90)
	station("A_SecurityBooth", "TX", v(10.7, 3.6, -3.55), "Transmit", red, 90)
	station("A_SecurityBooth", "CUT", v(10.7, 3.6, 3.55), "Mute", blue, 90)
	station("A_Lobby", "CAM", v(10, 3.6, -18.7), "Watch", blue, 180)
	for _, x in { 23, 43 } do
		for _, z in { -1, 1 } do
			for j = 1, 5 do
				part(
					props,
					"TapePath",
					C(x, -59.97, 10 + z * (4 + j * 2.7)),
					v(0.14, 0.035, 0.7),
					if (x == 23 and z == 1) or (x == 43 and z == -1) then amber else blue,
					Enum.Material.Neon
				)
			end
		end
	end
	while not service.isPlaying() do
		task.wait(0.3)
	end
	task.wait(1.0)
	tracker:SetAttribute("RunAt", workspace:GetServerTimeNow())
	for id, a in switches do
		a.Enabled = id ~= "UP"
	end
	changed("Route")
end

function TapeRoute.Start(_self: any)
	if require(root.Services.SessionService).getDescentState() then
		require(root.Services.WorldService).onReady(sideStory)
	end
end
return TapeRoute
