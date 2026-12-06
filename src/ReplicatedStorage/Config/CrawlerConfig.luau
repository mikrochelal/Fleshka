--!strict
-- THE CRAWLER: a confined-space entity that moves through vents and tight areas.
-- Speeds in studs/second, distances in studs, times in seconds.

export type StageSettings = {
	-- How often it attempts to appear in vents near players.
	VisitInterval: number?,
	-- May pursue players in confined spaces.
	Pursues: boolean,
	PursueSpeed: number,
	-- How far it can sense players through walls/vents.
	VentSenseRange: number,
	-- How long it searches after losing contact.
	LoseContactTime: number,
	-- Quiet time after each encounter.
	Cooldown: number,
	-- Minimum proximity to wake it when dormant.
	WakeProximity: number,
	-- Disturbance interval when away (nil = none).
	DisturbanceInterval: number?,
}

local stages: { [string]: StageSettings } = {
	-- Before power: only very close proximity brings it.
	Dormant = {
		VisitInterval = nil,
		Pursues = false,
		PursueSpeed = 13,
		VentSenseRange = 40,
		LoseContactTime = 3,
		Cooldown = 45,
		WakeProximity = 25,
		DisturbanceInterval = nil,
	},
	-- Power restored: starts patrolling vents.
	Aware = {
		VisitInterval = 55,
		Pursues = false,
		PursueSpeed = 13,
		VentSenseRange = 60,
		LoseContactTime = 4,
		Cooldown = 40,
		WakeProximity = 20,
		DisturbanceInterval = 50,
	},
	-- Signal traced: pursues through vents.
	Hunting = {
		VisitInterval = 40,
		Pursues = true,
		PursueSpeed = 13,
		VentSenseRange = 80,
		LoseContactTime = 5,
		Cooldown = 30,
		WakeProximity = 15,
		DisturbanceInterval = 35,
	},
	-- Escape: very aggressive in confined spaces.
	Hostile = {
		VisitInterval = 25,
		Pursues = true,
		PursueSpeed = 14,
		VentSenseRange = 100,
		LoseContactTime = 6,
		Cooldown = 18,
		WakeProximity = 10,
		DisturbanceInterval = 22,
	},
	-- Final: relentless vent hunter.
	FinalPursuit = {
		VisitInterval = 15,
		Pursues = true,
		PursueSpeed = 15,
		VentSenseRange = 120,
		LoseContactTime = 7,
		Cooldown = 10,
		WakeProximity = 8,
		DisturbanceInterval = 12,
	},
}

return table.freeze({
	Enabled = true,

	WalkSpeed = 7,
	PursueSpeed = 13,

	-- Vent sensing: base distance through walls.
	VentSenseDistance = 50,
	-- Continuous sense needed before it reacts.
	AcquireTime = 1,
	-- Pursuit only starts from within this distance.
	PursueStartDistance = 40,
	-- Warning time before chase begins.
	ChaseWarningTime = 2,
	-- Contact lost for this long ends pursuit (overridden per stage).
	LoseContactTime = 4,
	MaxPursuitDuration = 35,

	-- Catch needs player this close for this long.
	CatchDistance = 3.5,
	CatchTime = 0.6,
	CaughtReturnRoom = "D_CommCenter",

	ObserveDuration = 10,
	ObserveFleeDistance = 15,
	-- Aliases for Brain compatibility (Brain expects these names)
	LurkDuration = 10,
	LurkFleeDistance = 15,
	SearchDuration = 15,
	InvestigateTimeout = 30,
	FadeTime = 1.2,

	MinAppearDistance = 30,
	EncounterCooldown = 40,
	CatchCooldown = 55,

	DreadDistance = 50,

	-- Scripted first encounter in a vent room.
	SightingRoom = "G_Ventilation",
	SightingDuration = 8,
	SightingFleeDistance = 18,
	SightingFallbackSeconds = 30,

	Stages = table.freeze(stages),
})
