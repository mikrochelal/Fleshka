--!strict
-- THE WARDEN: a server-controlled territorial entity. Connects its parts:
--   Brain       decides which state it is in (pure rules, unit tested)
--   Escalation  how alert it is; set by mission progress, forward only
--   Senses      what it can see in its territory, and where it may appear
--   Navigator   walking along the floor (shared with CopyAI)
--   Body        the placeholder model
--
-- There is exactly one entity for the whole server. Other systems talk to it only
-- through noise (NoiseService) and the few functions at the bottom. Clients never
-- control it; they see the replicated model and a per-player "dread" value.
-- Every appearance, refusal and stage change is logged as [TLS:THE_WARDEN].

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WardenConfig = require(ReplicatedStorage.Config.WardenConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local FacilityLights = require(script.Parent.FacilityLights)
local SpawnSystem = require(script.Parent.SpawnSystem)
local Body = require(script.Body)
local Brain = require(script.Brain)
local Escalation = require(script.Escalation)
local Navigator = require(script.Navigator)
local Senses = require(script.Senses)
local AudioService = require(script.Parent.AudioService)
local AnimationController = require(script.Parent.AnimationController)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

local THINK_INTERVAL = 0.1
local REPATH_INTERVAL = 0.6
local SEARCH_RADIUS = 80
local FAILURE_LOG_INTERVAL = 15
local DREAD_ATTRIBUTE = GameState.PlayerAttribute.Dread

local log = Logger.new("THE_WARDEN")

local WardenAI = {}

-- Helper function for localized notifications
local function notifyAll(key: string, kind: string, params: { [string]: string }?)
	for _, player in Players:GetPlayers() do
		NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
	end
end

local function notifyPlayer(
	player: Player,
	key: string,
	kind: string,
	params: { [string]: string }?
)
	NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
end

-- Extract Brain-compatible config from WardenConfig.
local brainConfig: Brain.Config = {
	AcquireTime = WardenConfig.AcquireTime,
	PursueStartDistance = WardenConfig.PursueStartDistance,
	ChaseWarningTime = WardenConfig.ChaseWarningTime,
	LoseIntruderTime = WardenConfig.LoseIntruderTime,
	MaxPursuitDuration = WardenConfig.MaxPursuitDuration,
	PatrolDuration = WardenConfig.ObserveDuration,
	PatrolFleeDistance = WardenConfig.ObserveFleeDistance,
	SearchDuration = WardenConfig.SearchDuration,
	InvestigateTimeout = WardenConfig.InvestigateTimeout,
	FadeTime = WardenConfig.FadeTime,
	EncounterCooldown = WardenConfig.EncounterCooldown,
	CatchCooldown = WardenConfig.CatchCooldown,
}

local brain = Brain.new(brainConfig)
local model: Model = Body.build()
-- Warden is ~7.2 studs tall (EYE_HEIGHT = 6.8 + head), ~2.2 wide at shoulders
-- Agent height must be >= actual height to avoid ceiling penetration
-- Agent radius must cover the widest point
local WARDEN_AGENT = {
	AgentRadius = 1.5,
	AgentHeight = 7.5,
	AgentCanJump = false,
	WaypointSpacing = 6,
}
local WARDEN_SENSOR_HEIGHT = 7
local nav = Navigator.new(Vector3.zero, WARDEN_AGENT, WARDEN_SENSOR_HEIGHT)
local escalation = Escalation.new()
local settings: WardenConfig.StageSettings = WardenConfig.Stages.Dormant

local running = true
local lastEncounter = os.clock()
local lastFailureLog = 0

local pendingNoise: Vector3? = nil
local appearPoint: Vector3? = nil
local target: Player? = nil
local lastKnown: Vector3? = nil
local searchQueue: { Vector3 } = {}
local closeTime = 0
local nextRepath = 0
local thinkTimer = 0

-- Footstep sound timers
local footstepTimer = 0
local FOOTSTEP_INTERVAL_WALK = 0.7
local FOOTSTEP_INTERVAL_RUN = 0.4

local function eye(): Vector3
	return nav.position + Vector3.new(0, Body.EYE_HEIGHT, 0)
end

local function roomAt(position: Vector3): string
	return WorldService.zoneAt(position + Vector3.new(0, 3, 0)) or "an unknown place"
end

local function place()
	model:PivotTo(CFrame.lookAt(nav.position, nav.position + nav.facing))
end

local function appearAt(point: Vector3)
	nav = Navigator.new(point)
	Body.setTransparency(model, 0)
	place()
	model.Parent = WorldService.runtimeFolder()
	-- Start animation
	AnimationController.start(model, "Warden")
	AnimationController.setState(model, "Idle")
	log:info(`Spawn successful: {roomAt(point)}`)
end

local function hide()
	-- Stop animation
	AnimationController.stop(model)
	AudioService.onWardenDisappear(nav.position)
	model.Parent = nil
	Navigator.stop(nav)
	target = nil
	lastKnown = nil
	appearPoint = nil
	lastEncounter = os.clock()
end

local function walkTo(point: Vector3)
	Navigator.goTo(nav, Senses.ground(point), { model })
end

local function setDread(player: Player, value: number)
	local rounded = math.floor(value * 10 + 0.5) / 10
	if player:GetAttribute(DREAD_ATTRIBUTE) ~= rounded then
		player:SetAttribute(DREAD_ATTRIBUTE, rounded)
	end
end

local function updateDread()
	local present = brain.state ~= "Dormant"
	for _, player in Players:GetPlayers() do
		local dread = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if present and root and root:IsA("BasePart") then
			local distance = (root.Position - nav.position).Magnitude
			dread = math.clamp(1 - distance / WardenConfig.DreadDistance, 0, 1)
			if brain.state == "Pursuing" and player == target then
				dread = math.max(dread, 0.6)
			end
		end
		setDread(player, dread)
	end
end

local function buildSearchQueue(origin: Vector3): { Vector3 }
	local points = Senses.vantagePoints()
	table.sort(points, function(a, b)
		return (a - origin).Magnitude < (b - origin).Magnitude
	end)
	local queue = { origin }
	for _, point in points do
		if #queue < 4 and (point - origin).Magnitude <= SEARCH_RADIUS then
			table.insert(queue, point)
		end
	end
	return queue
end

local function nextSearchPoint()
	local point = table.remove(searchQueue, 1)
	if point then
		walkTo(point)
	end
end

local function catch(player: Player)
	log:info(`{player.Name} was caught by THE WARDEN`)
	NetService.fire("Effect", player, "Blackout", 3)
	AudioService.onCaught(player)
	notifyAll("warning.warden_player_taken", "warning", { player = player.DisplayName })
	task.delay(0.8, function()
		if player.Parent == Players then
			SpawnSystem.placeInRoom(player, WardenConfig.CaughtReturnRoom)
		end
	end)
end

local function onEnter(state: Brain.State, previous: Brain.State, seen: Senses.Seen?)
	log:info(`State: {previous} -> {state}`)

	if previous == "Dormant" then
		appearAt(appearPoint or nav.position)
		AudioService.onDistantMetal(nav.position)
		Body.pulseGlow(model, 2)
	end

	-- Map brain states to animation states
	if state == "Dormant" then
		hide()
	elseif state == "Patrolling" then
		Navigator.stop(nav)
		AnimationController.setState(model, "Patrolling")
	elseif state == "Investigating" then
		walkTo(lastKnown or nav.position)
		AnimationController.setState(model, "Walking", lastKnown)
	elseif state == "Searching" then
		searchQueue = buildSearchQueue(lastKnown or nav.position)
		nextSearchPoint()
		AnimationController.setState(model, "Searching")
	elseif state == "Pursuing" then
		Navigator.stop(nav)
		closeTime = 0
		nextRepath = 0
		target = if seen then seen.player else nil
		if seen then
			lastKnown = seen.root.Position
			notifyPlayer(seen.player, "warning.warden_detected", "warning")
		end
		NetService.fireAll("Effect", "Interference", WardenConfig.ChaseWarningTime)
		AudioService.onCopyAlert(nav.position)
		local room = WorldService.zoneAt(nav.position + Vector3.new(0, 3, 0))
		if room then
			FacilityLights.flickerRooms({ room }, WardenConfig.ChaseWarningTime)
		end
		AnimationController.setState(model, "Running", lastKnown)
	elseif state == "Disappearing" then
		AnimationController.setState(model, "Disappearing")
	end
end

local function requestAppearance(interest: Vector3, reason: string): Vector3?
	local point = Senses.pickAppearPoint(interest)
	local now = os.clock()
	if point then
		log:info(`Spawn requested ({reason}) near {roomAt(interest)}`)
	elseif now - lastFailureLog >= FAILURE_LOG_INTERVAL then
		lastFailureLog = now
		log:info(
			`Spawn failed: {reason} near {roomAt(interest)}, but no observation point is both `
				.. `out of sight and at least {WardenConfig.MinAppearDistance} studs from every player. `
				.. "It will keep trying."
		)
	end
	return point
end

local function think(dt: number)
	local playing = running and WardenConfig.Enabled and SessionService.isPlaying()
	local living: { { player: Player, root: BasePart } } = {}
	if playing then
		living = Senses.livingPlayers()
	end
	local present = brain.state ~= "Dormant"

	-- Vision: keep the current target if it is still seen, otherwise the closest intruder.
	local seen: Senses.Seen? = nil
	if present and playing then
		for _, candidate in
			Senses.visiblePlayers(
				eye(),
				model,
				settings.PatrolVisionRange / WardenConfig.PatrolVisionDistance
			)
		do
			if candidate.player == target then
				seen = candidate
				break
			elseif not seen then
				seen = candidate
			end
		end
	end
	if seen then
		lastKnown = seen.root.Position
		Navigator.face(nav, seen.root.Position)
		AnimationController.setLookTarget(model, seen.root.Position)
		if brain.state == "Pursuing" and seen.player ~= target then
			target = seen.player
			closeTime = 0
		end
	end

	local nearest = math.huge
	local nearestPosition: Vector3? = nil
	for _, entry in living do
		local distance = (entry.root.Position - nav.position).Magnitude
		if distance < nearest then
			nearest = distance
			nearestPosition = entry.root.Position
		end
	end

	-- Sound from NoiseService.
	local noise = pendingNoise
	pendingNoise = nil
	local sawIntruder = noise ~= nil and brain.state ~= "Pursuing"
	if sawIntruder and noise then
		lastKnown = noise
	end

	-- Coming out needs a fair place to appear.
	local interval = settings.VisitInterval
	local wake = interval ~= nil and os.clock() - lastEncounter >= interval
	if not present then
		appearPoint = nil
		local interest = noise or nearestPosition
		if interest and (sawIntruder or wake) and brain.cooldown <= 0 and #living > 0 then
			appearPoint = requestAppearance(
				interest,
				if sawIntruder then "it detected an intruder" else "a patrol"
			)
		end
	end

	-- Catching: the target has to stay within reach, in view, in restricted zone, for a moment.
	local caught = false
	if
		brain.state == "Pursuing"
		and not Brain.isWarning(brain)
		and seen
		and seen.player == target
		and seen.inRestrictedZone
	then
		closeTime = if seen.distance <= WardenConfig.CatchDistance then closeTime + dt else 0
		caught = closeTime >= WardenConfig.CatchTime
	else
		closeTime = 0
	end
	if caught and target then
		catch(target)
	end

	local previous: Brain.State = brain.state
	local state: Brain.State = Brain.update(brain, dt, {
		playersPresent = #living > 0,
		canAppear = appearPoint ~= nil,
		sawIntruder = sawIntruder,
		wakeRequested = wake,
		seesTarget = seen ~= nil,
		targetDistance = if seen then seen.distance else math.huge,
		inRestrictedZone = if seen then seen.inRestrictedZone else false,
		nearestDistance = nearest,
		arrived = Navigator.hasArrived(nav),
		pathFailed = nav.failed,
		pursuitArmed = settings.Pursues,
		caught = caught,
	})
	if state ~= previous then
		onEnter(state, previous, seen)
	end

	if state == "Searching" then
		if Navigator.hasArrived(nav) or nav.failed then
			nextSearchPoint()
		end
	elseif state == "Pursuing" and not Brain.isWarning(brain) then
		local now = os.clock()
		if lastKnown and now >= nextRepath then
			nextRepath = now + REPATH_INTERVAL
			walkTo(lastKnown)
		end
	elseif state == "Patrolling" and nearestPosition then
		Navigator.face(nav, nearestPosition)
		Body.pulseGlow(model, 0.5)
	elseif state == "Disappearing" then
		Body.setTransparency(model, math.clamp(brain.stateTime / WardenConfig.FadeTime, 0, 1))
	end

	updateDread()
end

local function move(dt: number)
	local state = brain.state
	if state == "Dormant" then
		return
	end
	if state == "Investigating" or state == "Searching" then
		Navigator.step(nav, dt, WardenConfig.WalkSpeed)
		if nav.hasRoute then
			AnimationController.setState(model, "Walking")
			footstepTimer += dt
			if footstepTimer >= FOOTSTEP_INTERVAL_WALK then
				footstepTimer = 0
				AudioService.onWardenFootstep(nav.position)
				AudioService.onWardenArmorClank(nav.position)
			end
		end
	elseif state == "Pursuing" and not Brain.isWarning(brain) then
		Navigator.step(nav, dt, settings.PursueSpeed)
		AnimationController.setState(model, "Running")
		footstepTimer += dt
		if footstepTimer >= FOOTSTEP_INTERVAL_RUN then
			footstepTimer = 0
			AudioService.onWardenFootstep(nav.position)
			AudioService.onWardenArmorClank(nav.position)
		end
	elseif state == "Patrolling" then
		AnimationController.setState(model, "Patrolling")
		footstepTimer += dt
		if footstepTimer >= FOOTSTEP_INTERVAL_WALK then
			footstepTimer = 0
			AudioService.onWardenPatrol(nav.position)
			AudioService.onWardenArmorClank(nav.position)
		end
	end
	place()
end

-- Raises the escalation stage to `stage` ("Aware", "Hunting", "Hostile", "FinalPursuit").
function WardenAI.setStage(stage: string)
	local steps = Escalation.advanceTo(escalation, stage, function(from, to)
		log:info(`Escalation: {string.upper(from)} -> {string.upper(to)}`)
	end)
	if steps == 0 then
		return
	end
	local current = Escalation.stage(escalation)
	settings = WardenConfig.Stages[current]
	Brain.tune(
		brain,
		{ LoseIntruderTime = settings.LoseIntruderTime, EncounterCooldown = settings.Cooldown }
	)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, current)

	Brain.clearCooldown(brain)
	local interval = settings.VisitInterval
	if interval then
		lastEncounter = os.clock() - interval * 0.6
	end
end

function WardenAI.getStage(): Escalation.Stage
	return Escalation.stage(escalation)
end

function WardenAI.getStageSettings(): WardenConfig.StageSettings
	return settings
end

function WardenAI.shutdown()
	running = false
end

function WardenAI.stageSighting(position: Vector3, seconds: number, fleeDistance: number): boolean
	log:info(`Spawn requested (scripted sighting) in {roomAt(position)}`)
	if not WardenConfig.Enabled then
		log:info("Spawn failed: WardenConfig.Enabled is false")
		return false
	elseif brain.state ~= "Dormant" then
		log:info(`Spawn failed: it is already in the world ({brain.state})`)
		return false
	end
	appearAt(Senses.ground(position))
	Brain.stage(brain, seconds, fleeDistance)
	log:info("State: Dormant -> Patrolling (scripted sighting)")
	AudioService.onDistantMetal(position)
	Body.pulseGlow(model, 2)
	return true
end

function WardenAI.getState(): Brain.State
	return brain.state
end

function WardenAI.Start(_self: any)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, Escalation.stage(escalation))

	NoiseService.heard:Connect(function(position: Vector3, radius: number)
		local audible = if brain.state == "Dormant"
			then radius >= settings.WakeProximity * 2
			else (position - nav.position).Magnitude <= radius
		if audible then
			pendingNoise = position
		end
	end)

	WorldService.onReady(function()
		local points = #Senses.vantagePoints()
		if points == 0 then
			log:warn(
				"Spawn failed: the map has no TLS_CopyVantage markers, so it has nowhere to appear. "
					.. "Regenerate the map (docs/MAP_GENERATOR.md)."
			)
		else
			log:info(
				`AI initialized: {points} observation points, stage {Escalation.stage(escalation)}`
			)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		thinkTimer += dt
		if thinkTimer >= THINK_INTERVAL then
			think(thinkTimer)
			thinkTimer = 0
		end
		move(dt)
	end)
end

return WardenAI
