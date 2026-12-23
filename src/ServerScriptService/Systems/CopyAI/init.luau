--!strict
-- THE COPY: a server-controlled entity in the world. This module connects its parts:
--   Brain       decides which state it is in (pure rules, unit tested)
--   Escalation  how angry it is; set by mission progress, forward only
--   Senses      what it can see, and where it may appear
--   Navigator   walking along the floor
--   Body        the placeholder model
--
-- There is exactly one entity for the whole server: one model, created once, moved in and
-- out of the world. Other systems talk to it only through noise (NoiseService) and the few
-- functions at the bottom of this file. Clients never control it; they see the replicated
-- model and a per-player "dread" value that drives screen interference.
--
-- Every appearance, refusal to appear and stage change is logged as [TLS:THE_COPY].

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CopyConfig = require(ReplicatedStorage.Config.CopyConfig)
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
local SEARCH_RADIUS = 70
local SIGHTING_REPORT_INTERVAL = 1
-- A refused appearance is retried every think; say why at most this often.
local FAILURE_LOG_INTERVAL = 15
local DREAD_ATTRIBUTE = GameState.PlayerAttribute.Dread

-- PART C: Adaptive hunting tracking
local lastSeenPositions: { [Player]: Vector3 } = {}
local zoneVisitCounts: { [string]: number } = {}

local log = Logger.new("THE_COPY")

local CopyAI = {}
CopyAI.trapRequested = require(ReplicatedStorage.Shared.Signal).new()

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

local initialConfig: any = table.clone(CopyConfig)
for k, v in CopyConfig.Stages.Dormant do
	if type(v) == "number" and initialConfig[k] == nil then
		initialConfig[k] = v
	end
end
local brain = Brain.new(initialConfig)
local model: Model = Body.build()
-- Copy is ~6.5 studs tall (EYE_HEIGHT = 6.5), ~1.8 wide at shoulders
local COPY_AGENT = {
	AgentRadius = 1,
	AgentHeight = 7,
	AgentCanJump = false,
	WaypointSpacing = 6,
}
local COPY_SENSOR_HEIGHT = 6.5
local nav = Navigator.new(Vector3.zero, COPY_AGENT, COPY_SENSOR_HEIGHT)
local escalation = Escalation.new()
local settings: CopyConfig.StageSettings = CopyConfig.Stages.Dormant

local running = true
local lastEncounter = os.clock()
local lastFailureLog = 0

local pendingNoise: Vector3? = nil
local lastNoise: Vector3? = nil
local pendingDirectorOrder: { kind: string, target: Vector3, reason: string }? = nil
local lastDirectorReason: string? = nil
local lastSightingReport = 0
local appearPoint: Vector3? = nil
local target: Player? = nil
local lastKnown: Vector3? = nil
local searchQueue: { Vector3 } = {}
local closeTime = 0
local nextRepath = 0
local thinkTimer = 0

-- Footstep sound timers
local footstepTimer = 0
local FOOTSTEP_INTERVAL_WALK = 0.5
local FOOTSTEP_INTERVAL_RUN = 0.3

local function eye(): Vector3
	return nav.position + Vector3.new(0, Body.eyeHeight(model), 0)
end

local function roomAt(position: Vector3): string
	return WorldService.zoneAt(position + Vector3.new(0, 3, 0)) or "an unknown place"
end

local function place()
	model:PivotTo(CFrame.lookAt(nav.position, nav.position + nav.facing))
end

local function appearAt(point: Vector3)
	nav = Navigator.new(point, COPY_AGENT, COPY_SENSOR_HEIGHT)
	Body.setTransparency(model, 0)
	place()
	model.Parent = WorldService.runtimeFolder()
	-- Start animation
	AnimationController.start(model, "Copy")
	AnimationController.setState(model, "Idle")
	log:info(`Spawn successful: {roomAt(point)}`)
end

local function hide()
	-- Stop animation
	AnimationController.stop(model)
	-- Play disappear sound
	AudioService.onCopyDisappear(nav.position)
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
			dread = math.clamp(1 - distance / CopyConfig.DreadDistance, 0, 1)
			if brain.state == "Pursuing" and player == target then
				dread = math.max(dread, 0.6)
			end
		end
		setDread(player, dread)
	end
end

-- Places to check around the last known position: the position itself, then the nearest
-- observation points. PART C: Prioritize known hiding spots.
local function buildSearchQueue(origin: Vector3): { Vector3 }
	local points = Senses.vantagePoints()

	-- PART C: Sort by distance, but boost priority for known hiding spots
	table.sort(points, function(a, b)
		local aDist = (a - origin).Magnitude
		local bDist = (b - origin).Magnitude

		-- Check if these are known hiding spots (via zone)
		local aZone = WorldService.zoneAt(a + Vector3.new(0, 3, 0))
		local bZone = WorldService.zoneAt(b + Vector3.new(0, 3, 0))
		local aIsHiding = aZone and Brain.isKnownHidingSpot(brain, aZone)
		local bIsHiding = bZone and Brain.isKnownHidingSpot(brain, bZone)

		-- Hiding spots get priority (treated as closer)
		if aIsHiding and not bIsHiding then
			return true
		end
		if bIsHiding and not aIsHiding then
			return false
		end

		return aDist < bDist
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
	player:SetAttribute(require(ReplicatedStorage.Shared.GameState).Station.Cause, "THE COPY")
	log:info(`{player.Name} was caught`)
	NetService.fire("Effect", player, "Blackout", 3)
	AudioService.onCaught(player)
	notifyAll("warning.copy_player_taken", "warning", { player = player.DisplayName })
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0
		log:info(`{player.Name} was killed by THE COPY`)
	end
end

local function onEnter(state: Brain.State, previous: Brain.State, seen: Senses.Seen?)
	log:info(`State: {previous} -> {state}`)

	if previous == "Dormant" then
		appearAt(appearPoint or nav.position)
		-- Play presence sound when appearing from dormant
		AudioService.onCopyPresence(nav.position)
	end

	-- Map brain states to animation states
	local animationStateMap: { [Brain.State]: AnimationController.AnimationState } = {
		Dormant = "Idle",
		Observing = "Observing",
		Investigating = "Walking",
		Searching = "Searching",
		Pursuing = "Running",
		Disappearing = "Disappearing",
	}

	if state == "Dormant" then
		hide()
	else
		local animState: AnimationController.AnimationState = animationStateMap[state]
		if animState then
			AnimationController.setState(
				model,
				animState,
				if state == "Investigating" or state == "Pursuing" then lastKnown else nil
			)
		end
		if state == "Observing" then
			Navigator.stop(nav)
		elseif state == "Investigating" then
			walkTo(lastKnown or nav.position)
		elseif state == "Searching" then
			searchQueue = buildSearchQueue(lastKnown or nav.position)
			nextSearchPoint()
		elseif state == "Pursuing" then
			Navigator.stop(nav)
			closeTime = 0
			nextRepath = 0
			target = if seen then seen.player else nil
			if seen then
				lastKnown = seen.root.Position
				notifyPlayer(seen.player, "warning.copy_detected", "warning")
			end
			NetService.fireAll("Effect", "Interference", CopyConfig.ChaseWarningTime)
			AudioService.onCopyAlert(nav.position)
			local room = WorldService.zoneAt(nav.position + Vector3.new(0, 3, 0))
			if room then
				FacilityLights.flickerRooms({ room }, CopyConfig.ChaseWarningTime)
			end
			-- AnimationController.setState already called above for "Pursuing" -> "Running"
		end
	end
end

-- Finds a fair place to appear near `interest`, logging the request and any refusal.
local function requestAppearance(interest: Vector3, reason: string): Vector3?
	local point = Senses.pickAppearPoint(interest)
	local now = os.clock()
	if point then
		log:info(`Spawn requested ({reason}) near {roomAt(interest)}`)
	else
		MonsterDebug.absent("Copy", `no fair vantage point for {reason}`)
		if now - lastFailureLog >= FAILURE_LOG_INTERVAL then
			lastFailureLog = now
			log:info(
				`Spawn failed: {reason} near {roomAt(interest)}, but no observation point is both `
					.. `out of sight and at least {CopyConfig.MinAppearDistance} studs from every player. `
					.. "It will keep trying."
			)
		end
	end
	return point
end

local Hunt = require(ReplicatedStorage.Config.HuntConfig)
local function think(dt: number)
	local playing = running and CopyConfig.Enabled and SessionService.isPlaying()
	local living: { { player: Player, root: BasePart } } = {}
	if playing then
		living = Senses.livingPlayers()
	end
	local present = brain.state ~= "Dormant"

	-- Sight: keep the current target if it is still visible, otherwise the closest one.
	local seen: Senses.Seen? = nil
	if present and playing then
		for _, candidate in
			Senses.visiblePlayers(
				eye(),
				model,
				settings.DetectionScale
					* (Hunt.Threat[tostring(ReplicatedStorage:GetAttribute("TLS_Difficulty"))] or 1)
			)
		do
			if candidate.player == target then
				seen = candidate
				break
			elseif not seen or candidate.distance < seen.distance then
				seen = candidate
			end
		end
	end
	if seen then
		lastKnown = seen.root.Position
		-- PART C: Track player position for route prediction
		lastSeenPositions[seen.player] = seen.root.Position
		brain.lastTarget = seen.player
		brain.lastTargetPosition = seen.root.Position
		Brain.recordPosition(brain, seen.player, seen.root.Position)

		-- Track zone visits for hiding spot detection
		local zone = WorldService.zoneAt(seen.root.Position + Vector3.new(0, 3, 0))
		if zone then
			local count = (zoneVisitCounts[zone] or 0) + 1
			zoneVisitCounts[zone] = count
			Brain.recordHidingSpotVisit(brain, zone)
		end

		Navigator.face(nav, seen.root.Position)
		-- Set look target for animation
		AnimationController.setLookTarget(model, seen.root.Position)
		-- If the one it was chasing is out of sight, it turns on whoever it can see.
		if brain.state == "Pursuing" and seen.player ~= target then
			target = seen.player
			closeTime = 0
		end
	end
	if seen and os.clock() - lastSightingReport >= SIGHTING_REPORT_INTERVAL then
		lastSightingReport = os.clock()
		MonsterDirector.reportSighting("Copy", seen.player, seen.root.Position)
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

	-- Hearing.
	local directorOrder = pendingDirectorOrder
	pendingDirectorOrder = nil
	if directorOrder then
		lastDirectorReason = directorOrder.reason
	end
	local noise = pendingNoise
	pendingNoise = nil
	if directorOrder and (directorOrder.kind == "Investigate" or directorOrder.kind == "Herd") then
		noise = directorOrder.target
	end
	local heard = noise ~= nil and brain.state ~= "Pursuing"
	if heard and noise then
		lastKnown = noise
		lastNoise = noise
	end

	-- Coming out needs a fair place to appear.
	local interval = settings.VisitInterval
	local directorWatch = directorOrder ~= nil and directorOrder.kind == "Watch"
	local wake = (interval ~= nil and os.clock() - lastEncounter >= interval) or directorWatch
	if not present then
		appearPoint = nil
		local interest = if directorOrder then directorOrder.target else noise or nearestPosition
		if interest and (heard or wake) and brain.cooldown <= 0 and #living > 0 then
			local reason = if directorOrder
				then `director {directorOrder.kind}: {directorOrder.reason}`
				else if heard then "it heard something" else "a visit"
			appearPoint = requestAppearance(interest, reason)
		end
	end

	-- Catching: the target has to stay within reach, in view, for a moment.
	local caught = false
	if
		brain.state == "Pursuing"
		and not Brain.isWarning(brain)
		and seen
		and seen.player == target
	then
		closeTime = if seen.distance <= CopyConfig.CatchDistance then closeTime + dt else 0
		caught = closeTime >= CopyConfig.CatchTime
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
		noise = heard,
		wakeRequested = wake,
		seesTarget = seen ~= nil,
		targetDistance = if seen then seen.distance else math.huge,
		nearestDistance = nearest,
		arrived = Navigator.hasArrived(nav),
		pathFailed = nav.failed,
		pursuitArmed = settings.Pursues,
		caught = caught,
	})
	if state ~= previous then
		onEnter(state, previous, seen)
	end

	-- PART C: Adaptive hunting behavior during Searching and Pursuing
	if state == "Searching" then
		-- PART C: Proactive path prediction for interception
		if brain.lastTarget and settings.InterceptProbability > 0 then
			local predicted = Brain.predictPath(brain, brain.lastTarget)
			if predicted and math.random() < settings.InterceptProbability * 0.5 then
				brain.interceptTarget = predicted
			end
		end

		if Navigator.hasArrived(nav) or nav.failed then
			-- PART C: Try interception if we have a predicted path (from brain)
			local brainIntercept = brain.interceptTarget
			if
				brainIntercept
				and settings.InterceptProbability > 0
				and math.random() < settings.InterceptProbability
			then
				log:info("Intercepting predicted player path")
				walkTo(brainIntercept)
				brain.interceptTarget = nil
			else
				-- Enhanced: Prioritize known hiding spots in search queue
				nextSearchPoint()
			end
		end

		-- PART C: Try deception during search (more varied)
		if Brain.tryDeception(brain, settings) and target then
			log:info("Triggering deception event")
			local deceptionType = math.random(1, 3)
			if deceptionType == 1 then
				-- Fake distant metal sound
				AudioService.onDistantMetal(nav.position)
				NetService.fireAll("Effect", "Interference", 1.5)
			elseif deceptionType == 2 then
				-- Fake Copy presence sound (mimic itself)
				AudioService.onCopyPresence(nav.position)
				NetService.fireAll("Effect", "Interference", 2)
			else
				-- Fake light flicker
				local room = WorldService.zoneAt(nav.position + Vector3.new(0, 3, 0))
				if room then
					FacilityLights.flickerRooms({ room }, 1.5)
					NetService.fireAll("Effect", "Interference", 1.5)
				end
			end
		end

		-- PART C: Try trap activation during search
		if Brain.tryTrapActivation(brain, settings) then
			log:info("Activating environmental trap")
			CopyAI.trapRequested:Fire(nav.position)
		end
	elseif state == "Pursuing" and not Brain.isWarning(brain) then
		-- PART C: Proactive path prediction during pursuit
		if brain.lastTarget and settings.InterceptProbability > 0 then
			local predicted = Brain.predictPath(brain, brain.lastTarget)
			if predicted and math.random() < settings.InterceptProbability * 0.3 then
				brain.interceptTarget = predicted
			end
		end

		local now = os.clock()
		if lastKnown and now >= nextRepath then
			nextRepath = now + REPATH_INTERVAL

			-- PART C: Use reaction speed multiplier
			local reactionSpeed = Brain.getReactionSpeed(brain)
			local effectiveRepathInterval = REPATH_INTERVAL / reactionSpeed
			nextRepath = now + effectiveRepathInterval

			-- PART C: Try interception during pursuit (from brain)
			local brainIntercept = brain.interceptTarget
			if
				brainIntercept
				and settings.InterceptProbability > 0
				and math.random() < settings.InterceptProbability
			then
				log:info("Intercepting during pursuit")
				walkTo(brainIntercept)
				brain.interceptTarget = nil
			else
				walkTo(lastKnown)
			end
		end
	elseif state == "Observing" and nearestPosition then
		Navigator.face(nav, nearestPosition)
	elseif state == "Disappearing" then
		Body.setTransparency(model, math.clamp(brain.stateTime / CopyConfig.FadeTime, 0, 1))
	end

	updateDread()
	MonsterDebug.publish(model, {
		name = "Copy",
		state = brain.state,
		stage = Escalation.stage(escalation),
		target = lastKnown,
		lastKnown = lastKnown,
		lastNoise = lastNoise,
		order = MonsterDirector.lastOrderFor("Copy"),
		why = lastDirectorReason or `state={brain.state}`,
	})
end

local function move(dt: number)
	local state = brain.state
	if state == "Dormant" then
		return
	end
	if state == "Investigating" or state == "Searching" then
		Navigator.step(nav, dt, CopyConfig.WalkSpeed)
		-- Update animation to walking if moving
		if nav.hasRoute then
			AnimationController.setState(model, "Walking")
			-- Footstep sounds
			footstepTimer += dt
			if footstepTimer >= FOOTSTEP_INTERVAL_WALK then
				footstepTimer = 0
				AudioService.onCopyFootstep(nav.position, false)
			end
		end
	elseif state == "Pursuing" and not Brain.isWarning(brain) then
		-- PART B: Use reaction speed multiplier for more responsive pursuit at higher stages
		local reactionSpeed = Brain.getReactionSpeed(brain)
		Navigator.step(
			nav,
			dt,
			math.min(
				Hunt.SpeedCap,
				settings.PursueSpeed
					* reactionSpeed
					* (if brain.stateTime > Hunt.RageDuration then Hunt.RageBoost else 1)
			)
		)
		AnimationController.setState(model, "Running")
		-- Footstep sounds (faster)
		footstepTimer += dt
		if footstepTimer >= FOOTSTEP_INTERVAL_RUN then
			footstepTimer = 0
			AudioService.onCopyFootstep(nav.position, true)
		end
	elseif state == "Observing" then
		AnimationController.setState(model, "Observing")
	end
	place()
end

-- Raises the escalation stage to `stage` ("Aware", "Hunting", "Hostile", "FinalPursuit").
-- Stages are passed through one at a time and never go back; asking for the current or an
-- earlier stage does nothing.
function CopyAI.setStage(stage: string)
	local steps = Escalation.advanceTo(escalation, stage, function(from, to)
		log:info(`Escalation: {string.upper(from)} -> {string.upper(to)}`)
	end)
	if steps == 0 then
		return
	end
	local current = Escalation.stage(escalation)
	MonsterDirector.setCopyStage(current)
	settings = CopyConfig.Stages[current]
	Brain.tune(brain, {
		LoseSightTime = settings.LoseSightTime,
		EncounterCooldown = settings.Cooldown,
		ReacquisitionTime = settings.ReacquisitionTime,
		SearchPersistence = settings.SearchPersistence,
		ReactionSpeed = settings.ReactionSpeed,
		InterceptProbability = settings.InterceptProbability,
		DeceptionIntensity = settings.DeceptionIntensity,
		TrapActivationChance = settings.TrapActivationChance,
	})
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, current)

	-- Each escalation is felt soon: no leftover quiet time, and the next visit is near.
	Brain.clearCooldown(brain)
	local interval = settings.VisitInterval
	if interval then
		lastEncounter = os.clock() - interval * 0.6
	end
end

function CopyAI.getStage(): Escalation.Stage
	return Escalation.stage(escalation)
end

function CopyAI.getStageSettings(): CopyConfig.StageSettings
	return settings
end

-- Stops everything; it fades out if it is in the world.
local resistUntil = 0
function CopyAI.disrupt(p: Player): boolean
	local root = require(script.Parent.Parent.Services.PlayerService).getAliveRoot(p)
	if
		not root
		or not SessionService.isPlaying()
		or not model.Parent
		or brain.state == "Disappearing"
		or os.clock() < resistUntil
	then
		return false
	end
	if
		(root.Position - nav.position).Magnitude > 30
		or not Senses.clearLine(eye(), root.Position, model)
	then
		return false
	end
	resistUntil = os.clock() + Hunt.RestSeconds
	local previous: Brain.State = brain.state
	Brain.retreat(brain, Hunt.RestSeconds)
	onEnter("Disappearing", previous, nil)
	NetService.fireAll("Sound", "RadioStatic", nav.position)
	log:info("Radio countermeasure from " .. p.Name)
	return true
end
function CopyAI.shutdown()
	running = false
end

-- Scripted sighting: it stands at `position` watching, then vanishes after `seconds` or as
-- soon as a player comes within `fleeDistance`. Returns false if it is already out.
function CopyAI.stageSighting(position: Vector3, seconds: number, fleeDistance: number): boolean
	log:info(`Spawn requested (scripted sighting) in {roomAt(position)}`)
	if not CopyConfig.Enabled then
		log:info("Spawn failed: CopyConfig.Enabled is false")
		MonsterDebug.absent("Copy", "CopyConfig.Enabled is false")
		return false
	elseif brain.state ~= "Dormant" then
		log:info(`Spawn failed: it is already in the world ({brain.state})`)
		MonsterDebug.absent("Copy", `already in state {brain.state}`)
		return false
	end
	appearAt(Senses.ground(position))
	Brain.stage(brain, seconds, fleeDistance)
	log:info("State: Dormant -> Observing (scripted sighting)")
	AudioService.onCopyPresence(position)
	return true
end

function CopyAI.getState(): Brain.State
	return brain.state
end

function CopyAI.Start(_self: any)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, Escalation.stage(escalation))
	MonsterDirector.setCopyStage(Escalation.stage(escalation))
	MonsterDirector.register("Copy", {
		getPosition = function(): Vector3?
			return if model.Parent then nav.position else nil
		end,
		isBusy = function(): boolean
			return brain.state == "Pursuing" or closeTime > 0
		end,
		order = function(kind: string, directedTarget: Vector3, reason: string)
			if
				not SessionService.isPlaying()
				or not CopyConfig.Enabled
				or brain.state == "Pursuing"
			then
				return
			end
			-- Pursuit was already ruled out above, so an Investigate order always lands.
			local acceptsOrder = kind == "Investigate"
				or (
					(kind == "Watch" or kind == "Herd")
					and brain.state == "Dormant"
					and settings.VisitInterval ~= nil
				)
			if acceptsOrder then
				pendingDirectorOrder = { kind = kind, target = directedTarget, reason = reason }
			end
		end,
	})

	NoiseService.heard:Connect(function(position: Vector3, radius: number)
		-- While it is away it is not in the world: only something loud enough for the
		-- current stage draws it in. Once out, it hears whatever reaches where it stands.
		local audible = if brain.state == "Dormant"
			then radius >= settings.WakeNoiseRadius
			else (position - nav.position).Magnitude <= radius
		if audible then
			pendingNoise = position
		end
	end)

	WorldService.onReady(function()
		local points = #Senses.vantagePoints()
		if points == 0 then
			MonsterDebug.absent("Copy", "map has no TLS_CopyVantage points")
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
		if ReplicatedStorage:GetAttribute("TLS_ScenePaused") then
			return
		end
		thinkTimer += dt
		if thinkTimer >= THINK_INTERVAL then
			local elapsed = thinkTimer
			thinkTimer = 0
			think(elapsed)
		end
		move(dt)
	end)
end

return CopyAI
