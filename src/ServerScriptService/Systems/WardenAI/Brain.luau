--!strict
-- THE WARDEN's decision making: a state machine driven by territorial vision. No Roblox API.
--
--   Dormant        not in the world
--   Patrolling     standing guard, watching territory
--   Investigating  moving toward intruder
--   Searching      checking territory near last sighting
--   Pursuing       chasing intruder (after warning)
--   Disappearing   fading out

export type State =
	"Dormant"
	| "Patrolling"
	| "Investigating"
	| "Searching"
	| "Pursuing"
	| "Disappearing"

export type Config = {
	AcquireTime: number,
	PursueStartDistance: number,
	ChaseWarningTime: number,
	LoseIntruderTime: number,
	MaxPursuitDuration: number,
	PatrolDuration: number,
	PatrolFleeDistance: number,
	SearchDuration: number,
	InvestigateTimeout: number,
	FadeTime: number,
	EncounterCooldown: number,
	CatchCooldown: number,
}

export type Percept = {
	playersPresent: boolean,
	canAppear: boolean,
	sawIntruder: boolean,
	wakeRequested: boolean,
	seesTarget: boolean,
	targetDistance: number,
	inRestrictedZone: boolean,
	nearestDistance: number,
	arrived: boolean,
	pathFailed: boolean,
	pursuitArmed: boolean,
	caught: boolean,
}

export type Brain = {
	state: State,
	stateTime: number,
	seenTime: number,
	lostTime: number,
	cooldown: number,
	nextCooldown: number,
	patrolLimit: number,
	fleeDistance: number,
	config: Config,
	base: Config,
}

local Brain = {}

function Brain.new(config: Config): Brain
	return {
		state = "Dormant",
		stateTime = 0,
		seenTime = 0,
		lostTime = 0,
		cooldown = 0,
		nextCooldown = config.EncounterCooldown,
		patrolLimit = config.PatrolDuration,
		fleeDistance = config.PatrolFleeDistance,
		config = config,
		base = config,
	}
end

local function enter(brain: Brain, state: State)
	brain.state = state
	brain.stateTime = 0
	if state == "Patrolling" then
		brain.patrolLimit = brain.config.PatrolDuration
		brain.fleeDistance = brain.config.PatrolFleeDistance
	elseif state == "Pursuing" then
		brain.lostTime = 0
	end
end

function Brain.stage(brain: Brain, duration: number, fleeDistance: number)
	enter(brain, "Patrolling")
	brain.patrolLimit = duration
	brain.fleeDistance = fleeDistance
	brain.seenTime = 0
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
		and percept.inRestrictedZone

	if state == "Dormant" then
		brain.cooldown = math.max(0, brain.cooldown - dt)
		if brain.cooldown <= 0 and percept.playersPresent and percept.canAppear then
			if percept.sawIntruder then
				enter(brain, "Investigating")
			elseif percept.wakeRequested then
				enter(brain, "Patrolling")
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
	elseif state == "Patrolling" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif
			percept.nearestDistance < brain.fleeDistance or brain.stateTime > brain.patrolLimit
		then
			enter(brain, "Disappearing")
		elseif percept.sawIntruder then
			enter(brain, "Investigating")
		end
	elseif state == "Investigating" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			enter(brain, "Patrolling")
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
			enter(brain, "Patrolling")
		elseif brain.stateTime > config.SearchDuration then
			enter(brain, "Disappearing")
		end
	elseif state == "Pursuing" then
		if percept.caught and percept.inRestrictedZone then
			brain.nextCooldown = config.CatchCooldown
			enter(brain, "Disappearing")
		elseif brain.stateTime > config.MaxPursuitDuration then
			enter(brain, "Disappearing")
		elseif brain.lostTime > config.LoseIntruderTime then
			enter(brain, "Searching")
		end
	end

	return brain.state
end

return Brain
