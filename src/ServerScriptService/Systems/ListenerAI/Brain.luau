--!strict
-- THE LISTENER's decision making: a state machine driven by sound. No Roblox API.
--
--   Dormant        not in the world
--   Listening      standing still, straining to hear
--   Investigating  moving toward a sound source
--   Searching      checking area near last sound
--   Pursuing       chasing a noisy player (after warning)
--   Disappearing   fading out

export type State =
	"Dormant"
	| "Listening"
	| "Investigating"
	| "Searching"
	| "Pursuing"
	| "Disappearing"

export type Config = {
	AcquireTime: number,
	PursueStartDistance: number,
	ChaseWarningTime: number,
	LoseSoundTime: number,
	MaxPursuitDuration: number,
	ListenDuration: number,
	ListenFleeDistance: number,
	SearchDuration: number,
	InvestigateTimeout: number,
	FadeTime: number,
	EncounterCooldown: number,
	CatchCooldown: number,
}

export type Percept = {
	playersPresent: boolean,
	canAppear: boolean,
	heardSound: boolean,
	wakeRequested: boolean,
	hearsTarget: boolean,
	targetDistance: number,
	targetSoundLevel: number,
	nearestDistance: number,
	arrived: boolean,
	pathFailed: boolean,
	pursuitArmed: boolean,
	caught: boolean,
}

export type Brain = {
	state: State,
	stateTime: number,
	heardTime: number,
	lostTime: number,
	cooldown: number,
	nextCooldown: number,
	listenLimit: number,
	fleeDistance: number,
	config: Config,
	base: Config,
}

local Brain = {}

function Brain.new(config: Config): Brain
	return {
		state = "Dormant",
		stateTime = 0,
		heardTime = 0,
		lostTime = 0,
		cooldown = 0,
		nextCooldown = config.EncounterCooldown,
		listenLimit = config.ListenDuration,
		fleeDistance = config.ListenFleeDistance,
		config = config,
		base = config,
	}
end

local function enter(brain: Brain, state: State)
	brain.state = state
	brain.stateTime = 0
	if state == "Listening" then
		brain.listenLimit = brain.config.ListenDuration
		brain.fleeDistance = brain.config.ListenFleeDistance
	elseif state == "Pursuing" then
		brain.lostTime = 0
	end
end

function Brain.stage(brain: Brain, duration: number, fleeDistance: number)
	enter(brain, "Listening")
	brain.listenLimit = duration
	brain.fleeDistance = fleeDistance
	brain.heardTime = 0
end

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

function Brain.isWarning(brain: Brain): boolean
	return brain.state == "Pursuing" and brain.stateTime < brain.config.ChaseWarningTime
end

function Brain.update(brain: Brain, dt: number, percept: Percept): State
	local config = brain.config
	brain.stateTime += dt
	if percept.hearsTarget then
		brain.heardTime += dt
		brain.lostTime = 0
	else
		brain.heardTime = 0
		brain.lostTime += dt
	end

	local state = brain.state
	local acquired = brain.heardTime >= config.AcquireTime
	local canPursue = acquired
		and percept.pursuitArmed
		and percept.targetDistance <= config.PursueStartDistance

	if state == "Dormant" then
		brain.cooldown = math.max(0, brain.cooldown - dt)
		if brain.cooldown <= 0 and percept.playersPresent and percept.canAppear then
			if percept.heardSound then
				enter(brain, "Investigating")
			elseif percept.wakeRequested then
				enter(brain, "Listening")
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
	elseif state == "Listening" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif
			percept.nearestDistance < brain.fleeDistance or brain.stateTime > brain.listenLimit
		then
			enter(brain, "Disappearing")
		elseif percept.heardSound then
			enter(brain, "Investigating")
		end
	elseif state == "Investigating" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			enter(brain, "Listening")
		elseif
			percept.arrived
			or percept.pathFailed
			or brain.stateTime > config.InvestigateTimeout
		then
			enter(brain, "Searching")
		end
	elseif state == "Searching" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			enter(brain, "Listening")
		elseif brain.stateTime > config.SearchDuration then
			enter(brain, "Disappearing")
		end
	elseif state == "Pursuing" then
		if percept.caught then
			brain.nextCooldown = config.CatchCooldown
			enter(brain, "Disappearing")
		elseif brain.stateTime > config.MaxPursuitDuration then
			enter(brain, "Disappearing")
		elseif brain.lostTime > config.LoseSoundTime then
			enter(brain, "Searching")
		end
	end

	return brain.state
end

return Brain
