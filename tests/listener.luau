--!strict
-- Unit tests for THE LISTENER's decision rules: `luau tests/listener.luau`

local Brain = require("../src/ServerScriptService/Systems/ListenerAI/Brain")
local ListenerConfig = require("../src/ReplicatedStorage/Config/ListenerConfig")
local Escalation = require("../src/ServerScriptService/Systems/ListenerAI/Escalation")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local STEP = 0.1

local function percept(overrides: { [string]: any }?): Brain.Percept
	local base: any = {
		playersPresent = true,
		canAppear = true,
		heardSound = false,
		wakeRequested = false,
		hearsTarget = false,
		targetDistance = math.huge,
		targetSoundLevel = 0,
		nearestDistance = 100,
		arrived = false,
		pathFailed = false,
		pursuitArmed = false,
		caught = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base
end

local function run(brain: Brain.Brain, seconds: number, overrides: { [string]: any }?): Brain.State
	local state = brain.state
	for _ = 1, math.floor(seconds / STEP + 0.5) do
		state = Brain.update(brain, STEP, percept(overrides))
	end
	return state
end

local function fresh(): Brain.Brain
	return Brain.new(ListenerConfig)
end

local HEARD =
	{ hearsTarget = true, targetDistance = 30, nearestDistance = 30, targetSoundLevel = 1 }
local HEARD_ARMED = {
	hearsTarget = true,
	targetDistance = 30,
	nearestDistance = 30,
	targetSoundLevel = 1,
	pursuitArmed = true,
}

-- Waking up.
do
	local brain = fresh()
	check("starts dormant", brain.state == "Dormant")
	check("stays dormant with nothing happening", run(brain, 5) == "Dormant")
	check(
		"sound is ignored when there is no fair place to appear",
		run(brain, 1, { heardSound = true, canAppear = false }) == "Dormant"
	)
	check(
		"stays dormant without players",
		run(brain, 1, { heardSound = true, playersPresent = false }) == "Dormant"
	)
	check(
		"sound brings it to investigate",
		run(brain, STEP, { heardSound = true }) == "Investigating"
	)
end
do
	local brain = fresh()
	check(
		"a wake request brings it to listen",
		run(brain, STEP, { wakeRequested = true }) == "Listening"
	)
end

-- Listening.
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"keeps listening to a distant player",
		run(brain, 3, { nearestDistance = 60 }) == "Listening"
	)
	check(
		"vanishes when a player comes close",
		run(brain, STEP, { nearestDistance = ListenerConfig.ListenFleeDistance - 1 })
			== "Disappearing"
	)
	check(
		"still fading before the fade time",
		run(brain, ListenerConfig.FadeTime - 0.3) == "Disappearing"
	)
	check("dormant after the fade", run(brain, 0.5) == "Dormant")
	check(
		"cooldown starts after an encounter",
		brain.cooldown > ListenerConfig.EncounterCooldown - 1
	)
	check(
		"cooldown blocks waking",
		run(brain, ListenerConfig.EncounterCooldown - 5, { wakeRequested = true }) == "Dormant"
	)
	check("wakes again after the cooldown", run(brain, 6, { wakeRequested = true }) == "Listening")
end
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"listening ends by itself",
		run(brain, ListenerConfig.ListenDuration + 0.5, { nearestDistance = 60 }) == "Disappearing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"sound while listening sends it to investigate",
		run(brain, STEP, { heardSound = true }) == "Investigating"
	)
end

-- Investigating and searching.
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	check(
		"a brief sound is not enough to react",
		run(brain, ListenerConfig.AcquireTime - 0.3, HEARD) == "Investigating"
	)
	run(brain, STEP)
	check(
		"losing sound resets the hearing",
		run(brain, ListenerConfig.AcquireTime - 0.3, HEARD) == "Investigating"
	)
	check(
		"unarmed: sustained sound makes it stop and listen",
		run(brain, 0.5, HEARD) == "Listening"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	check(
		"armed: sustained sound starts a pursuit",
		run(brain, ListenerConfig.AcquireTime + 0.2, HEARD_ARMED) == "Pursuing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	local far = {
		hearsTarget = true,
		targetDistance = ListenerConfig.PursueStartDistance + 5,
		nearestDistance = ListenerConfig.PursueStartDistance + 5,
		targetSoundLevel = 1,
		pursuitArmed = true,
	}
	check(
		"armed but too far: no pursuit",
		run(brain, ListenerConfig.AcquireTime + 0.2, far) == "Listening"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	check(
		"arriving with nothing found starts a search",
		run(brain, STEP, { arrived = true }) == "Searching"
	)
	check("keeps searching", run(brain, ListenerConfig.SearchDuration - 1) == "Searching")
	check("search gives up", run(brain, 1.5) == "Disappearing")
end
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	check("a failed path starts a search", run(brain, STEP, { pathFailed = true }) == "Searching")
	check(
		"search can turn into a pursuit",
		run(brain, ListenerConfig.AcquireTime + 0.2, HEARD_ARMED) == "Pursuing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	check(
		"investigation times out",
		run(brain, ListenerConfig.InvestigateTimeout + 0.5) == "Searching"
	)
end

-- Pursuing.
local function pursuing(): Brain.Brain
	local brain = fresh()
	run(brain, STEP, { heardSound = true })
	run(brain, ListenerConfig.AcquireTime + 0.2, HEARD_ARMED)
	assert(brain.state == "Pursuing")
	return brain
end
do
	local brain = pursuing()
	check("a pursuit begins with a warning", Brain.isWarning(brain))
	run(brain, ListenerConfig.ChaseWarningTime + 0.1, HEARD_ARMED)
	check("the warning ends", not Brain.isWarning(brain) and brain.state == "Pursuing")
	check(
		"short loss of sound keeps the pursuit",
		run(brain, ListenerConfig.LoseSoundTime - 1, { pursuitArmed = true }) == "Pursuing"
	)
	check("long loss of sound ends it", run(brain, 1.5, { pursuitArmed = true }) == "Searching")
end
do
	local brain = pursuing()
	check(
		"a pursuit is time limited",
		run(brain, ListenerConfig.MaxPursuitDuration + 0.5, HEARD_ARMED) == "Disappearing"
	)
end
do
	local brain = pursuing()
	local caught = table.clone(HEARD_ARMED) :: any
	caught.caught = true
	check("a catch ends the pursuit", run(brain, STEP, caught) == "Disappearing")
	run(brain, ListenerConfig.FadeTime + 0.2)
	check(
		"a catch gives the longer cooldown",
		brain.state == "Dormant" and brain.cooldown > ListenerConfig.EncounterCooldown
	)
	run(brain, ListenerConfig.CatchCooldown + 1)
	run(brain, STEP, { wakeRequested = true })
	run(brain, STEP, { nearestDistance = 1 })
	run(brain, ListenerConfig.FadeTime + 0.2)
	check(
		"the next encounter uses the normal cooldown again",
		brain.cooldown <= ListenerConfig.EncounterCooldown
	)
end

-- Everyone gone.
for _, setup in
	{
		{ name = "Listening", enter = { wakeRequested = true } },
		{ name = "Investigating", enter = { heardSound = true } },
	}
do
	local brain = fresh()
	run(brain, STEP, setup.enter)
	check(
		`{setup.name}: leaves when no players remain`,
		run(brain, STEP, { playersPresent = false }) == "Disappearing"
	)
end
do
	local brain = pursuing()
	check(
		"Pursuing: leaves when no players remain",
		run(brain, STEP, { playersPresent = false }) == "Disappearing"
	)
end

-- Scripted sighting.
do
	local brain = fresh()
	Brain.stage(brain, 4, 12)
	check("staging puts it straight into listening", brain.state == "Listening")
	check(
		"staged: uses its own flee distance",
		run(brain, 2, { nearestDistance = 15 }) == "Listening"
	)
	check(
		"staged: uses its own duration",
		run(brain, 2.5, { nearestDistance = 15 }) == "Disappearing"
	)
end
do
	local brain = fresh()
	Brain.stage(brain, 10, 12)
	check(
		"staged: vanishes when approached",
		run(brain, STEP, { nearestDistance = 10 }) == "Disappearing"
	)
end

-- Balance: sprinting must outrun it, walking must not.
local PlayerSpeeds = { walk = 12, sprint = 20 }
check("slower than a sprinting player", ListenerConfig.PursueSpeed < PlayerSpeeds.sprint)
check("faster than a walking player while pursuing", ListenerConfig.PursueSpeed > PlayerSpeeds.walk)
check("slower than a walking player otherwise", ListenerConfig.WalkSpeed < PlayerSpeeds.walk)
check(
	"never appears inside its own flee distance",
	ListenerConfig.MinAppearDistance > ListenerConfig.ListenFleeDistance
)

-- Escalation: forward only, one stage at a time.
do
	local escalation = Escalation.new()
	local seen: { string } = {}
	local function record(from: string, to: string)
		table.insert(seen, `{from}>{to}`)
	end
	check("starts dormant", Escalation.stage(escalation) == "Dormant")
	check("one step", Escalation.advanceTo(escalation, "Aware", record) == 1)
	check("asking again does nothing", Escalation.advanceTo(escalation, "Aware", record) == 0)
	check("cannot go back", Escalation.advanceTo(escalation, "Dormant", record) == 0)
	check("unknown stage does nothing", Escalation.advanceTo(escalation, "Furious", record) == 0)
	check(
		"a jump walks through every stage",
		Escalation.advanceTo(escalation, "FinalPursuit", record) == 3
	)
	check(
		"every step was announced in order",
		table.concat(seen, " ")
			== "Dormant>Aware Aware>Hunting Hunting>Hostile Hostile>FinalPursuit"
	)
	check("ends at the last stage", Escalation.stage(escalation) == "FinalPursuit")
end

-- Stage settings: it gets worse step by step, but never unfair.
do
	local previous: any = nil
	for _, name in Escalation.ORDER do
		local stage = ListenerConfig.Stages[name]
		check(`stage {name} is configured`, stage ~= nil)
		check(`{name}: slower than a sprint`, stage.PursueSpeed < PlayerSpeeds.sprint)
		check(`{name}: faster than a walk when pursuing`, stage.PursueSpeed > PlayerSpeeds.walk)
		check(`{name}: always leaves some quiet time`, stage.Cooldown >= 5)
		check(
			`{name}: cannot hear through the whole station`,
			ListenerConfig.HearingDistance * (stage.HearingRange / ListenerConfig.HearingDistance)
				<= 180
		)
		if previous then
			check(
				`{name}: not slower than the stage before`,
				stage.PursueSpeed >= previous.PursueSpeed
			)
			check(
				`{name}: rests no longer than the stage before`,
				stage.Cooldown <= previous.Cooldown
			)
			check(
				`{name}: hears at least as well as the stage before`,
				stage.HearingRange >= previous.HearingRange
			)
		end
		previous = stage
	end
	check("Dormant never visits on its own", ListenerConfig.Stages.Dormant.VisitInterval == nil)
	check(
		"Dormant and Aware never chase",
		not ListenerConfig.Stages.Dormant.Pursues and not ListenerConfig.Stages.Aware.Pursues
	)
	check(
		"Hunting and later chase",
		ListenerConfig.Stages.Hunting.Pursues and ListenerConfig.Stages.FinalPursuit.Pursues
	)
end

-- Tuning the brain per stage.
do
	local brain = fresh()
	Brain.tune(brain, { LoseSoundTime = 8, EncounterCooldown = 8 })
	check(
		"tune overrides the given values",
		brain.config.LoseSoundTime == 8 and brain.config.EncounterCooldown == 8
	)
	check("tune keeps the others", brain.config.AcquireTime == ListenerConfig.AcquireTime)
	Brain.tune(brain, { LoseSoundTime = 6 })
	check(
		"tune starts from the original each time",
		brain.config.EncounterCooldown == ListenerConfig.EncounterCooldown
	)
end

print(`{total - failures}/{total} checks passed`)
if failures > 0 then
	error("listener unit tests failed")
end
