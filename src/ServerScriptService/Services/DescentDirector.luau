--!strict
-- The cinematic owns poses until the station acknowledges each live character.
local Director = {}
function Director.Start(_self: any)
	if not require(script.Parent.SessionService).getDescentState() then
		return
	end
	local Barrier = require(script.Parent.BarrierService)
	local Players = game:GetService("Players")

	local RunService = game:GetService("RunService")
	local PhysicsService = game:GetService("PhysicsService")
	local TLS = game:GetService("ServerScriptService"):WaitForChild("TheLastSignal")
	local PlayerService = require(TLS.Services.PlayerService)
	local NetService = require(TLS.Services.NetService)
	local SpawnSystem = require(TLS.Systems.SpawnSystem)
	local WorldService = require(TLS.Services.WorldService)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerStorage = game:GetService("ServerStorage")

	local Pkg = ReplicatedStorage:WaitForChild("TheDescent")
	local TL = require(ReplicatedStorage.Shared.FilmPackage).timeline()
	local T = TL.T
	local State = Pkg:WaitForChild("State") :: Configuration
	local GameState = require(ReplicatedStorage.Shared.GameState)
	local GameConfig = require(ReplicatedStorage.Config.GameConfig)
	local PlayerConfig = require(ReplicatedStorage.Config.PlayerConfig)
	State:SetAttribute("StartServerTime", nil)
	State:SetAttribute("State", "Gathering")
	State:SetAttribute("Playable", false)
	local WalkIn = require(script.Parent.WalkIn)
	WalkIn.prepare(State)

	pcall(function()
		PhysicsService:RegisterCollisionGroup("TLS_Characters")
	end)
	PhysicsService:CollisionGroupSetCollidable("TLS_Characters", "TLS_Characters", false)

	type Mode = "Frozen" | "Scripted" | "Hold" | "Free"
	type Status = "Active" | "Parked" | "Held"
	type Member = { mark: string, status: Status, ready: boolean, acked: boolean }

	local LETTERS = { "A", "B", "C", "D" }
	local members: { [Player]: Member } = {}
	local startTime = math.huge
	local done = false
	local loop: RBXScriptConnection? = nil

	local function elapsed(): number
		return workspace:GetServerTimeNow() - startTime
	end

	local function each(fn: (Player, Model, Member) -> ())
		for plr, m in members do
			local char = plr.Character
			if char and char.Parent then
				fn(plr, char, m)
			end
		end
	end

	local function setStatus(plr: Player, m: Member, status: Status)
		m.status = status
		plr:SetAttribute("TLS_Status", status)
	end

	local function setMode(char: Model, mode: Mode)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root then
			return
		end
		hum.UseJumpPower = false
		root.Anchored = mode == "Frozen"
		hum.WalkSpeed = if mode == "Scripted"
			then TL.WALK_SPEED
			elseif mode == "Free" then PlayerConfig.WalkSpeed
			else 0
		hum.JumpHeight = if mode == "Free" then TL.Gameplay.JumpHeight else 0
		char:SetAttribute("TLS_Mode", mode)
	end

	local function place(char: Model, setName: string, letter: string)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root then
			return
		end
		char:PivotTo(
			TL.mark(setName, letter)
				+ Vector3.new(
					0,
					if hum.RigType == Enum.HumanoidRigType.R6
						then 3
						else hum.HipHeight + root.Size.Y / 2,
					0
				)
		)
	end

	-- Never yield in Heartbeat. A delayed rig is handled by the load completion
	-- below or by this one guarded retry, including cancellation during gathering.
	local pending: { [Model]: boolean } = {}
	local function landed(plr: Player, char: Model, m: Member): boolean
		if
			State:GetAttribute("StationSetOffset")
			and State:GetAttribute("State") ~= "Cancelled"
		then
			if WalkIn.confirm(plr, char, TL.mark("Exit", m.mark)) then
				return true
			end
		end
		return SpawnSystem.arrive(plr, char)
	end
	local function stationEntry(plr: Player, char: Model, m: Member)
		if plr.Character ~= char or members[plr] ~= m then
			return
		end
		setStatus(plr, m, "Active")
		setMode(char, "Frozen")
		if landed(plr, char, m) then
			pending[char] = nil
			if done then
				setMode(char, "Free")
			end
			return
		end
		if pending[char] then
			return
		end
		pending[char] = true
		task.spawn(function()
			local deadline = os.clock() + PlayerConfig.SpawnRootTimeout
			while pending[char] and members[plr] == m and plr.Character == char do
				task.wait(GameConfig.DescentPollSeconds)
				if not pending[char] or members[plr] ~= m or plr.Character ~= char then
					break
				end
				if landed(plr, char, m) then
					setMode(char, if done then "Free" else "Frozen")
					break
				end
				if os.clock() >= deadline then
					warn(
						`[TLS:Spawn] Station entry unavailable for {plr.Name}. Check TLS_Zone and TLS_Spawn.`
					)
					setMode(char, "Free")
					break
				end
			end
			pending[char] = nil
		end)
	end

	local function placementFor(t: number, m: Member): (string, Mode)
		if m.status ~= "Active" then
			return "Hold", "Frozen"
		end
		if t < T.SurfaceWalk then
			return "SurfaceStart", "Frozen"
		end
		if t < T.PreBoard then
			return "SurfaceDoor", "Frozen"
		end
		if t < T.CabinSwapServer then
			return "CabinS", "Frozen"
		end
		if t < T.Unanchor then
			return "CabinD", "Frozen"
		end
		return "Exit", "Hold"
	end

	local function moveActive(setName: string, mode: Mode)
		each(function(_, char, m)
			if m.status == "Active" then
				place(char, setName, m.mark)
				setMode(char, mode :: Mode)
			end
		end)
	end

	local function modeActive(mode: Mode)
		each(function(_, char, m)
			if m.status == "Active" then
				setMode(char, mode :: Mode)
			end
		end)
	end

	local function setCollide(tag: string, on: boolean)
		for _, p in WorldService.getTagged(tag) do
			if p:IsA("BasePart") then
				p.CanCollide = on
			end
		end
	end

	local function openStationDoorsFinal() -- server copy, so later joiners see the doors open
		setCollide("TLS_StationDoorCollider", false)
		for _, p in WorldService.getTagged("TLS_StationDoorPanel") do
			local offset = p:GetAttribute("OpenOffset")
			if
				p:IsA("BasePart")
				and typeof(offset) == "Vector3"
				and not p:GetAttribute("Opened")
			then
				p:SetAttribute("Opened", true)
				p.CFrame *= CFrame.new(offset)
			end
		end
	end

	local function allAcked(): boolean
		for _, m in members do
			if not m.acked then
				return false
			end
		end
		return true
	end

	local function finish(state: string, reason: string)
		done = true
		if loop then
			loop:Disconnect()
		end
		openStationDoorsFinal()
		State:SetAttribute("EndReason", reason)
		State:SetAttribute("State", state)
	end

	local function completeHandoff(reason: string)
		if done then
			return
		end
		finish("Complete", reason)
		-- A timeout is a presentation fallback, never a substitute for placement.
		each(stationEntry)
		State:SetAttribute("Playable", true)
		print(`[TheDescent] Station handoff complete ({reason})`)
	end

	local function cancel(reason: string)
		if done then
			return
		end
		finish("Cancelled", reason)
		each(stationEntry)
		State:SetAttribute("Playable", true)
		print(`[TheDescent] Cancelled ({reason}). Recovering at the station entrance.`)
	end

	local cues, enforceBounds = require(script.Parent.DescentCues).bind({
		TL = TL,
		T = T,
		State = State,
		members = members,
		place = place,
		setStatus = setStatus,
		setMode = setMode,
		modeActive = modeActive,
		moveActive = moveActive,
		placementFor = placementFor,
		each = each,
		stationEntry = stationEntry,
		setCollide = setCollide,
		completeHandoff = completeHandoff,
		allAcked = allAcked,
		WorldService = WorldService,
	})
	local function start()
		startTime = workspace:GetServerTimeNow() + TL.PREROLL
		State:SetAttribute("StartServerTime", startTime)
		State:SetAttribute("State", "Playing")
		local i, nextCheck = 1, -math.huge
		loop = RunService.Heartbeat:Connect(function()
			local t = elapsed()
			while not done and i <= #cues and cues[i].t <= t do
				local cue = cues[i]
				i += 1
				State:SetAttribute("LastCue", cue.id)
				local ok, err = pcall(function()
					cue.run()
					return true
				end)
				if not ok then
					warn(`[TheDescent] cue {cue.id} failed: {err}`)
					if cue.critical then
						cancel(`CueFailed:{cue.id}`)
					end
				end
			end
			if not done and t >= nextCheck then
				nextCheck = t + 0.25
				enforceBounds(t)
			end
		end)
	end

	NetService.on("DescentAck", function(plr: Player, kind: string)
		local m = members[plr]
		if done or not m then
			return
		end
		if kind == "Ready" and State:GetAttribute("State") == "Gathering" then
			if plr:GetAttribute(GameState.Station.Loaded) then
				m.ready = true
			end
		elseif kind == "Handoff" and State:GetAttribute("State") == "Handoff" then
			local root = PlayerService.getAliveRoot(plr)
			local char = plr.Character
			if
				not root
				or not char
				or not char:GetAttribute(GameState.ARRIVED_ATTRIBUTE)
				or WorldService.zoneAt(root.Position) ~= PlayerConfig.SpawnRoom
			then
				return
			end
			m.acked = true
			if allAcked() then
				completeHandoff("acks")
			end
		end
	end)

	local onPlayerAdded = require(script.Parent.DescentCast).bind({
		finished = function()
			return done
		end,
		T = T,
		GameState = GameState,
		GameConfig = GameConfig,
		State = State,
		elapsed = elapsed,
		members = members,
		place = place,
		setMode = setMode,
		placementFor = placementFor,
		stationEntry = stationEntry,
		LETTERS = LETTERS,
		Players = Players,
		SpawnSystem = SpawnSystem,
	})
	Barrier.watch(onPlayerAdded)
	PlayerService.playerRemoving:Connect(function(plr: Player)
		members[plr] = nil
		local s = State:GetAttribute("State")
		if done or (s ~= "Playing" and s ~= "Handoff") then
			return
		end
		if next(members) == nil then
			cancel("Empty")
		elseif s == "Handoff" and allAcked() then
			completeHandoff("acks")
		end
	end)

	local devCancel = ServerStorage:FindFirstChild("TheDescent_Cancel")
	if devCancel and devCancel:IsA("BindableEvent") then
		devCancel.Event:Connect(function(reason)
			cancel(`Dev:{reason}`)
		end)
	end

	local function worldValid(): boolean
		local ok = pcall(function()
			for setName in TL.SETS do
				for _, l in LETTERS do
					TL.mark(setName, l)
				end
			end
		end)
		return ok and #WorldService.getTagged("TLS_StationDoorCollider") > 0
	end

	while not done do
		task.wait(GameConfig.DescentPollSeconds)
		if Barrier.check(members) then
			break
		end
	end
	if not done then
		if worldValid() then
			start()
		else
			cancel("WorldInvalid")
		end
	end
end
return Director
