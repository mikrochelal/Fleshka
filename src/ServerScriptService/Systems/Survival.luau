--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local A = require(RS.Shared.GameState).Station
local T = require(RS.Config.ThemeConfig)
local H = require(RS.Config.HuntConfig)
local V = script.Parent.Parent.Services
local PS = require(V.PlayerService)
local World = require(V.WorldService)
local Noise = require(V.NoiseService)
local Session = require(V.SessionService)
local Net = require(V.NetService)
local Radio = require(V.SignalQueue)
local AI = require(script.Parent.CopyAI)
local Journal = require(V.RunJournal)
local Survival = {}
local cover: { [Player]: any } = {}
local supplies: { [Player]: number } = {}
local lastVent = 0
local memory: { [string]: number } = {}
local rooms = 0
local lastRoom = 0
local visited: { [string]: boolean } = {}
local function close(p: Player, part: BasePart, d: number): boolean
	local root = PS.getAliveRoot(p)
	if
		not Session.isPlaying()
		or not root
		or not part.Parent
		or (part.Position - root.Position).Magnitude > d
	then
		return false
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	if p.Character then
		params.FilterDescendantsInstances = { p.Character }
	end
	return workspace:Raycast(root.Position, part.Position - root.Position, params) == nil
end
local function exit(p: Player)
	local current = cover[p]
	if not current then
		return
	end
	cover[p] = nil
	current.busy = false
	current.at = os.clock() + H.CoverCooldown
	current.part.Color = T.Steel
	p:SetAttribute(A.Hidden, nil)
	if current.root.Parent then
		current.root.Anchored = current.anchored
	end
end
local function part(home: Instance, name: string, position: Vector3, size: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Name = name
	p.Size = size
	p.CanCollide = false
	p.CanTouch = false
	p.Color = T.Steel
	p.Material = Enum.Material.Metal
	p.Position = position
	p.Parent = home
	return p
end
local function prompt(p: BasePart, action: string, hold: number): ProximityPrompt
	local button = Instance.new("ProximityPrompt")
	button.ActionText = action
	button.ObjectText = "S – 09"
	button.HoldDuration = hold
	button.MaxActivationDistance = H.Trial.Distance
	button.Parent = p
	return button
end
local function locker(home: Instance, id: string, pos: Vector3)
	local box = part(home, "Locker_" .. id, pos, Vector3.new(3, 6, 2))
	local state: any = { part = box, busy = false, at = 0 }
	for i = 1, 3 do
		part(box, "Slot", pos + Vector3.new(0, 0.8 + i * 0.23, -1), Vector3.new(2, 0.1, 0.05)).Color =
			T.Ink
	end
	local pr = prompt(box, "Hide", 0.65)
	pr.Triggered:Connect(function(p)
		if not close(p, box, H.Trial.Distance) then
			return
		end
		if cover[p] == state then
			exit(p)
			return
		end
		local root = PS.getAliveRoot(p)
		if not root or state.busy or os.clock() < state.at or cover[p] then
			return
		end
		state.busy = true
		state.root = root
		state.anchored = root.Anchored
		cover[p] = state
		root.Anchored = true
		box.Color = T.Ready
		p:SetAttribute(A.Hidden, id)
		local known = (memory[id] or 0) > os.clock()
		memory[id] = os.clock() + H.Ambush.MemoryTime
		local duration = if known then H.CoverSeconds * 0.5 else H.CoverSeconds
		if known then
			Radio.push("Searching", 2, pos)
		end
		task.delay(duration * 0.67, function()
			if cover[p] == state then
				Noise.emit(pos, if known then 30 else 13, "Breath", p)
			end
		end)
		task.delay(duration, function()
			if cover[p] == state then
				exit(p)
			end
		end)
	end)
end
local vents: { [string]: Part } = {}
local function enter(p: Player, id: string)
	if not Session.isPlaying() or not PS.getAliveRoot(p) then
		return
	end
	if not visited[id] then
		visited[id] = true
		rooms += 1
	end
	if
		RS:GetAttribute(A.Escape)
		or not vents[id]
		or AI.getState() ~= "Dormant"
		or rooms - lastRoom < H.Ambush.MinRooms
		or os.clock() - lastVent < H.Ambush.Cooldown
	then
		return
	end
	lastRoom = rooms
	lastVent = os.clock()
	local grille = vents[id]
	local pr = prompt(grille, "Seal", 0.8)
	local blocked = false
	local started = workspace:GetServerTimeNow()
	grille.Color = T.Wait
	Net.fireAll("Sound", "DistantMetal", grille.Position)
	Radio.push("Vent", 3, grille.Position)
	pr.Triggered:Connect(function(who)
		if
			close(who, grille, H.Trial.Distance)
			and workspace:GetServerTimeNow() - started > 0.65
		then
			blocked = true
			grille.Color = T.Ready
			pr.Enabled = false
		end
	end)
	task.delay(H.Ambush.Warning * 0.5, function()
		if not blocked then
			grille.Color = T.Error
			Net.fireAll("Sound", "Metal", grille.Position)
		end
	end)
	task.delay(H.Ambush.Warning, function()
		pr:Destroy()
		grille.Color = T.Steel
		if blocked or not Session.isPlaying() or RS:GetAttribute(A.Escape) then
			return
		end
		local place = World.floorPoint(id, Vector3.new(0, 0, 0))
		if not place then
			return
		end
		for _, q in Players:GetPlayers() do
			local r = PS.getAliveRoot(q)
			if r and (place - r.Position).Magnitude < H.Ambush.MinDistance then
				return
			end
		end
		AI.stageSighting(place, 5, H.Ambush.MinDistance)
	end)
end
function Survival.Start(_self: any)
	if not Session.getDescentState() then
		return
	end
	PS.observePlayers(function(p)
		p:SetAttribute(A.Supplies, 1)
	end)
	PS.playerRemoving:Connect(function(p: Player)
		exit(p)
		supplies[p] = nil
	end)
	PS.observeCharacters(function(p, char)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum and hum:IsA("Humanoid") then
			hum.Died:Once(function()
				exit(p)
			end)
		end
	end)
	Net.on("SurvivalIntent", function(p: Player, key: string)
		if not Session.isPlaying() or not PS.getAliveRoot(p) then
			return
		end
		if key == "Exit" then
			exit(p)
			return
		end
		local stock = tonumber(p:GetAttribute(A.Supplies)) or 0
		if cover[p] or stock < 1 or os.clock() < (supplies[p] or 0) then
			return
		end
		if key == "Share" then
			for _, q in Players:GetPlayers() do
				local r = PS.getAliveRoot(q)
				if
					q ~= p
					and r
					and close(p, r, H.ShareDistance)
					and (tonumber(q:GetAttribute(A.Supplies)) or 0) < H.Storage
				then
					q:SetAttribute(A.Supplies, (tonumber(q:GetAttribute(A.Supplies)) or 0) + 1)
					p:SetAttribute(A.Supplies, stock - 1)
					supplies[p] = os.clock() + 1
					return
				end
			end
		elseif key == "Mask" and AI.disrupt(p) then
			p:SetAttribute(A.Supplies, stock - 1)
			supplies[p] = os.clock() + H.RestSeconds
			Journal.line(p, { "Сигнал глохнет.", "The signal is fading." })
		end
	end)
	World.zoneEntered:Connect(enter)
	World.onReady(function()
		local home = World.runtimeFolder()
		if home:FindFirstChild("Shelters") then
			return
		end
		local decor = Instance.new("Folder")
		decor.Name = "Shelters"
		decor.Parent = home
		for i, id in require(RS.Config.TrialConfig).Rooms do
			local zone = World.getZone(id)
			if not zone then
				continue
			end
			local size = zone.Size
			local loc = World.floorPoint(id, Vector3.new(-size.X * 0.35, 3, -size.Z * 0.35))
			if loc then
				locker(decor, id, loc)
			end
			local vent = World.floorPoint(id, Vector3.new(size.X * 0.32, 5, -size.Z * 0.34))
			if vent and i > 1 then
				local plate = part(decor, "Vent_" .. id, vent, Vector3.new(3, 2, 0.19))
				vents[id] = plate
				for j = -2, 2 do
					part(
						plate,
						"Slat",
						vent + Vector3.new(0, j * 0.32, 0.12),
						Vector3.new(2.7, 0.1, 0.1)
					).Color =
						T.Ink
				end
			end
		end
	end)
end
return Survival
