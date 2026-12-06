--!strict
-- THE CRAWLER's decision making: a state machine driven by proximity/vent sense. No Roblox API.
--
--   Dormant        not in the world
--   Lurking        waiting in vents, sensing
--   Investigating  moving toward sensed movement
--   Searching      checking vents near last contact
--   Pursuing       chasing through vents (after warning)
--   Disappearing   fading out

export type State =
	"Dormant"
	| "Lurking"
	| "Investigating"
	| "Searching"
	| "Pursuing"
	| "Disappearing"

export type Config = {
	AcquireTime: number,
	PursueStartDistance: number,
	ChaseWarningTime: number,
	LoseContactTime: number,
	MaxPursuitDuration: number,
	LurkDuration: number,
	LurkFleeDistance: number,
	SearchDuration: number,
	InvestigateTimeout: number,
	FadeTime: number,
	EncounterCooldown: number,
	CatchCooldown: number,
}

export type Percept = {
	playersPresent: boolean,
	canAppear: boolean,
	sensedMovement: boolean,
	wakeRequested: boolean,
	sensesTarget: boolean,
	targetDistance: number,
	nearestDistance: number,
	arrived: boolean,
	pathFailed: boolean,
	pursuitArmed: boolean,
	caught: boolean,
}

export type Brain = {
	state: State,
	stateTime: number,
	sensedTime: number,
	lostTime: number,
	cooldown: number,
	nextCooldown: number,
	lurkLimit: number,
	fleeDistance: number,
	config: Config,
	base: Config,
}

local Brain = {}

function Brain.new(config: Config): Brain
	return {
		state = "Dormant",
		stateTime = 0,
		sensedTime = 0,
		lostTime = 0,
		cooldown = 0,
		nextCooldown = config.EncounterCooldown,
		lurkLimit = config.LurkDuration,
		fleeDistance = config.LurkFleeDistance,
		config = config,
		base = config,
	}
end

local function enter(brain: Brain, state: State)
	brain.state = state
	brain.stateTime = 0
	if state == "Lurking" then
		brain.lurkLimit = brain.config.LurkDuration
		brain.fleeDistance = brain.config.LurkFleeDistance
	elseif state == "Pursuing" then
		brain.lostTime = 0
	end
end

function Brain.stage(brain: Brain, duration: number, fleeDistance: number)
	enter(brain, "Lurking")
	brain.lurkLimit = duration
	brain.fleeDistance = fleeDistance
	brain.sensedTime = 0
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
	if percept.sensesTarget then
		brain.sensedTime += dt
		brain.lostTime = 0
	else
		brain.sensedTime = 0
		brain.lostTime += dt
	end

	local state = brain.state
	local acquired = brain.sensedTime >= config.AcquireTime
	local canPursue = acquired
		and percept.pursuitArmed
		and percept.targetDistance <= config.PursueStartDistance

	if state == "Dormant" then
		brain.cooldown = math.max(0, brain.cooldown - dt)
		if brain.cooldown <= 0 and percept.playersPresent and percept.canAppear then
			if percept.sensedMovement then
				enter(brain, "Investigating")
			elseif percept.wakeRequested then
				enter(brain, "Lurking")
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
	elseif state == "Lurking" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif
			percept.nearestDistance < brain.fleeDistance or brain.stateTime > brain.lurkLimit
		then
			enter(brain, "Disappearing")
		elseif percept.sensedMovement then
			enter(brain, "Investigating")
		end
	elseif state == "Investigating" then
		if canPursue then
			enter(brain, "Pursuing")
		elseif acquired then
			enter(brain, "Lurking")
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
			enter(brain, "Lurking")
		elseif brain.stateTime > config.SearchDuration then
			enter(brain, "Disappearing")
		end
	elseif state == "Pursuing" then
		if percept.caught then
			brain.nextCooldown = config.CatchCooldown
			enter(brain, "Disappearing")
		elseif brain.stateTime > config.MaxPursuitDuration then
			enter(brain, "Disappearing")
		elseif brain.lostTime > config.LoseContactTime then
			enter(brain, "Searching")
		end
	end

	return brain.state
end

return Brain
