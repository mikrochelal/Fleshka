--!strict
-- Unit tests for THE WARDEN's decision rules: `luau tests/warden.luau`

local Brain = require("../src/ServerScriptService/Systems/WardenAI/Brain")
local WardenConfig = require("../src/ReplicatedStorage/Config/WardenConfig")
local Escalation = require("../src/ServerScriptService/Systems/WardenAI/Escalation")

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
		sawIntruder = false,
		wakeRequested = false,
		seesTarget = false,
		targetDistance = math.huge,
		inRestrictedZone = false,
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
	return Brain.new(WardenConfig)
end

local SEEN =
	{ seesTarget = true, targetDistance = 30, nearestDistance = 30, inRestrictedZone = false }
local SEEN_ARMED = {
	seesTarget = true,
	targetDistance = 30,
	nearestDistance = 30,
	inRestrictedZone = true,
	pursuitArmed = true,
}
local SEEN_RESTRICTED = {
	seesTarget = true,
	targetDistance = 30,
	nearestDistance = 30,
	inRestrictedZone = true,
	pursuitArmed = true,
}

-- Waking up.
do
	local brain = fresh()
	check("starts dormant", brain.state == "Dormant")
	check("stays dormant with nothing happening", run(brain, 5) == "Dormant")
	check(
		"intruder is ignored when there is no fair place to appear",
		run(brain, 1, { sawIntruder = true, canAppear = false }) == "Dormant"
	)
	check(
		"stays dormant without players",
		run(brain, 1, { sawIntruder = true, playersPresent = false }) == "Dormant"
	)
	check(
		"intruder brings it to investigate",
		run(brain, STEP, { sawIntruder = true }) == "Investigating"
	)
end
do
	local brain = fresh()
	check(
		"a wake request brings it to patrol",
		run(brain, STEP, { wakeRequested = true }) == "Patrolling"
	)
end

-- Patrolling.
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"keeps patrolling near a distant player",
		run(brain, 3, { nearestDistance = 60 }) == "Patrolling"
	)
	check(
		"vanishes when a player comes close",
		run(brain, STEP, { nearestDistance = WardenConfig.ObserveFleeDistance - 1 })
			== "Disappearing"
	)
	check(
		"still fading before the fade time",
		run(brain, WardenConfig.FadeTime - 0.3) == "Disappearing"
	)
	check("dormant after the fade", run(brain, 0.5) == "Dormant")
	check("cooldown starts after an encounter", brain.cooldown > WardenConfig.EncounterCooldown - 1)
	check(
		"cooldown blocks waking",
		run(brain, WardenConfig.EncounterCooldown - 5, { wakeRequested = true }) == "Dormant"
	)
	check("wakes again after the cooldown", run(brain, 6, { wakeRequested = true }) == "Patrolling")
end
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"patrol ends by itself",
		run(brain, WardenConfig.ObserveDuration + 0.5, { nearestDistance = 60 }) == "Disappearing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { wakeRequested = true })
	check(
		"intruder while patrolling sends it to investigate",
		run(brain, STEP, { sawIntruder = true }) == "Investigating"
	)
end

-- Investigating and searching.
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	check(
		"a brief intruder sighting is not enough to react",
		run(brain, WardenConfig.AcquireTime - 0.3, SEEN) == "Investigating"
	)
	run(brain, STEP)
	check(
		"losing sight resets the tracking",
		run(brain, WardenConfig.AcquireTime - 0.3, SEEN) == "Investigating"
	)
	check(
		"unarmed: sustained sight makes it stop and patrol",
		run(brain, 0.5, SEEN) == "Patrolling"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	check(
		"armed: sustained sight starts a pursuit",
		run(brain, WardenConfig.AcquireTime + 0.2, SEEN_ARMED) == "Pursuing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	local far = {
		seesTarget = true,
		targetDistance = WardenConfig.PursueStartDistance + 5,
		nearestDistance = WardenConfig.PursueStartDistance + 5,
		inRestrictedZone = false,
		pursuitArmed = true,
	}
	check(
		"armed but too far: no pursuit",
		run(brain, WardenConfig.AcquireTime + 0.2, far) == "Patrolling"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	check(
		"arriving with nothing found starts a search",
		run(brain, STEP, { arrived = true }) == "Searching"
	)
	check("keeps searching", run(brain, WardenConfig.SearchDuration - 1) == "Searching")
	check("search gives up", run(brain, 1.5) == "Disappearing")
end
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	check("a failed path starts a search", run(brain, STEP, { pathFailed = true }) == "Searching")
	check(
		"search can turn into a pursuit",
		run(brain, WardenConfig.AcquireTime + 0.2, SEEN_ARMED) == "Pursuing"
	)
end
do
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	check(
		"investigation times out",
		run(brain, WardenConfig.InvestigateTimeout + 0.5) == "Searching"
	)
end

-- Pursuing.
local function pursuing(): Brain.Brain
	local brain = fresh()
	run(brain, STEP, { sawIntruder = true })
	run(brain, WardenConfig.AcquireTime + 0.2, SEEN_ARMED)
	assert(brain.state == "Pursuing")
	return brain
end
do
	local brain = pursuing()
	check("a pursuit begins with a warning", Brain.isWarning(brain))
	run(brain, WardenConfig.ChaseWarningTime + 0.1, SEEN_ARMED)
	check("the warning ends", not Brain.isWarning(brain) and brain.state == "Pursuing")
	check(
		"short loss of sight keeps the pursuit",
		run(brain, WardenConfig.LoseIntruderTime - 1, { pursuitArmed = true }) == "Pursuing"
	)
	check("long loss of sight ends it", run(brain, 1.5, { pursuitArmed = true }) == "Searching")
end
do
	local brain = pursuing()
	check(
		"a pursuit is time limited",
		run(brain, WardenConfig.MaxPursuitDuration + 0.5, SEEN_ARMED) == "Disappearing"
	)
end
do
	local brain = pursuing()
	local caught = table.clone(SEEN_RESTRICTED) :: any
	caught.caught = true
	check("a catch in restricted zone ends the pursuit", run(brain, STEP, caught) == "Disappearing")
	run(brain, WardenConfig.FadeTime + 0.2)
	check(
		"a catch gives the longer cooldown",
		brain.state == "Dormant" and brain.cooldown > WardenConfig.EncounterCooldown
	)
	run(brain, WardenConfig.CatchCooldown + 1)
	run(brain, STEP, { wakeRequested = true })
	run(brain, STEP, { nearestDistance = 1 })
	run(brain, WardenConfig.FadeTime + 0.2)
	check(
		"the next encounter uses the normal cooldown again",
		brain.cooldown <= WardenConfig.EncounterCooldown
	)
end
do
	local brain = pursuing()
	local caughtOutside = table.clone(SEEN) :: any
	caughtOutside.caught = true
	check(
		"a catch OUTSIDE restricted zone does NOT end the pursuit",
		run(brain, STEP, caughtOutside) == "Pursuing"
	)
end

-- Everyone gone.
for _, setup in
	{
		{ name = "Patrolling", enter = { wakeRequested = true } },
		{ name = "Investigating", enter = { sawIntruder = true } },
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
	check("staging puts it straight into patrolling", brain.state == "Patrolling")
	check(
		"staged: uses its own flee distance",
		run(brain, 2, { nearestDistance = 15 }) == "Patrolling"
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
check("slower than a sprinting player", WardenConfig.PursueSpeed < PlayerSpeeds.sprint)
check("faster than a walking player while pursuing", WardenConfig.PursueSpeed > PlayerSpeeds.walk)
check("slower than a walking player otherwise", WardenConfig.WalkSpeed < PlayerSpeeds.walk)
check(
	"never appears inside its own flee distance",
	WardenConfig.MinAppearDistance > WardenConfig.ObserveFleeDistance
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
		local stage = WardenConfig.Stages[name]
		check(`stage {name} is configured`, stage ~= nil)
		check(`{name}: slower than a sprint`, stage.PursueSpeed < PlayerSpeeds.sprint)
		check(`{name}: faster than a walk when pursuing`, stage.PursueSpeed > PlayerSpeeds.walk)
		check(`{name}: always leaves some quiet time`, stage.Cooldown >= 5)
		check(
			`{name}: cannot see through the whole station`,
			WardenConfig.PatrolVisionDistance
					* (stage.PatrolVisionRange / WardenConfig.PatrolVisionDistance)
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
				`{name}: sees at least as well as the stage before`,
				stage.PatrolVisionRange >= previous.PatrolVisionRange
			)
		end
		previous = stage
	end
	check("Dormant never visits on its own", WardenConfig.Stages.Dormant.VisitInterval == nil)
	-- Design change: the Warden patrols and chases visible intruders from mission start
	-- (Aware), so only Dormant is guaranteed not to chase.
	check("Dormant never chases", not WardenConfig.Stages.Dormant.Pursues)
	check(
		"Hunting and later chase",
		WardenConfig.Stages.Hunting.Pursues and WardenConfig.Stages.FinalPursuit.Pursues
	)
end

-- Tuning the brain per stage.
do
	local brain = fresh()
	Brain.tune(brain, { LoseIntruderTime = 8, EncounterCooldown = 8 })
	check(
		"tune overrides the given values",
		brain.config.LoseIntruderTime == 8 and brain.config.EncounterCooldown == 8
	)
	check("tune keeps the others", brain.config.AcquireTime == WardenConfig.AcquireTime)
	Brain.tune(brain, { LoseIntruderTime = 6 })
	check(
		"tune starts from the original each time",
		brain.config.EncounterCooldown == WardenConfig.EncounterCooldown
	)
end

print(`{total - failures}/{total} checks passed`)
if failures > 0 then
	error("warden unit tests failed")
end
