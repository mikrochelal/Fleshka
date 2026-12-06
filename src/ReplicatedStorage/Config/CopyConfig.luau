--!strict
-- THE COPY. Speeds are studs per second, distances studs, times seconds.

-- How it behaves at one escalation stage. The stage is set by mission progress
-- (Systems/SliceDirector); it never changes on its own and never goes backwards.
export type StageSettings = {
	-- Comes to watch on its own this often (nil = never).
	VisitInterval: number?,
	-- May give chase. Before this it only watches and leaves.
	Pursues: boolean,
	PursueSpeed: number,
	-- Multiplier on how far it can see.
	DetectionScale: number,
	-- How long it keeps chasing after losing sight.
	LoseSightTime: number,
	-- Quiet time after each encounter.
	Cooldown: number,
	-- While it is away, only noises at least this loud (their radius) bring it out.
	-- Sprinting is 34, the radio 50, a rejected breaker 140, the elevator recall 400.
	WakeNoiseRadius: number,
	-- Seconds between small environmental disturbances near players (nil = none).
	DisturbanceInterval: number?,
	-- Progressive aggression parameters (PART B/C).
	-- How persistently it reacquires lost targets.
	ReacquisitionTime: number,
	-- How long it searches after losing a target.
	SearchPersistence: number,
	-- Reaction speed multiplier when detecting players (1 = normal, higher = faster).
	ReactionSpeed: number,
	-- Route prediction: probability to intercept predicted paths (0-1).
	InterceptProbability: number,
	-- Psychological deception intensity (0-1).
	DeceptionIntensity: number,
	-- Environmental trap activation chance (0-1).
	TrapActivationChance: number,
}

local stages: { [string]: StageSettings } = {
	-- Before power: absent. Only a loud mistake brings it, and it only looks.
	Dormant = {
		VisitInterval = nil,
		Pursues = false,
		PursueSpeed = 13,
		DetectionScale = 0.8,
		LoseSightTime = 4,
		Cooldown = 40,
		WakeNoiseRadius = 100,
		DisturbanceInterval = nil,
		ReacquisitionTime = 2,
		SearchPersistence = 8,
		ReactionSpeed = 0.8,
		InterceptProbability = 0,
		DeceptionIntensity = 0,
		TrapActivationChance = 0,
	},
	-- Power is back: it starts coming to watch. Still never chases.
	Aware = {
		VisitInterval = 60,
		Pursues = false,
		PursueSpeed = 14,
		DetectionScale = 1,
		LoseSightTime = 5,
		Cooldown = 35,
		WakeNoiseRadius = 80,
		DisturbanceInterval = 50,
		ReacquisitionTime = 3,
		SearchPersistence = 10,
		ReactionSpeed = 1,
		InterceptProbability = 0.1,
		DeceptionIntensity = 0.15,
		TrapActivationChance = 0.1,
	},
	-- The transmission has been heard: it now gives chase, and the radio-level noises
	-- draw it in.
	Hunting = {
		VisitInterval = 40,
		Pursues = true,
		PursueSpeed = 16,
		DetectionScale = 1.15,
		LoseSightTime = 6,
		Cooldown = 25,
		WakeNoiseRadius = 50,
		DisturbanceInterval = 35,
		ReacquisitionTime = 4,
		SearchPersistence = 14,
		ReactionSpeed = 1.15,
		InterceptProbability = 0.25,
		DeceptionIntensity = 0.35,
		TrapActivationChance = 0.25,
	},
	-- The signal has been traced: it sees further, holds a chase longer, rests less, and
	-- hears running even when it is away.
	Hostile = {
		VisitInterval = 28,
		Pursues = true,
		PursueSpeed = 18,
		DetectionScale = 1.3,
		LoseSightTime = 7.5,
		Cooldown = 15,
		WakeNoiseRadius = 34,
		DisturbanceInterval = 22,
		ReacquisitionTime = 5,
		SearchPersistence = 18,
		ReactionSpeed = 1.3,
		InterceptProbability = 0.4,
		DeceptionIntensity = 0.55,
		TrapActivationChance = 0.4,
	},
	-- The escape: almost always out, faster than walking, can catch straight-line runners.
	-- Players must use environment, route decisions, and teamwork.
	FinalPursuit = {
		VisitInterval = 14,
		Pursues = true,
		PursueSpeed = 19.5,
		DetectionScale = 1.5,
		LoseSightTime = 9,
		Cooldown = 6,
		WakeNoiseRadius = 28,
		DisturbanceInterval = 12,
		ReacquisitionTime = 6,
		SearchPersistence = 22,
		ReactionSpeed = 1.5,
		InterceptProbability = 0.6,
		DeceptionIntensity = 0.8,
		TrapActivationChance = 0.6,
	},
}

return table.freeze({
	Enabled = true,

	-- Slower than a walking player while investigating. Pursuit speed comes from the stage
	-- and always stays between the player's walk (12) and sprint (20) until FinalPursuit
	-- where it slightly exceeds sprint to create genuine pressure.
	WalkSpeed = 8,
	PursueSpeed = 13,

	-- How far it can see a player in the dark, and one whose flashlight is on.
	DetectionDistance = 38,
	DetectionDistanceLit = 60,
	-- Continuous sight needed before it reacts.
	AcquireTime = 1,
	-- A pursuit only starts from within this distance.
	PursueStartDistance = 55,
	-- It stands still for this long after noticing a player, as a warning.
	ChaseWarningTime = 2,
	-- Sight lost for this long ends the pursuit (overridden per stage).
	LoseSightTime = 5,
	MaxPursuitDuration = 30,
	-- A catch needs the player this close, in view, for this long.
	CatchDistance = 4.5,
	CatchTime = 0.8,
	-- Room a caught player wakes up in (falls back to the spawn point).
	CaughtReturnRoom = "D_CommCenter",

	ObserveDuration = 10,
	-- While only observing it vanishes when a player comes this close.
	ObserveFleeDistance = 24,
	SearchDuration = 16,
	InvestigateTimeout = 35,
	FadeTime = 1.2,
	-- Base search persistence (overridden per stage in Stages).
	SearchPersistence = 0,

	-- It never appears closer than this to any player, or in any player's view.
	MinAppearDistance = 40,
	-- Quiet time after an encounter (overridden per stage), and after a catch.
	EncounterCooldown = 35,
	CatchCooldown = 60,

	-- Distance at which the screen interference starts to build.
	DreadDistance = 70,

	-- Scripted first sighting.
	SightingRoom = "B_MainCorridor",
	SightingDuration = 7,
	SightingFleeDistance = 28,
	-- If nobody walks into the corridor, the sighting plays anyway after this long.
	SightingFallbackSeconds = 25,

	-- PART C: Adaptive hunting configuration
	AdaptiveHunting = {
		-- Maximum remembered routes per player.
		MaxRouteMemory = 10,
		-- Time before a route is considered "repeated" (seconds).
		RouteRepeatThreshold = 120,
		-- Minimum visits to a hiding spot before it's flagged.
		HidingSpotMemoryThreshold = 2,
		-- Cooldown between deception events (seconds).
		DeceptionCooldown = 15,
		-- Cooldown between trap activations (seconds).
		TrapCooldown = 30,
		-- Maximum active traps at once.
		MaxActiveTraps = 2,
	},

	Stages = table.freeze(stages),
})
