--!strict
-- Scripted horror events and environmental disturbances. Manages all monsters:
-- THE COPY, THE LISTENER, THE CRAWLER, THE WARDEN.
-- Prevents simultaneous spawns, uses objective progression for escalation,
-- supports 1-4 players, prevents duplicates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CopyConfig = require(ReplicatedStorage.Config.CopyConfig)
local ListenerConfig = require(ReplicatedStorage.Config.ListenerConfig)
local CrawlerConfig = require(ReplicatedStorage.Config.CrawlerConfig)
local WardenConfig = require(ReplicatedStorage.Config.WardenConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local NetService = require(script.Parent.Parent.Services.NetService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local CopyAI = require(script.Parent.CopyAI)
local ListenerAI = require(script.Parent.ListenerAI)
local CrawlerAI = require(script.Parent.CrawlerAI)
local WardenAI = require(script.Parent.WardenAI)
local FacilityLights = require(script.Parent.FacilityLights)
local Senses = require(script.Parent.CopyAI.Senses)
local AudioService = require(script.Parent.AudioService)

local FLICKER_SECONDS = 2.4
local END_INSET = 6
local DISTURBANCE_SECONDS = 0.9
local DISTURBANCE_CHECK = 4
local SIGHTING_RETRY_SECONDS = 8
local SIGHTING_MAX_ATTEMPTS = 12

-- Minimum time between ANY monster spawns (prevents dogpiling).
local GLOBAL_SPAWN_COOLDOWN = 15
local lastGlobalSpawn = 0

local log = Logger.new("Horror")

local HorrorDirector = {}

-- Keep one state per monster across zone triggers and delayed retries.
type Sighting = {
	armed: boolean,
	played: boolean,
	busy: boolean,
	attempts: number,
	scheduled: thread?,
}

local function newSighting(): Sighting
	return { armed = false, played = false, busy = false, attempts = 0, scheduled = nil }
end

local copySighting = newSighting()
local listenerSighting = newSighting()
local crawlerSighting = newSighting()
local wardenSighting = newSighting()

local random = Random.new()

-- The end of the room's long axis that is farthest from every player.
local function farEnd(zone: BasePart): Vector3
	local size = zone.Size
	local alongX = size.X >= size.Z
	local reach = (if alongX then size.X else size.Z) / 2 - END_INSET
	local axis = if alongX then Vector3.new(reach, 0, 0) else Vector3.new(0, 0, reach)
	local floor = Vector3.new(0, -size.Y / 2, 0)

	local best, bestDistance = zone.CFrame:PointToWorldSpace(floor + axis), -1
	for _, sign in { 1, -1 } do
		local point = zone.CFrame:PointToWorldSpace(floor + axis * sign)
		local closest = math.huge
		for _, entry in Senses.livingPlayers() do
			closest = math.min(closest, (entry.root.Position - point).Magnitude)
		end
		if closest > bestDistance then
			best, bestDistance = point, closest
		end
	end
	return best
end

-- Check if enough time has passed since last global spawn.
local function canSpawnGlobally(): boolean
	return os.clock() - lastGlobalSpawn >= GLOBAL_SPAWN_COOLDOWN
end

-- Record a global spawn event.
local function recordGlobalSpawn()
	lastGlobalSpawn = os.clock()
end

-- Generic sighting player for any monster.
local function playSighting(
	monsterName: string,
	state: Sighting,
	config: any,
	aiModule: any,
	audioCue: string,
	sightingRoom: string
)
	-- Cancel any previously scheduled retry for this sighting
	local scheduled = state.scheduled
	if scheduled then
		if coroutine.status(scheduled) == "suspended" then
			task.cancel(scheduled)
		end
		state.scheduled = nil
	end

	if state.played or state.busy or not state.armed or not SessionService.isPlaying() then
		return
	end

	-- Include blocked attempts in the retry budget.
	state.attempts += 1
	if aiModule.getState() ~= "Dormant" then
		if state.attempts < SIGHTING_MAX_ATTEMPTS then
			state.scheduled = task.delay(SIGHTING_RETRY_SECONDS, function()
				state.scheduled = nil
				playSighting(monsterName, state, config, aiModule, audioCue, sightingRoom)
			end)
		else
			state.played = true
			log:warn(`{monsterName} sighting abandoned: monster already active`)
		end
		return
	end

	if not canSpawnGlobally() then
		-- Another monster spawned recently; retry shortly.
		if state.attempts < SIGHTING_MAX_ATTEMPTS then
			state.scheduled = task.delay(SIGHTING_RETRY_SECONDS, function()
				state.scheduled = nil
				playSighting(monsterName, state, config, aiModule, audioCue, sightingRoom)
			end)
		else
			state.played = true
			log:warn(`{monsterName} sighting abandoned: global cooldown exceeded max attempts`)
		end
		return
	end

	local room = sightingRoom
	local zone = WorldService.getZone(room)
	if not zone then
		state.played = true
		log:warn(`Room "{room}" not found; {monsterName} sighting was skipped`)
		return
	end

	state.busy = true
	log:info(`{monsterName} sighting (attempt {state.attempts})`)
	FacilityLights.flickerRooms({ room }, FLICKER_SECONDS)
	NetService.fireAll("Effect", "Interference", FLICKER_SECONDS)
	task.wait(FLICKER_SECONDS * 0.5)

	local appeared = SessionService.isPlaying()
		and aiModule.stageSighting(
			farEnd(zone),
			config.SightingDuration,
			config.SightingFleeDistance
		)
	state.busy = false
	if appeared then
		state.played = true
		state.armed = false
		recordGlobalSpawn()
	elseif state.attempts < SIGHTING_MAX_ATTEMPTS then
		state.scheduled = task.delay(SIGHTING_RETRY_SECONDS, function()
			state.scheduled = nil
			playSighting(monsterName, state, config, aiModule, audioCue, sightingRoom)
		end)
	else
		state.played = true
		log:warn(`{monsterName} sighting abandoned: max attempts reached`)
	end
end

-- Arms the COPY corridor sighting (triggered by radio objective).
function HorrorDirector.armCopySighting()
	if copySighting.armed or copySighting.played then
		return
	end
	copySighting.armed = true
	log:info("Copy corridor sighting armed")

	for _, entry in Senses.livingPlayers() do
		if WorldService.getPlayerZone(entry.player) == CopyConfig.SightingRoom then
			task.spawn(
				playSighting,
				"THE_COPY",
				copySighting,
				CopyConfig,
				CopyAI,
				"CopyPresence",
				CopyConfig.SightingRoom
			)
			return
		end
	end
	task.delay(CopyConfig.SightingFallbackSeconds, function()
		playSighting(
			"THE_COPY",
			copySighting,
			CopyConfig,
			CopyAI,
			"CopyPresence",
			CopyConfig.SightingRoom
		)
	end)
end

-- Arms the LISTENER sighting (triggered by power restoration).
function HorrorDirector.armListenerSighting()
	if listenerSighting.armed or listenerSighting.played then
		return
	end
	listenerSighting.armed = true
	log:info("Listener sighting armed")

	for _, entry in Senses.livingPlayers() do
		if WorldService.getPlayerZone(entry.player) == ListenerConfig.SightingRoom then
			task.spawn(
				playSighting,
				"THE_LISTENER",
				listenerSighting,
				ListenerConfig,
				ListenerAI,
				"CopyPresence",
				ListenerConfig.SightingRoom
			)
			return
		end
	end
	task.delay(ListenerConfig.SightingFallbackSeconds, function()
		playSighting(
			"THE_LISTENER",
			listenerSighting,
			ListenerConfig,
			ListenerAI,
			"CopyPresence",
			ListenerConfig.SightingRoom
		)
	end)
end

-- Arms the CRAWLER sighting (triggered by vent access).
function HorrorDirector.armCrawlerSighting()
	if crawlerSighting.armed or crawlerSighting.played then
		return
	end
	crawlerSighting.armed = true
	log:info("Crawler sighting armed")

	for _, entry in Senses.livingPlayers() do
		if WorldService.getPlayerZone(entry.player) == CrawlerConfig.SightingRoom then
			task.spawn(
				playSighting,
				"THE_CRAWLER",
				crawlerSighting,
				CrawlerConfig,
				CrawlerAI,
				"DistantMetal",
				CrawlerConfig.SightingRoom
			)
			return
		end
	end
	task.delay(CrawlerConfig.SightingFallbackSeconds, function()
		playSighting(
			"THE_CRAWLER",
			crawlerSighting,
			CrawlerConfig,
			CrawlerAI,
			"DistantMetal",
			CrawlerConfig.SightingRoom
		)
	end)
end

-- Arms the WARDEN sighting (triggered by restricted archive access).
function HorrorDirector.armWardenSighting()
	if wardenSighting.armed or wardenSighting.played then
		return
	end
	wardenSighting.armed = true
	log:info("Warden sighting armed")

	for _, entry in Senses.livingPlayers() do
		if WorldService.getPlayerZone(entry.player) == WardenConfig.SightingRoom then
			task.spawn(
				playSighting,
				"THE_WARDEN",
				wardenSighting,
				WardenConfig,
				WardenAI,
				"DistantMetal",
				WardenConfig.SightingRoom
			)
			return
		end
	end
	task.delay(WardenConfig.SightingFallbackSeconds, function()
		playSighting(
			"THE_WARDEN",
			wardenSighting,
			WardenConfig,
			WardenAI,
			"DistantMetal",
			WardenConfig.SightingRoom
		)
	end)
end

-- Generic disturbance function for any monster.
local function disturb(_monsterName: string, aiModule: any, audioCue: string)
	local living = Senses.livingPlayers()
	if #living == 0 then
		return
	end
	-- Only disturb if that monster is dormant and globally allowed.
	if aiModule.getState() ~= "Dormant" then
		return
	end
	if not canSpawnGlobally() then
		return
	end

	local entry = living[random:NextInteger(1, #living)]
	local room = WorldService.getPlayerZone(entry.player)
	if room then
		FacilityLights.flickerRooms({ room }, DISTURBANCE_SECONDS)
		if audioCue == "DistantMetal" then
			AudioService.onDistantMetal(entry.root.Position)
		elseif audioCue == "CopyPresence" then
			AudioService.onCopyPresence(entry.root.Position)
		end
		AudioService.onLightFlicker(entry.root.Position)
		recordGlobalSpawn()
	end
end

-- PART D: Environmental trap system
local activeTraps: { [string]: { position: Vector3, expiresAt: number, type: string } } = {}
local TRAP_COOLDOWN = 30
local TRAP_DURATION = 10
local lastTrapTrigger = 0

-- Trigger an environmental trap near a position
function HorrorDirector.triggerTrapNear(position: Vector3)
	local now = os.clock()
	if now - lastTrapTrigger < TRAP_COOLDOWN then
		return
	end

	-- Check max active traps
	local activeCount = 0
	for _, trap in activeTraps do
		if trap.expiresAt > now then
			activeCount += 1
		end
	end
	if activeCount >= 2 then
		return
	end

	lastTrapTrigger = now

	-- Pick a random trap type
	local trapTypes = {
		{ name = "LightFlicker", sound = "LightFlicker", effect = "Interference", duration = 2 },
		{ name = "PowerSurge", sound = "Machinery", effect = "Interference", duration = 3 },
		{ name = "DoorSlam", sound = "DoorClose", effect = "Interference", duration = 1.5 },
		{ name = "PipeBurst", sound = "DistantMetal", effect = "Interference", duration = 2.5 },
	}
	local trap = trapTypes[random:NextInteger(1, #trapTypes)]

	-- Play sound and effect
	AudioService.play(trap.sound, position)
	NetService.fireAll("Effect", trap.effect, trap.duration)

	-- Record active trap
	local trapId = `{trap.name}_{now}`
	activeTraps[trapId] = {
		position = position,
		expiresAt = now + TRAP_DURATION,
		type = trap.name,
	}

	-- Clean up after duration
	task.delay(TRAP_DURATION, function()
		activeTraps[trapId] = nil
	end)

	log:info(`Environmental trap triggered: {trap.name} at {position}`)
end

-- Get active traps for debugging
function HorrorDirector.getActiveTraps()
	local now = os.clock()
	local active = {}
	for id, trap in activeTraps do
		if trap.expiresAt > now then
			table.insert(active, {
				id = id,
				position = trap.position,
				type = trap.type,
				timeLeft = trap.expiresAt - now,
			})
		end
	end
	return active
end

-- Objective-based escalation for all monsters.
local function onObjectiveCompleted(objectiveId: string)
	log:info(`Objective completed: {objectiveId} - updating monster escalations`)

	-- Map objectives to monster escalation stages.
	-- All monsters share the same escalation stages (Dormant -> Aware -> Hunting -> Hostile -> FinalPursuit).
	local escalationMap: { [string]: { string } } = {
		RestorePower = { "Aware" }, -- Power restored
		RestoreSystems = { "Hunting" }, -- Comms online
		TraceSignal = { "Hostile" }, -- Signal traced
		InvestigateRadio = { "Hunting" }, -- Radio investigated
		ReachCommCenter = { "FinalPursuit" }, -- Escape phase
	}

	local stages = escalationMap[objectiveId]
	if stages then
		for _, stage in stages do
			ListenerAI.setStage(stage)
			CrawlerAI.setStage(stage)
			WardenAI.setStage(stage)
		end
	end

	-- Arm specific sightings based on objectives.
	if objectiveId == "RestorePower" then
		HorrorDirector.armListenerSighting()
	elseif objectiveId == "InvestigateRadio" then
		HorrorDirector.armCrawlerSighting()
	elseif objectiveId == "TraceSignal" then
		HorrorDirector.armWardenSighting()
	elseif objectiveId == "RestoreSystems" then
		HorrorDirector.armCopySighting()
	end
end

function HorrorDirector.Start(_self: any)
	CopyAI.trapRequested:Connect(HorrorDirector.triggerTrapNear)
	WorldService.zoneEntered:Connect(function(_player: Player, room: string)
		if copySighting.armed and room == CopyConfig.SightingRoom then
			playSighting(
				"THE_COPY",
				copySighting,
				CopyConfig,
				CopyAI,
				"CopyPresence",
				CopyConfig.SightingRoom
			)
		elseif listenerSighting.armed and room == ListenerConfig.SightingRoom then
			playSighting(
				"THE_LISTENER",
				listenerSighting,
				ListenerConfig,
				ListenerAI,
				"CopyPresence",
				ListenerConfig.SightingRoom
			)
		elseif crawlerSighting.armed and room == CrawlerConfig.SightingRoom then
			playSighting(
				"THE_CRAWLER",
				crawlerSighting,
				CrawlerConfig,
				CrawlerAI,
				"DistantMetal",
				CrawlerConfig.SightingRoom
			)
		elseif wardenSighting.armed and room == WardenConfig.SightingRoom then
			playSighting(
				"THE_WARDEN",
				wardenSighting,
				WardenConfig,
				WardenAI,
				"DistantMetal",
				WardenConfig.SightingRoom
			)
		end
	end)

	-- Listen for objective completion to escalate all monsters.
	local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
	ObjectiveService.completed:Connect(onObjectiveCompleted)

	-- Runs for the lifetime of the server; cheap (one check every few seconds).
	local lastDisturbance = os.clock()
	while true do
		task.wait(DISTURBANCE_CHECK)
		if not SessionService.isPlaying() then
			continue
		end

		-- Get the minimum disturbance interval across all active monsters.
		local intervals: { number? } = {
			CopyAI.getStageSettings().DisturbanceInterval,
			ListenerAI.getStageSettings().DisturbanceInterval,
			CrawlerAI.getStageSettings().DisturbanceInterval,
			WardenAI.getStageSettings().DisturbanceInterval,
		}
		local minInterval: number? = nil
		for _, interval in intervals do
			if interval then
				if not minInterval or interval < minInterval then
					minInterval = interval
				end
			end
		end

		if minInterval and os.clock() - lastDisturbance >= minInterval then
			lastDisturbance = os.clock()
			-- Pick a random monster to disturb (weighted by which are dormant).
			local dormantMonsters = {}
			if CopyAI.getState() == "Dormant" then
				table.insert(dormantMonsters, "Copy")
			end
			if ListenerAI.getState() == "Dormant" then
				table.insert(dormantMonsters, "Listener")
			end
			if CrawlerAI.getState() == "Dormant" then
				table.insert(dormantMonsters, "Crawler")
			end
			if WardenAI.getState() == "Dormant" then
				table.insert(dormantMonsters, "Warden")
			end

			if #dormantMonsters > 0 then
				local pick = dormantMonsters[random:NextInteger(1, #dormantMonsters)]
				if pick == "Copy" then
					disturb("THE_COPY", CopyAI, "CopyPresence")
				elseif pick == "Listener" then
					disturb("THE_LISTENER", ListenerAI, "CopyPresence")
				elseif pick == "Crawler" then
					disturb("THE_CRAWLER", CrawlerAI, "DistantMetal")
				elseif pick == "Warden" then
					disturb("THE_WARDEN", WardenAI, "DistantMetal")
				end
			end
		end
	end
end

return HorrorDirector
