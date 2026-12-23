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
local Body = require(script.Body)
local Brain = require(script.Brain)
local Escalation = require(script.Escalation)
local Navigator = require(script.Navigator)
local Senses = require(script.Senses)
local AudioService = require(script.Parent.AudioService)
local AnimationController = require(script.Parent.AnimationController)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)
local MonsterDirector = require(script.Parent.MonsterDirector)
local MonsterDebug = require(script.Parent.MonsterDebug)

local THINK_INTERVAL = 0.1
local REPATH_INTERVAL = 0.6
local SEARCH_RADIUS = 80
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
	MaxPursuitDuration = WardenConfig.PersistentMaxPursuitDuration,
	PatrolDuration = WardenConfig.PersistentPatrolDuration,
	PatrolFleeDistance = WardenConfig.PersistentPatrolFleeDistance,
	SearchDuration = WardenConfig.SearchDuration,
	InvestigateTimeout = WardenConfig.InvestigateTimeout,
	FadeTime = WardenConfig.FadeTime,
	EncounterCooldown = WardenConfig.EncounterCooldown,
	CatchCooldown = WardenConfig.CatchCooldown,
}

local brain = Brain.new(brainConfig)
local model: Model = Body.build()
local nav = Navigator.new(Vector3.zero)
local escalation = Escalation.new()
local settings: WardenConfig.StageSettings = WardenConfig.Stages.Dormant

local running = true
local pendingNoise: Vector3? = nil
local lastNoise: Vector3? = nil
local lastDirectorReason: string? = nil
local lastSightingReport = 0
local target: Player? = nil
local lastKnown: Vector3? = nil
local searchQueue: { Vector3 } = {}
local closeTime = 0
local nextRepath = 0
local thinkTimer = 0
local patrolPoints: { Vector3 } = {}
local lastPatrolPoint = 0
local nextPatrolAt = 0
local nextPatrolStartRetry = 0
local scriptedDestination: Vector3? = nil
local scriptedHoldDuration = 0
local scriptedHoldUntil: number? = nil

-- Footstep sound timers
local footstepTimer = 0
local FOOTSTEP_INTERVAL_WALK = 0.7
local FOOTSTEP_INTERVAL_RUN = 0.4

local function eye(): Vector3
	return nav.position + Vector3.new(0, Body.eyeHeight(model), 0)
end

local function roomAt(position: Vector3): string
	return WorldService.zoneAt(position + Vector3.new(0, 3, 0)) or "an unknown place"
end

local function place()
	model:PivotTo(CFrame.lookAt(nav.position, nav.position + nav.facing))
end

local function chooseStartPoint(): Vector3?
	patrolPoints = Senses.vantagePoints()
	if #patrolPoints == 0 then
		return nil
	end

	local living = Senses.livingPlayers()
	local bestPoint = patrolPoints[1]
	local bestScore = -math.huge
	local foundSafePoint = false
	for index, point in patrolPoints do
		local score = if #living == 0
			then (if Senses.inRestrictedZone(point) then 1000 else 0) - index
			else math.huge
		local safe = true
		for _, entry in living do
			local distance = (entry.root.Position - point).Magnitude
			local head = entry.root.Position + Vector3.new(0, 1.5, 0)
			local chest = point + Vector3.new(0, 4, 0)
			if distance < WardenConfig.MinAppearDistance or Senses.clearLine(head, chest, nil) then
				safe = false
				break
			end
			score = math.min(score, distance)
		end
		if safe and score > bestScore then
			bestPoint = point
			bestScore = score
			foundSafePoint = true
		end
	end
	return if foundSafePoint then bestPoint else nil
end

local function startPersistentPatrol(): boolean
	if model:IsDescendantOf(game) then
		return true
	end
	local point = chooseStartPoint()
	if not point then
		log:info("Patrol waiting: no authored point is safely out of the players' sight")
		return false
	end

	nav = Navigator.new(point)
	for index, candidate in patrolPoints do
		if (candidate - point).Magnitude < 0.1 then
			lastPatrolPoint = index
			break
		end
	end
	Body.setTransparency(model, 0)
	place()
	model.Parent = WorldService.runtimeFolder()
	Brain.stage(
		brain,
		WardenConfig.PersistentPatrolDuration,
		WardenConfig.PersistentPatrolFleeDistance
	)
	AnimationController.start(model, "Warden")
	AnimationController.setState(model, "Idle")
	nextPatrolAt = os.clock() + 1
	log:info(`Persistent patrol started in {roomAt(point)}`)
	return true
end

local function walkTo(point: Vector3): boolean
	return Navigator.goTo(nav, Senses.ground(point), { model })
end

local function choosePatrolIndex(): number?
	local bestIndex: number? = nil
	local bestDistance = math.huge
	for index, point in patrolPoints do
		if #patrolPoints > 1 and index == lastPatrolPoint then
			continue
		end
		local distance = (point - nav.position).Magnitude
		if distance < bestDistance then
			bestDistance = distance
			bestIndex = index
		end
	end
	return bestIndex
end

local function updatePatrolRoute()
	if scriptedDestination then
		if nav.failed then
			log:warn(`Scripted patrol route failed near {roomAt(scriptedDestination)}`)
			scriptedDestination = nil
			scriptedHoldUntil = nil
		elseif not nav.hasRoute then
			if not scriptedHoldUntil then
				scriptedHoldUntil = os.clock() + scriptedHoldDuration
			elseif os.clock() >= scriptedHoldUntil then
				scriptedDestination = nil
				scriptedHoldUntil = nil
				nextPatrolAt = 0
			end
		end
		return
	end

	if nav.hasRoute or os.clock() < nextPatrolAt then
		return
	end
	local index = choosePatrolIndex()
	local point = index and patrolPoints[index]
	if point and walkTo(point) then
		lastPatrolPoint = index :: number
		nextPatrolAt = os.clock() + WardenConfig.PatrolPauseSeconds
	end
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
	if not require(script.Parent.ThreatRules).canTouch(player, nav.position, model) then
		return
	end
	player:SetAttribute(require(ReplicatedStorage.Shared.GameState).Station.Cause, "THE WARDEN")
	log:info(`{player.Name} was caught by THE WARDEN`)
	NetService.fire("Effect", player, "Blackout", 3)
	AudioService.onCaught(player)
	notifyAll("warning.warden_player_taken", "warning", { player = player.DisplayName })
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0
		log:info(`{player.Name} was killed by THE WARDEN`)
	end
end

local function onEnter(state: Brain.State, previous: Brain.State, seen: Senses.Seen?)
	if state ~= "Patrolling" then
		scriptedDestination = nil
		scriptedHoldUntil = nil
	end
	log:info(`State: {previous} -> {state}`)

	-- Map brain states to animation states
	if state == "Patrolling" then
		Navigator.stop(nav)
		target = nil
		closeTime = 0
		nextPatrolAt = os.clock() + WardenConfig.PatrolPauseSeconds
		AnimationController.setState(model, "Idle")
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
		AudioService.onWardenAlert(nav.position)
		local room = WorldService.zoneAt(nav.position + Vector3.new(0, 3, 0))
		if room then
			FacilityLights.flickerRooms({ room }, WardenConfig.ChaseWarningTime)
		end
		AnimationController.setState(model, "Running", lastKnown)
	end
end

local function think(dt: number)
	local playing = running and WardenConfig.Enabled and SessionService.isPlaying()
	local living: { { player: Player, root: BasePart } } = {}
	if playing then
		living = Senses.livingPlayers()
	end
	local present = brain.state ~= "Dormant"
	if
		not present
		and playing
		and Escalation.stage(escalation) ~= "Dormant"
		and os.clock() >= nextPatrolStartRetry
	then
		nextPatrolStartRetry = os.clock() + 5
		present = startPersistentPatrol()
	end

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
			-- Once the Warden is allowed to hunt, visible players are valid targets anywhere.
			if settings.Pursues then
				candidate.inRestrictedZone = true
			end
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
		if os.clock() - lastSightingReport >= 1 then
			lastSightingReport = os.clock()
			MonsterDirector.reportSighting("Warden", seen.player, seen.root.Position)
		end
		Navigator.face(nav, seen.root.Position)
		AnimationController.setLookTarget(model, seen.root.Position)
		if brain.state == "Pursuing" and seen.player ~= target then
			target = seen.player
			closeTime = 0
		end
	end

	-- Sound from NoiseService.
	local noise = pendingNoise
	pendingNoise = nil
	local sawIntruder = noise ~= nil and brain.state ~= "Pursuing"
	if sawIntruder and noise then
		lastKnown = noise
		lastNoise = noise
	end

	-- Catching: the target has to stay within reach and in view for a moment.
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
		playersPresent = #living > 0 or present,
		canAppear = false,
		sawIntruder = sawIntruder,
		wakeRequested = false,
		seesTarget = seen ~= nil,
		targetDistance = if seen then seen.distance else math.huge,
		inRestrictedZone = if seen then seen.inRestrictedZone else false,
		nearestDistance = math.huge,
		arrived = Navigator.hasArrived(nav),
		pathFailed = nav.failed,
		pursuitArmed = settings.Pursues,
		caught = caught,
	})
	if state == "Disappearing" then
		-- The legacy brain may request a fade after a long chase or a caught player.
		-- Keep the same in-world model and resume the authored patrol instead.
		Brain.stage(
			brain,
			WardenConfig.PersistentPatrolDuration,
			WardenConfig.PersistentPatrolFleeDistance
		)
		state = brain.state
		target = nil
		lastKnown = nil
		Navigator.stop(nav)
		scriptedDestination = nil
		scriptedHoldUntil = nil
		nextPatrolAt = os.clock() + WardenConfig.PatrolPauseSeconds
		log:info("Pursuit ended; returning to patrol without despawning")
	end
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
	elseif state == "Patrolling" then
		if seen then
			Navigator.face(nav, seen.root.Position)
			AnimationController.setLookTarget(model, seen.root.Position)
		end
		updatePatrolRoute()
	end

	updateDread()
	MonsterDebug.publish(model, {
		name = "Warden",
		state = brain.state,
		stage = Escalation.stage(escalation),
		target = scriptedDestination or lastKnown,
		lastKnown = lastKnown,
		lastNoise = lastNoise,
		order = MonsterDirector.lastOrderFor("Warden"),
		why = lastDirectorReason or `state={brain.state}`,
	})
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
		Navigator.step(nav, dt, WardenConfig.WalkSpeed)
		if nav.hasRoute then
			AnimationController.setState(model, "Walking")
			footstepTimer += dt
			if footstepTimer >= FOOTSTEP_INTERVAL_WALK then
				footstepTimer = 0
				AudioService.onWardenPatrol(nav.position)
				AudioService.onWardenArmorClank(nav.position)
			end
		else
			AnimationController.setState(model, "Idle")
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
	if brain.state == "Dormant" then
		startPersistentPatrol()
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

function WardenAI.stageSighting(position: Vector3, seconds: number, _fleeDistance: number): boolean
	log:info(`Scripted patrol route requested toward {roomAt(position)}`)
	if not WardenConfig.Enabled then
		log:info("Patrol route refused: WardenConfig.Enabled is false")
		return false
	elseif brain.state == "Dormant" or not model:IsDescendantOf(game) then
		log:info("Patrol route refused: the Warden has not entered the station yet")
		return false
	elseif brain.state == "Pursuing" then
		log:info("Patrol route deferred while the Warden is pursuing a player")
		return false
	end

	local destination = Senses.ground(position)
	Brain.stage(
		brain,
		WardenConfig.PersistentPatrolDuration,
		WardenConfig.PersistentPatrolFleeDistance
	)
	Navigator.stop(nav)
	target = nil
	lastKnown = nil
	scriptedDestination = destination
	scriptedHoldDuration = math.max(seconds, 0)
	scriptedHoldUntil = nil
	local routeStarted = walkTo(destination)
	if not routeStarted then
		scriptedDestination = nil
		log:warn(`Scripted patrol route could not reach {roomAt(destination)}`)
		return false
	end
	AnimationController.setState(model, "Walking", destination)
	AudioService.onDistantMetal(nav.position)
	Body.pulseGlow(model, 2)
	log:info(`Warden walking toward scripted sighting in {roomAt(destination)}`)
	return true
end

function WardenAI.getState(): Brain.State
	return brain.state
end

function WardenAI.Start(_self: any)
	log:info(`Body art source: {model:GetAttribute("ArtSource") or "CodeFallback"}`)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, Escalation.stage(escalation))
	MonsterDirector.register("Warden", {
		getPosition = function(): Vector3?
			return if model.Parent then nav.position else nil
		end,
		isBusy = function(): boolean
			return brain.state == "Pursuing" or closeTime > 0
		end,
		order = function(kind: string, directedTarget: Vector3, reason: string)
			if kind ~= "Investigate" or brain.state == "Pursuing" then
				return
			end
			pendingNoise = directedTarget
			lastDirectorReason = reason
		end,
	})
	local function beginPatrol(phase: GameState.Phase)
		if phase == GameState.Phase.Playing then
			log:info("Mission started: Warden patrol is active from the opening objective")
			WardenAI.setStage("Aware")
		end
	end
	SessionService.phaseChanged:Connect(beginPatrol)
	if SessionService.isPlaying() then
		beginPatrol(GameState.Phase.Playing)
	end

	NoiseService.heard:Connect(function(position: Vector3, radius: number)
		local audible = if brain.state == "Dormant"
			then radius >= settings.WakeProximity * 2
			else (position - nav.position).Magnitude <= radius
		if audible then
			pendingNoise = position
			lastNoise = position
		end
	end)

	WorldService.onReady(function()
		patrolPoints = Senses.vantagePoints()
		local points = #patrolPoints
		if points == 0 then
			log:warn(
				"Patrol unavailable: the map has no TLS_CopyVantage markers for navigation. "
					.. "Regenerate the map (docs/MAP_GENERATOR.md)."
			)
		else
			log:info(`AI initialized: {points} patrol points, stage {Escalation.stage(escalation)}`)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		if ReplicatedStorage:GetAttribute("TLS_ScenePaused") then
			return
		end
		thinkTimer += dt
		if thinkTimer >= THINK_INTERVAL then
			think(thinkTimer)
			thinkTimer = 0
		end
		move(dt)
	end)
end

return WardenAI
