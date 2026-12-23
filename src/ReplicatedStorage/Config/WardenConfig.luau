--!strict
-- THE WARDEN: a territorial entity that patrols and guards restricted areas.
-- Speeds in studs/second, distances in studs, times in seconds.

export type StageSettings = {
	-- Whether the Warden pursues players after visual acquisition.
	Pursues: boolean,
	PursueSpeed: number,
	-- How far it can see intruders.
	PatrolVisionRange: number,
	-- How long it chases after intruder leaves territory.
	LoseIntruderTime: number,
	-- Quiet time after each encounter.
	Cooldown: number,
	-- Minimum proximity to wake it when dormant.
	WakeProximity: number,
	-- Disturbance interval when away (nil = none).
	DisturbanceInterval: number?,
}

local stages: { [string]: StageSettings } = {
	-- Before power: only guards the deepest areas.
	Dormant = {
		Pursues = false,
		PursueSpeed = 13,
		PatrolVisionRange = 50,
		LoseIntruderTime = 5,
		Cooldown = 50,
		WakeProximity = 30,
		DisturbanceInterval = nil,
	},
	-- The Warden patrols from mission start and chases visible intruders.
	Aware = {
		Pursues = true,
		PursueSpeed = 17.5,
		PatrolVisionRange = 65,
		LoseIntruderTime = 14,
		Cooldown = 40,
		WakeProximity = 25,
		DisturbanceInterval = 55,
	},
	-- Signal traced: actively hunts intruders.
	Hunting = {
		Pursues = true,
		PursueSpeed = 19,
		PatrolVisionRange = 80,
		LoseIntruderTime = 18,
		Cooldown = 30,
		WakeProximity = 20,
		DisturbanceInterval = 40,
	},
	-- Escape: expanded territory, relentless.
	Hostile = {
		Pursues = true,
		-- Must stay below the player's sprint (PlayerConfig.SprintSpeed = 20) or a chase
		-- can never be escaped in a straight line.
		PursueSpeed = 19,
		PatrolVisionRange = 100,
		LoseIntruderTime = 24,
		Cooldown = 20,
		WakeProximity = 15,
		DisturbanceInterval = 25,
	},
	-- Final: entire station is its territory.
	FinalPursuit = {
		Pursues = true,
		PursueSpeed = 19.5,
		PatrolVisionRange = 120,
		LoseIntruderTime = 30,
		Cooldown = 12,
		WakeProximity = 10,
		DisturbanceInterval = 15,
	},
}

return table.freeze({
	Enabled = true,
	PatrolPauseSeconds = 2.5,
	PersistentPatrolDuration = math.huge,
	PersistentPatrolFleeDistance = 0,
	PersistentMaxPursuitDuration = math.huge,

	WalkSpeed = 9,
	PursueSpeed = 13,

	-- Patrol vision: base distance.
	PatrolVisionDistance = 55,
	-- Continuous sight needed before it reacts.
	AcquireTime = 1.2,
	-- Pursuit only starts from within this distance.
	PursueStartDistance = 120,
	-- Warning time before chase begins.
	ChaseWarningTime = 2.5,
	-- Intruder lost for this long ends pursuit (overridden per stage).
	LoseIntruderTime = 6,
	MaxPursuitDuration = 40,

	-- Catch needs player this close for this long.
	CatchDistance = 5,
	CatchTime = 0.9,
	CaughtReturnRoom = "D_CommCenter",

	ObserveDuration = 12,
	ObserveFleeDistance = 25,
	-- Aliases for Brain compatibility (Brain expects these names)
	PatrolDuration = 12,
	PatrolFleeDistance = 25,
	SearchDuration = 18,
	InvestigateTimeout = 35,
	FadeTime = 1.5,

	MinAppearDistance = 45,
	EncounterCooldown = 45,
	CatchCooldown = 60,

	DreadDistance = 75,

	-- Scripted first encounter in a restricted area.
	SightingRoom = "F_RestrictedArchive",
	SightingDuration = 10,
	SightingFleeDistance = 30,
	SightingFallbackSeconds = 35,

	-- Restricted zones this entity guards (set via attributes on zones).
	RestrictedZoneTag = "TLS_RestrictedZone",

	Stages = table.freeze(stages),
})
