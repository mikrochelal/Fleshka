--!strict
-- THE COPY's decision making: a small state machine with no Roblox API, so its rules are
-- unit tested (tests/copy.luau). It is fed what the entity perceives and answers with the
-- state it should be in; moving the body and sensing the world happen elsewhere.
--
--   Dormant        not in the world
--   Observing      standing still, watching
--   Investigating  walking to something it heard
--   Searching      checking places near where it last saw or heard something
--   Pursuing       chasing one player (after a short warning)
--   Disappearing   fading out
--
-- Fairness built into the rules: it only appears when a hidden, distant spot exists; it
-- needs continuous sight before reacting; a pursuit needs to be armed by the mission,
-- starts with a warning, ends when sight is lost and is always time limited; and every
-- encounter is followed by a cooldown.

export type State =
	"Dormant"
	| "Observing"
	| "Investigating"
	| "Searching"
	| "Pursuing"
	| "Disappearing"

export type Config = {
	AcquireTime: number,
	PursueStartDistance: number,
	ChaseWarningTime: number,
	LoseSightTime: number,
	MaxPursuitDuration: number,
	ObserveDuration: number,
	ObserveFleeDistance: number,
	SearchDuration: number,
	InvestigateTimeout: number,
	FadeTime: number,
	EncounterCooldown: number,
	CatchCooldown: number,
	-- PART B/C: Progressive aggression & adaptive hunting
	ReacquisitionTime: number,
	SearchPersistence: number,
	ReactionSpeed: number,
	InterceptProbability: number,
	DeceptionIntensity: number,
	TrapActivationChance: number,
}

export type Percept = {
	-- At least one living player is in the station and the mission is running.
	playersPresent: boolean,
	-- A spot exists where it can appear unseen and far enough from everyone.
	canAppear: boolean,
	-- It heard something this tick.
	noise: boolean,
	-- The director wants it to come and watch.
	wakeRequested: boolean,
	-- It can see a player right now, and how far that player is.
	seesTarget: boolean,
	targetDistance: number,
	-- Distance to the closest player, seen or not.
	nearestDistance: number,
	-- Its current walk finished, or could not be planned.
	arrived: boolean,
	pathFailed: boolean,
	-- The mission allows pursuits.
	pursuitArmed: boolean,
	-- It has just caught its target.
	caught: boolean,
}

export type Brain = {
	state: State,
	stateTime: number,
	seenTime: number,
	lostTime: number,
	cooldown: number,
	nextCooldown: number,
	observeLimit: number,
	fleeDistance: number,
	config: Config,
	-- The untuned configuration; `tune` always starts from it.
	base: Config,
	-- PART C: Adaptive hunting state
	lastTarget: Player?,
	lastTargetPosition: Vector3?,
	targetLostTime: number,
	routeMemory: { [Player]: { { position: Vector3, time: number } } },
	hidingSpotVisits: { [string]: number }, -- zone name -> visit count
	deceptionCooldown: number,
	trapCooldown: number,
	activeTraps: number,
	interceptTarget: Vector3?,
}

local Brain = {}

function Brain.new(config: Config): Brain
	-- Provide defaults for PART C fields if not present in config (they're per-stage in CopyConfig)
	local baseConfig = table.clone(config) :: any
	baseConfig.ReacquisitionTime = baseConfig.ReacquisitionTime or 2
	baseConfig.SearchPersistence = baseConfig.SearchPersistence or 8
	baseConfig.ReactionSpeed = baseConfig.ReactionSpeed or 1
	baseConfig.InterceptProbability = baseConfig.InterceptProbability or 0
	baseConfig.DeceptionIntensity = baseConfig.DeceptionIntensity or 0
	baseConfig.TrapActivationChance = baseConfig.TrapActivationChance or 0

	return {
		state = "Dormant",
		stateTime = 0,
		seenTime = 0,
		lostTime = 0,
		cooldown = 0,
		nextCooldown = baseConfig.EncounterCooldown,
		observeLimit = baseConfig.ObserveDuration,
		fleeDistance = baseConfig.ObserveFleeDistance,
		config = baseConfig,
		base = baseConfig,
		-- PART C: Adaptive hunting state
		lastTarget = nil,
		lastTargetPosition = nil,
		targetLostTime = 0,
		routeMemory = {},
		hidingSpotVisits = {},
		deceptionCooldown = 0,
		trapCooldown = 0,
		activeTraps = 0,
		interceptTarget = nil,
	}
end

local function enter(brain: Brain, state: State)
	brain.state = state
	brain.stateTime = 0
	if state == "Observing" then
		brain.observeLimit = brain.config.ObserveDuration
		brain.fleeDistance = brain.config.ObserveFleeDistance
	elseif state == "Pursuing" then
		brain.lostTime = 0
	end
end

-- Puts it straight into Observing for a scripted sighting with its own timing.
function Brain.retreat(brain: Brain, seconds: number)
	brain.nextCooldown = seconds
	enter(brain, "Disappearing")
end

function Brain.stage(brain: Brain, duration: number, fleeDistance: number)
	enter(brain, "Observing")
	brain.observeLimit = duration
	brain.fleeDistance = fleeDistance
	brain.seenTime = 0
end

-- Replaces some timing values (used by the escalation stages). Values not listed go back
-- to the original configuration.
function Brain.tune(brain: Brain, overrides: { [string]: number })
	local tuned = table.clone(brain.base) :: any
	for key, value in overrides do
		tuned[key] = value
	end
	brain.config = tuned
end

function Brain.clearCooldown(brain: Brain)
	brain.cooldown = 0
end

-- True during the stand-still warning at the start of a pursuit.
function Brain.isWarning(brain: Brain): boolean
	return brain.state == "Pursuing" and brain.stateTime < brain.config.ChaseWarningTime
end

function Brain.update(brain: Brain, dt: number, percept: Percept): State
	local config = brain.config
	brain.stateTime += dt

	-- Update adaptive hunting cooldowns
	brain.deceptionCooldown = math.max(0, brain.deceptionCooldown - dt)
	brain.trapCooldown = math.max(0, brain.trapCooldown - dt)

	if percept.seesTarget then
		brain.seenTime += dt
		brain.lostTime = 0
	else
		brain.seenTime = 0
		brain.lostTime += dt
	end

	local state = brain.state
	local acquired = brain.seenTime >= config.AcquireTime
	local canPursue = acquired
		and percept.pursuitArmed
		and percept.targetDistance <= config.PursueStartDistance

	if state == "Dormant" then
		brain.cooldown = math.max(0, brain.cooldown - dt)
		-- Clear adaptive state when dormant
		brain.lastTarget = nil
		brain.lastTargetPosition = nil
		brain.targetLostTime = 0
		brain.interceptTarget = nil
		if brain.cooldown <= 0 and percept.playersPresent and percept.canAppear then
			if percept.noise then
				enter(brain, "Investigating")
			elseif percept.wakeRequested then
				enter(brain, "Observing")
			end
		end
	elseif state == "Disappearing" then
		if brain.stateTime >= config.FadeTime then
			enter(brain, "Dormant")
			brain.cooldown = brain.nextCooldown
			brain.nextCooldown = config.EncounterCooldown
		end
	elseif not percept.playersPresent then
		enter(brain, "Disappearing")
	elseif state == "Observing" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif
			percept.nearestDistance < brain.fleeDistance or brain.stateTime > brain.observeLimit
		then
			enter(brain, "Disappearing")
		elseif percept.noise then
			enter(brain, "Investigating")
		end
	elseif state == "Investigating" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			-- Not allowed to chase yet: it stops and stares instead.
			enter(brain, "Observing")
		elseif
			percept.arrived
			or percept.pathFailed
			or brain.stateTime > config.InvestigateTimeout
		then
			enter(brain, "Searching")
		end
	elseif state == "Searching" then
		-- PART C: Extended search persistence based on escalation stage
		local effectiveSearchDuration = config.SearchDuration + config.SearchPersistence
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			enter(brain, "Observing")
		elseif brain.stateTime > effectiveSearchDuration then
			enter(brain, "Disappearing")
		end
	elseif state == "Pursuing" then
		if percept.caught then
			brain.nextCooldown = config.CatchCooldown
			enter(brain, "Disappearing")
		elseif brain.stateTime > config.MaxPursuitDuration then
			enter(brain, "Disappearing")
		elseif brain.lostTime > config.LoseSightTime then
			-- PART C: Reacquisition logic - try to intercept predicted path
			brain.targetLostTime = os.clock()
			if brain.lastTarget and config.InterceptProbability > 0 then
				-- Set intercept target for Navigator to use
				brain.interceptTarget = brain.lastTargetPosition
			end
			enter(brain, "Searching")
		end
	end

	return brain.state
end

-- PART C: Adaptive hunting helper functions

-- Records a player's position for route prediction
function Brain.recordPosition(brain: Brain, player: Player, position: Vector3)
	local maxMemory = 10 -- CopyConfig.AdaptiveHunting.MaxRouteMemory
	local now = os.clock()
	local memory = brain.routeMemory[player]
	if not memory then
		memory = {}
		brain.routeMemory[player] = memory
	end
	table.insert(memory, { position = position, time = now })
	-- Keep only recent entries
	while #memory > maxMemory do
		table.remove(memory, 1)
	end
	-- Remove old entries (older than threshold)
	local threshold = now - 120 -- CopyConfig.AdaptiveHunting.RouteRepeatThreshold
	local i = 1
	while i <= #memory do
		if memory[i].time < threshold then
			table.remove(memory, i)
		else
			i += 1
		end
	end
end

-- Predicts where a player might go based on their movement history
function Brain.predictPath(brain: Brain, player: Player): Vector3?
	local memory = brain.routeMemory[player]
	if not memory or #memory < 3 then
		return nil
	end
	-- Simple prediction: extrapolate from last two positions
	local last = memory[#memory]
	local prev = memory[#memory - 1]
	local direction = (last.position - prev.position).Unit
	if direction.Magnitude < 0.1 then
		return last.position
	end
	-- Predict 15 studs ahead
	return last.position + direction * 15
end

-- Records a visit to a hiding spot (zone)
function Brain.recordHidingSpotVisit(brain: Brain, zoneName: string)
	local count = (brain.hidingSpotVisits[zoneName] or 0) + 1
	brain.hidingSpotVisits[zoneName] = count
end

-- Checks if a zone is a known hiding spot (visited multiple times)
function Brain.isKnownHidingSpot(brain: Brain, zoneName: string): boolean
	local threshold = 2 -- CopyConfig.AdaptiveHunting.HidingSpotMemoryThreshold
	return (brain.hidingSpotVisits[zoneName] or 0) >= threshold
end

-- Attempts to trigger a deception event (fake sounds, false appearances)
function Brain.tryDeception(brain: Brain, config: { DeceptionIntensity: number }): boolean
	if config.DeceptionIntensity <= 0 then
		return false
	end
	if brain.deceptionCooldown > 0 then
		return false
	end
	if math.random() > config.DeceptionIntensity then
		return false
	end
	brain.deceptionCooldown = 15 -- CopyConfig.AdaptiveHunting.DeceptionCooldown
	return true
end

-- Attempts to activate an environmental trap
function Brain.tryTrapActivation(brain: Brain, config: { TrapActivationChance: number }): boolean
	if config.TrapActivationChance <= 0 then
		return false
	end
	if brain.trapCooldown > 0 then
		return false
	end
	if brain.activeTraps >= 2 then -- CopyConfig.AdaptiveHunting.MaxActiveTraps
		return false
	end
	if math.random() > config.TrapActivationChance then
		return false
	end
	brain.trapCooldown = 30 -- CopyConfig.AdaptiveHunting.TrapCooldown
	brain.activeTraps += 1
	return true
end

-- Marks a trap as deactivated
function Brain.releaseTrap(brain: Brain)
	brain.activeTraps = math.max(0, brain.activeTraps - 1)
end

-- Gets the reaction speed multiplier for this stage
function Brain.getReactionSpeed(brain: Brain): number
	return brain.config.ReactionSpeed
end

return Brain
