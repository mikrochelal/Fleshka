--!strict
-- THE WARDEN: a territorial entity that patrols and guards restricted areas.
-- Speeds in studs/second, distances in studs, times in seconds.

export type StageSettings = {
	-- How often it attempts to appear in its territory.
	VisitInterval: number?,
	-- May pursue players who enter restricted zones.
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
		VisitInterval = nil,
		Pursues = false,
		PursueSpeed = 13,
		PatrolVisionRange = 50,
		LoseIntruderTime = 5,
		Cooldown = 50,
		WakeProximity = 30,
		DisturbanceInterval = nil,
	},
	-- Power restored: patrols more areas.
	Aware = {
		VisitInterval = 60,
		Pursues = false,
		PursueSpeed = 13,
		PatrolVisionRange = 65,
		LoseIntruderTime = 6,
		Cooldown = 40,
		WakeProximity = 25,
		DisturbanceInterval = 55,
	},
	-- Signal traced: actively hunts intruders.
	Hunting = {
		VisitInterval = 45,
		Pursues = true,
		PursueSpeed = 13,
		PatrolVisionRange = 80,
		LoseIntruderTime = 7,
		Cooldown = 30,
		WakeProximity = 20,
		DisturbanceInterval = 40,
	},
	-- Escape: expanded territory, relentless.
	Hostile = {
		VisitInterval = 28,
		Pursues = true,
		PursueSpeed = 15,
		PatrolVisionRange = 100,
		LoseIntruderTime = 8,
		Cooldown = 20,
		WakeProximity = 15,
		DisturbanceInterval = 25,
	},
	-- Final: entire station is its territory.
	FinalPursuit = {
		VisitInterval = 18,
		Pursues = true,
		PursueSpeed = 16.5,
		PatrolVisionRange = 120,
		LoseIntruderTime = 9,
		Cooldown = 12,
		WakeProximity = 10,
		DisturbanceInterval = 15,
	},
}

return table.freeze({
	Enabled = true,

	WalkSpeed = 9,
	PursueSpeed = 13,

	-- Patrol vision: base distance.
	PatrolVisionDistance = 55,
	-- Continuous sight needed before it reacts.
	AcquireTime = 1.2,
	-- Pursuit only starts from within this distance.
	PursueStartDistance = 45,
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
