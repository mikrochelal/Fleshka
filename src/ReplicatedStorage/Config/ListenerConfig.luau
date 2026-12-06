--!strict
-- THE LISTENER: a sound-reactive entity that hunts by hearing.
-- Speeds in studs/second, distances in studs, times in seconds.

export type StageSettings = {
	-- How often it attempts to appear near noise (nil = never).
	VisitInterval: number?,
	-- May pursue players it hears.
	Pursues: boolean,
	PursueSpeed: number,
	-- How far it can hear.
	HearingRange: number,
	-- How long it chases after losing "sound contact".
	LoseSoundTime: number,
	-- Quiet time after each encounter.
	Cooldown: number,
	-- Minimum noise radius to wake it when dormant.
	WakeNoiseRadius: number,
	-- Disturbance interval when away (nil = none).
	DisturbanceInterval: number?,
}

local stages: { [string]: StageSettings } = {
	-- Before power: only very loud noises bring it.
	Dormant = {
		VisitInterval = nil,
		Pursues = false,
		PursueSpeed = 13,
		HearingRange = 80,
		LoseSoundTime = 4,
		Cooldown = 40,
		WakeNoiseRadius = 100,
		DisturbanceInterval = nil,
	},
	-- Power restored: starts investigating noises.
	Aware = {
		VisitInterval = 50,
		Pursues = false,
		PursueSpeed = 13,
		HearingRange = 100,
		LoseSoundTime = 5,
		Cooldown = 35,
		WakeNoiseRadius = 80,
		DisturbanceInterval = 45,
	},
	-- Signal traced: gives chase to loud sounds.
	Hunting = {
		VisitInterval = 35,
		Pursues = true,
		PursueSpeed = 14,
		HearingRange = 120,
		LoseSoundTime = 6,
		Cooldown = 25,
		WakeNoiseRadius = 50,
		DisturbanceInterval = 30,
	},
	-- Escape: very sensitive, frequent appearances.
	Hostile = {
		VisitInterval = 22,
		Pursues = true,
		PursueSpeed = 16,
		HearingRange = 150,
		LoseSoundTime = 7,
		Cooldown = 15,
		WakeNoiseRadius = 30,
		DisturbanceInterval = 18,
	},
	-- Final: almost always hunting by sound.
	FinalPursuit = {
		VisitInterval = 12,
		Pursues = true,
		PursueSpeed = 17,
		HearingRange = 180,
		LoseSoundTime = 8,
		Cooldown = 8,
		WakeNoiseRadius = 20,
		DisturbanceInterval = 10,
	},
}

return table.freeze({
	Enabled = true,

	WalkSpeed = 8,
	PursueSpeed = 13,

	-- Hearing: base distance at which it hears a noise event.
	HearingDistance = 60,
	-- Continuous sound needed before it reacts.
	AcquireTime = 0.8,
	-- Pursuit only starts from within this distance.
	PursueStartDistance = 50,
	-- Warning time before chase begins.
	ChaseWarningTime = 1.5,
	-- Sound lost for this long ends pursuit (overridden per stage).
	LoseSoundTime = 5,
	MaxPursuitDuration = 30,

	-- Catch needs player this close for this long.
	CatchDistance = 4,
	CatchTime = 0.7,
	CaughtReturnRoom = "D_CommCenter",

	ObserveDuration = 8,
	ObserveFleeDistance = 20,
	-- Aliases for Brain compatibility (Brain expects these names)
	ListenDuration = 8,
	ListenFleeDistance = 20,
	SearchDuration = 12,
	InvestigateTimeout = 25,
	FadeTime = 1,

	MinAppearDistance = 35,
	EncounterCooldown = 35,
	CatchCooldown = 50,

	DreadDistance = 60,

	-- Scripted first encounter.
	SightingRoom = "B_MainCorridor",
	SightingDuration = 6,
	SightingFleeDistance = 22,
	SightingFallbackSeconds = 20,

	Stages = table.freeze(stages),
})
