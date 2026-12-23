--!strict
-- THE CRAWLER: a server-controlled vent-dwelling entity. Connects its parts:
--   Brain       decides which state it is in (pure rules, unit tested)
--   Escalation  how alert it is; set by mission progress, forward only
--   Senses      what it can sense through walls, and where it may appear
--   Navigator   walking along the floor (shared with CopyAI)
--   Body        the placeholder model
--
-- There is exactly one entity for the whole server. Other systems talk to it only
-- through noise (NoiseService) and the few functions at the bottom. Clients never
-- control it; they see the replicated model and a per-player "dread" value.
-- Every appearance, refusal and stage change is logged as [TLS:THE_CRAWLER].

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CrawlerConfig = require(ReplicatedStorage.Config.CrawlerConfig)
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
local SEARCH_RADIUS = 60
local FAILURE_LOG_INTERVAL = 15
local DREAD_ATTRIBUTE = GameState.PlayerAttribute.Dread

local log = Logger.new("THE_CRAWLER")

local CrawlerAI = {}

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

local brain = Brain.new(CrawlerConfig)
local model: Model = Body.build()
-- Crawler is ~1.8 studs tall (EYE_HEIGHT = 1.8), ~2.2 wide at body
local nav = Navigator.new(Vector3.zero)
local escalation = Escalation.new()
local settings: CrawlerConfig.StageSettings = CrawlerConfig.Stages.Dormant

local running = true
local lastEncounter = os.clock()
local lastFailureLog = 0

local pendingSense: Vector3? = nil
local pendingAmbush: Vector3? = nil
local lastNoise: Vector3? = nil
local lastDirectorReason: string? = nil
local lastSightingReport = 0
local appearPoint: Vector3? = nil
local target: Player? = nil
local lastKnown: Vector3? = nil
local searchQueue: { Vector3 } = {}
local closeTime = 0
local nextRepath = 0
local thinkTimer = 0

-- Footstep/crawl sound timers
local crawlSoundTimer = 0
local CRAWL_SOUND_INTERVAL = 0.4
local FAST_CRAWL_SOUND_INTERVAL = 0.25

local function sensor(): Vector3
	return nav.position + Vector3.new(0, Body.eyeHeight(model), 0)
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
	AnimationController.start(model, "Crawler")
	AnimationController.setState(model, "Idle")
	log:info(`Spawn successful: {roomAt(point)}`)
end

local function hide()
	-- Stop animation
	AnimationController.stop(model)
	AudioService.onCrawlerDisappear(nav.position)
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
			dread = math.clamp(1 - distance / CrawlerConfig.DreadDistance, 0, 1)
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
	player:SetAttribute(require(ReplicatedStorage.Shared.GameState).Station.Cause, "THE CRAWLER")
	log:info(`{player.Name} was caught by THE CRAWLER`)
	NetService.fire("Effect", player, "Blackout", 3)
	AudioService.onCaught(player)
	notifyAll("warning.crawler_player_taken", "warning", { player = player.DisplayName })
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0
		log:info(`{player.Name} was killed by THE CRAWLER`)
	end
end

local function onEnter(state: Brain.State, previous: Brain.State, sensed: Senses.Sensed?)
	log:info(`State: {previous} -> {state}`)

	if previous == "Dormant" then
		appearAt(appearPoint or nav.position)
		AudioService.onDistantMetal(nav.position)
		Body.pulseGlow(model, 1.5)
	end

	-- Map brain states to animation states
	if state == "Dormant" then
		hide()
	elseif state == "Lurking" then
		Navigator.stop(nav)
		AnimationController.setState(model, "Observing")
	elseif state == "Investigating" then
		walkTo(lastKnown or nav.position)
		AnimationController.setState(model, "Crawling", lastKnown)
	elseif state == "Searching" then
		searchQueue = buildSearchQueue(lastKnown or nav.position)
		nextSearchPoint()
		AnimationController.setState(model, "Searching")
	elseif state == "Pursuing" then
		Navigator.stop(nav)
		closeTime = 0
		nextRepath = 0
		target = if sensed then sensed.player else nil
		if sensed then
			lastKnown = sensed.root.Position
			notifyPlayer(sensed.player, "warning.crawler_senses", "warning")
		end
		NetService.fireAll("Effect", "Interference", CrawlerConfig.ChaseWarningTime)
		AudioService.onCopyAlert(nav.position)
		local room = WorldService.zoneAt(nav.position + Vector3.new(0, 3, 0))
		if room then
			FacilityLights.flickerRooms({ room }, CrawlerConfig.ChaseWarningTime)
		end
		AnimationController.setState(model, "FastCrawling", lastKnown)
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
				.. `out of sight and at least {CrawlerConfig.MinAppearDistance} studs from every player. `
				.. "It will keep trying."
		)
	end
	return point
end

local function think(dt: number)
	local playing = running and CrawlerConfig.Enabled and SessionService.isPlaying()
	local living: { { player: Player, root: BasePart } } = {}
	if playing then
		living = Senses.livingPlayers()
	end
	local ambushPoint = pendingAmbush
	pendingAmbush = nil
	if
		ambushPoint
		and playing
		and brain.state == "Dormant"
		and brain.cooldown <= 0
		and #living > 0
	then
		local point = Senses.ground(ambushPoint)
		if Senses.isFairAppearanceAt(point) then
			appearAt(point)
			Brain.stage(brain, CrawlerConfig.LurkDuration, CrawlerConfig.LurkFleeDistance)
			AnimationController.setState(model, "Observing")
			lastDirectorReason = "director ambush at a hidden vent"
			AudioService.onCrawlerEmerge(point)
			log:info("Director ambush accepted at a fair vent point")
		else
			MonsterDebug.absent("Crawler", "director vent is visible or too close to a player")
		end
	end
	local present = brain.state ~= "Dormant"

	-- Sensing: keep the current target if it is still sensed, otherwise the closest one.
	local sensed: Senses.Sensed? = nil
	if present and playing then
		for _, candidate in
			Senses.sensedPlayers(
				sensor(),
				model,
				settings.VentSenseRange / CrawlerConfig.VentSenseDistance
			)
		do
			if candidate.player == target then
				sensed = candidate
				break
			elseif not sensed or candidate.distance < sensed.distance then
				sensed = candidate
			end
		end
	end
	if sensed then
		lastKnown = sensed.root.Position
		if os.clock() - lastSightingReport >= 1 then
			lastSightingReport = os.clock()
			MonsterDirector.reportSighting("Crawler", sensed.player, sensed.root.Position)
		end
		Navigator.face(nav, sensed.root.Position)
		AnimationController.setLookTarget(model, sensed.root.Position)
		if brain.state == "Pursuing" and sensed.player ~= target then
			target = sensed.player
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

	-- Sound from NoiseService triggers vent sense.
	local noise = pendingSense
	pendingSense = nil
	local sensedMovement = noise ~= nil and brain.state ~= "Pursuing"
	if sensedMovement and noise then
		lastKnown = noise
		lastNoise = noise
	end

	-- Coming out needs a fair place to appear.
	local interval = settings.VisitInterval
	local wake = interval ~= nil and os.clock() - lastEncounter >= interval
	if not present then
		appearPoint = nil
		local interest = noise or nearestPosition
		if interest and (sensedMovement or wake) and brain.cooldown <= 0 and #living > 0 then
			appearPoint = requestAppearance(
				interest,
				if sensedMovement then "it sensed movement" else "a visit"
			)
		end
	end

	-- Catching: the target has to stay within reach, sensed, for a moment.
	local caught = false
	if
		brain.state == "Pursuing"
		and not Brain.isWarning(brain)
		and sensed
		and sensed.player == target
	then
		closeTime = if sensed.distance <= CrawlerConfig.CatchDistance then closeTime + dt else 0
		caught = closeTime >= CrawlerConfig.CatchTime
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
		sensedMovement = sensedMovement,
		wakeRequested = wake,
		sensesTarget = sensed ~= nil,
		targetDistance = if sensed then sensed.distance else math.huge,
		nearestDistance = nearest,
		arrived = Navigator.hasArrived(nav),
		pathFailed = nav.failed,
		pursuitArmed = settings.Pursues,
		caught = caught,
	})
	if state ~= previous then
		onEnter(state, previous, sensed)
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
	elseif state == "Lurking" and nearestPosition then
		Navigator.face(nav, nearestPosition)
		Body.pulseGlow(model, 0.5)
	elseif state == "Disappearing" then
		Body.setTransparency(model, math.clamp(brain.stateTime / CrawlerConfig.FadeTime, 0, 1))
	end

	updateDread()
	MonsterDebug.publish(model, {
		name = "Crawler",
		state = brain.state,
		stage = Escalation.stage(escalation),
		target = lastKnown,
		lastKnown = lastKnown,
		lastNoise = lastNoise,
		order = MonsterDirector.lastOrderFor("Crawler"),
		why = lastDirectorReason or `state={brain.state}`,
	})
end

local function move(dt: number)
	local state = brain.state
	if state == "Dormant" then
		return
	end
	if state == "Investigating" or state == "Searching" then
		Navigator.step(nav, dt, CrawlerConfig.WalkSpeed)
		if nav.hasRoute then
			AnimationController.setState(model, "Crawling")
			crawlSoundTimer += dt
			if crawlSoundTimer >= CRAWL_SOUND_INTERVAL then
				crawlSoundTimer = 0
				AudioService.onCrawlerCrawl(nav.position, false)
				-- Occasional scrape sound
				if math.random() < 0.3 then
					AudioService.onCrawlerScrape(nav.position)
				end
			end
		end
	elseif state == "Pursuing" and not Brain.isWarning(brain) then
		Navigator.step(nav, dt, settings.PursueSpeed)
		AnimationController.setState(model, "FastCrawling")
		crawlSoundTimer += dt
		if crawlSoundTimer >= FAST_CRAWL_SOUND_INTERVAL then
			crawlSoundTimer = 0
			AudioService.onCrawlerCrawl(nav.position, true)
		end
	elseif state == "Lurking" then
		AnimationController.setState(model, "Observing")
		-- Ambush preparation sound occasionally
		if math.random() < 0.01 then
			AudioService.onCrawlerAmbush(nav.position)
		end
	end
	place()
end

-- Raises the escalation stage to `stage` ("Aware", "Hunting", "Hostile", "FinalPursuit").
function CrawlerAI.setStage(stage: string)
	local steps = Escalation.advanceTo(escalation, stage, function(from, to)
		log:info(`Escalation: {string.upper(from)} -> {string.upper(to)}`)
	end)
	if steps == 0 then
		return
	end
	local current = Escalation.stage(escalation)
	settings = CrawlerConfig.Stages[current]
	Brain.tune(
		brain,
		{ LoseContactTime = settings.LoseContactTime, EncounterCooldown = settings.Cooldown }
	)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, current)

	Brain.clearCooldown(brain)
	local interval = settings.VisitInterval
	if interval then
		lastEncounter = os.clock() - interval * 0.6
	end
end

function CrawlerAI.getStage(): Escalation.Stage
	return Escalation.stage(escalation)
end

function CrawlerAI.getStageSettings(): CrawlerConfig.StageSettings
	return settings
end

function CrawlerAI.shutdown()
	running = false
end

function CrawlerAI.stageSighting(position: Vector3, seconds: number, fleeDistance: number): boolean
	log:info(`Spawn requested (scripted sighting) in {roomAt(position)}`)
	if not CrawlerConfig.Enabled then
		log:info("Spawn failed: CrawlerConfig.Enabled is false")
		return false
	elseif brain.state ~= "Dormant" then
		log:info(`Spawn failed: it is already in the world ({brain.state})`)
		return false
	end
	appearAt(Senses.ground(position))
	Brain.stage(brain, seconds, fleeDistance)
	log:info("State: Dormant -> Lurking (scripted sighting)")
	AudioService.onDistantMetal(position)
	Body.pulseGlow(model, 2)
	return true
end

function CrawlerAI.getState(): Brain.State
	return brain.state
end

function CrawlerAI.Start(_self: any)
	ReplicatedStorage:SetAttribute(GameState.COPY_STAGE_ATTRIBUTE, Escalation.stage(escalation))
	MonsterDirector.register("Crawler", {
		getPosition = function(): Vector3?
			return if model.Parent then nav.position else nil
		end,
		isBusy = function(): boolean
			return brain.state == "Pursuing" or closeTime > 0
		end,
		order = function(kind: string, directedTarget: Vector3, reason: string)
			if
				not SessionService.isPlaying()
				or not CrawlerConfig.Enabled
				or brain.state == "Pursuing"
			then
				return
			end
			if kind == "Investigate" then
				pendingSense = directedTarget
				lastDirectorReason = reason
			elseif kind == "Ambush" and brain.state == "Dormant" then
				pendingAmbush = directedTarget
				lastDirectorReason = reason
			end
		end,
	})

	NoiseService.heard:Connect(function(position: Vector3, radius: number)
		local audible = if brain.state == "Dormant"
			then radius >= settings.WakeProximity * 3
			else (position - nav.position).Magnitude <= radius
		if audible then
			pendingSense = position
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

return CrawlerAI
