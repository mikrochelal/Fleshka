--!strict
-- Unit tests for pure-logic modules, run with the standalone Luau CLI: `luau tests/run.luau`
-- Only modules without Roblox API calls can be tested here.

local GameState = require("../src/ReplicatedStorage/Shared/GameState")
local RateLimiter = require("../src/ReplicatedStorage/Shared/RateLimiter")
local PlayerLifecycle = require("../src/ReplicatedStorage/Shared/PlayerLifecycle")
local MissionGateRules = require("../src/ReplicatedStorage/Shared/MissionGateRules")
local InteractionRules = require("../src/ReplicatedStorage/Shared/InteractionRules")
local PowerRules = require("../src/ReplicatedStorage/Shared/PowerRules")
local BreakerPlacement = require("../src/ServerScriptService/Systems/BreakerPlacement")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

-- GameState
check("Lobby -> Loading allowed", GameState.canTransition("Lobby", "Loading"))
check("Lobby -> Playing refused", not GameState.canTransition("Lobby", "Playing"))
check("Intro -> Lobby refused", not GameState.canTransition("Intro", "Lobby"))
check("Playing -> Lobby allowed", GameState.canTransition("Playing", "Lobby"))
check("Ending -> Lobby allowed", GameState.canTransition("Ending", "Lobby"))
check("same phase refused", not GameState.canTransition("Playing", "Playing"))
check("parsePhase accepts a phase", GameState.parsePhase("Finale", "Lobby") == "Finale")
check("parsePhase falls back on junk", GameState.parsePhase("Nope", "Lobby") == "Lobby")

-- Documents remain readable while mission prompts stay tied to their active step.
check(
	"documents are readable outside their former objective",
	MissionGateRules.isAvailable("RestorePower", { "ReadStartupMemo" }, true)
)
check(
	"the replicated objective index resolves the current story id",
	MissionGateRules.currentObjectiveId(3, {
		{ id = "EnterStation" },
		{ id = "UnlockAccessControl" },
		{ id = "FindPowerControls" },
	}) == "FindPowerControls"
)
check(
	"invalid objective indexes do not unlock interactions",
	MissionGateRules.currentObjectiveId(0, { { id = "EnterStation" } }) == nil
)
check(
	"task prompts remain restricted to their active objective",
	not MissionGateRules.isAvailable("RestorePower", { "UnlockAccessControl" })
)
check(
	"task prompts are available during their active objective",
	MissionGateRules.isAvailable("RestorePower", { "RestorePower" })
)
check(
	"ordinary interactions keep the shared line-of-sight policy",
	InteractionRules.requiresLineOfSight(true, nil)
)
check(
	"wall-mounted controls can opt out of prompt line-of-sight",
	not InteractionRules.requiresLineOfSight(true, false)
)
check(
	"an object can explicitly require line-of-sight",
	InteractionRules.requiresLineOfSight(false, true)
)
check(
	"tall wall-control prompts stay near the camera center",
	math.abs(InteractionRules.promptOffsetY(4) - 1.07) < 0.001
)
check(
	"small interaction prompts keep a minimum offset",
	InteractionRules.promptOffsetY(0.5) == 0.85
)
check(
	"large interaction prompts stay within the screen-safe offset",
	InteractionRules.promptOffsetY(12) == 1.55
)

-- Breakers can be engaged in any order, never toggle off, and gate the main lever until complete.
local noBreakers: { number } = {}
local fourthFirst = PowerRules.engage(noBreakers, 4, 4)
check(
	"the fourth breaker can be engaged first",
	fourthFirst.changed and fourthFirst.engaged[1] == 4
)
check("engaging does not mutate prior progress", #noBreakers == 0)
local duplicate = PowerRules.engage(fourthFirst.engaged, 4, 4)
check("an engaged breaker cannot be toggled off", not duplicate.changed)
check("invalid breaker IDs are refused", not PowerRules.engage(fourthFirst.engaged, 5, 4).changed)
check("main lever stays gated before all breakers", not PowerRules.isComplete({ 1, 4, 2 }, 4))
check("all four breakers permit the main lever", PowerRules.isComplete({ 4, 1, 3, 2 }, 4))
check("remaining count reflects unique engaged controls", PowerRules.remaining({ 4, 1 }, 4) == 2)
check("missing map breakers preserve the lever-only fallback", PowerRules.isComplete({}, 0))

-- Breaker anchors must sit in front of the one-stud room walls, not inside the wall geometry.
local breakerRoom = { x = 24, y = 12, z = 14 }
local breakerDepth = 0.6
local wallThickness = 1
local wallClearance = 0.04
local centerHeight = 5.2
local northPanel = BreakerPlacement.localTransform(
	"North",
	0.5,
	breakerRoom,
	breakerDepth,
	wallThickness,
	wallClearance,
	centerHeight
)
local southPanel = BreakerPlacement.localTransform(
	"South",
	0.5,
	breakerRoom,
	breakerDepth,
	wallThickness,
	wallClearance,
	centerHeight
)
local eastPanel = BreakerPlacement.localTransform(
	"East",
	0.5,
	breakerRoom,
	breakerDepth,
	wallThickness,
	wallClearance,
	centerHeight
)
local westPanel = BreakerPlacement.localTransform(
	"West",
	0.5,
	breakerRoom,
	breakerDepth,
	wallThickness,
	wallClearance,
	centerHeight
)
check(
	"north breaker anchor clears wall thickness",
	northPanel ~= nil and northPanel.z + breakerDepth / 2 < breakerRoom.z / 2 - wallThickness
)
check(
	"south breaker anchor clears wall thickness",
	southPanel ~= nil and southPanel.z - breakerDepth / 2 > -breakerRoom.z / 2 + wallThickness
)
check(
	"east breaker anchor clears wall thickness",
	eastPanel ~= nil and eastPanel.x + breakerDepth / 2 < breakerRoom.x / 2 - wallThickness
)
check(
	"west breaker anchor clears wall thickness",
	westPanel ~= nil and westPanel.x - breakerDepth / 2 > -breakerRoom.x / 2 + wallThickness
)
check(
	"breaker anchors mount at eye-level above floor",
	northPanel ~= nil and math.abs(northPanel.y - (-breakerRoom.y / 2 + centerHeight)) < 0.001
)
check(
	"breaker wall orientations face into the room",
	northPanel ~= nil
		and southPanel ~= nil
		and eastPanel ~= nil
		and westPanel ~= nil
		and northPanel.yaw == 0
		and math.abs(southPanel.yaw - math.pi) < 0.001
		and math.abs(eastPanel.yaw - math.pi / 2) < 0.001
		and math.abs(westPanel.yaw + math.pi / 2) < 0.001
)
check(
	"breaker site clamps invalid wall positions",
	(BreakerPlacement.localTransform(
		"East",
		0,
		breakerRoom,
		breakerDepth,
		wallThickness,
		wallClearance,
		centerHeight
	) or { z = math.huge }).z == -3.8
)
check(
	"breaker placement rejects unknown wall faces",
	BreakerPlacement.localTransform(
		"Ceiling",
		0.5,
		breakerRoom,
		breakerDepth,
		wallThickness,
		wallClearance,
		centerHeight
	) == nil
)

-- The full story order must be walkable.
local order: { GameState.Phase } =
	{ "Lobby", "Loading", "Intro", "Playing", "Finale", "Ending", "Lobby" }
for index = 1, #order - 1 do
	check(
		`story step {order[index]} -> {order[index + 1]}`,
		GameState.canTransition(order[index], order[index + 1])
	)
end

-- RateLimiter: burst of 3, refilling one token every 2 seconds.
local limiter = RateLimiter.new(3, 0.5)
check("burst call 1", limiter:allow("a", 0))
check("burst call 2", limiter:allow("a", 0))
check("burst call 3", limiter:allow("a", 0))
check("burst exhausted", not limiter:allow("a", 0))
check("other key unaffected", limiter:allow("b", 0))
check("not refilled after 1s", not limiter:allow("a", 1))
check("refilled after 2s", limiter:allow("a", 2))
check("only one token refilled", not limiter:allow("a", 2))
check("clock going backwards is safe", not limiter:allow("a", 1))

-- Refill never exceeds the burst size.
local capped = RateLimiter.new(2, 10)
check("cap call 1", capped:allow("k", 0))
check("cap call 2 after long idle", capped:allow("k", 1000))
check("cap call 3", capped:allow("k", 1000))
check("cap holds at burst", not capped:allow("k", 1000))

capped:forget("k")
check("forget resets the bucket", capped:allow("k", 1000))

-- Descent handoff. A completed camera sequence cannot start a mission by itself.
for _, state in { "Gathering", "Playing", "Handoff", "Complete", "Cancelled" } do
	for _, playable in { true, false } do
		for _, arrived in { true, false } do
			local terminal = state == "Complete" or state == "Cancelled"
			check(
				`station gate: {state}, playable={playable}, arrived={arrived}`,
				GameState.canStartAfterDescent(state, playable, arrived)
					== (terminal and playable and arrived)
			)
		end
	end
end
check("nil state does not start mission", not GameState.canStartAfterDescent(nil, true, true))
check("missing playable flag", not GameState.canStartAfterDescent("Complete", nil, true))
check("malformed playable flag", not GameState.canStartAfterDescent("Complete", "true", true))
check("replication pending", GameState.waitingForStation(nil))
for _, phase in { "Lobby", "Loading", "Intro" } do
	check("film owns camera in " .. phase, GameState.waitingForStation(phase))
end
for _, phase in { "Playing", "Finale", "Ending" } do
	check("game owns camera in " .. phase, not GameState.waitingForStation(phase))
end
local occupied: { [number]: boolean } = {}
for _, mark in { "D", "B", "A", "C" } do
	local slot = PlayerLifecycle.pickSlot(mark, occupied, 4)
	check("formation " .. mark, slot == string.byte(mark) - string.byte("A") + 1)
	if slot then
		occupied[slot] = true
	end
end
check("no fifth slot", PlayerLifecycle.pickSlot(nil, occupied, 4) == nil)
occupied[2] = nil
check("late player reuses vacancy", PlayerLifecycle.pickSlot(nil, occupied, 4) == 2)
check("duplicate mark does not stack", PlayerLifecycle.pickSlot("C", occupied, 4) == 2)
check("unknown mark", PlayerLifecycle.pickSlot("Z", {}, 4) == 1)

-- PlayerLifecycle
local lifecycle = PlayerLifecycle.new()
local mockPlayer = {} -- mock player object
local mockCharacter = {} -- mock character object

-- activate returns true only on first call
check("activate first call returns true", PlayerLifecycle.activate(lifecycle, mockPlayer))
check("activate second call returns false", not PlayerLifecycle.activate(lifecycle, mockPlayer))
check("isActive after activate", PlayerLifecycle.isActive(lifecycle, mockPlayer))

-- claimCharacter fails before activate
local lifecycle2 = PlayerLifecycle.new()
check(
	"claimCharacter fails without activate",
	not PlayerLifecycle.claimCharacter(lifecycle2, mockPlayer, mockCharacter)
)

-- claimCharacter works after activate
local lifecycle3 = PlayerLifecycle.new()
PlayerLifecycle.activate(lifecycle3, mockPlayer)
check(
	"claimCharacter succeeds after activate",
	PlayerLifecycle.claimCharacter(lifecycle3, mockPlayer, mockCharacter)
)
check(
	"isCurrentCharacter after claim",
	PlayerLifecycle.isCurrentCharacter(lifecycle3, mockPlayer, mockCharacter)
)
check(
	"claimCharacter fails for same character",
	not PlayerLifecycle.claimCharacter(lifecycle3, mockPlayer, mockCharacter)
)

-- deactivate clears state
local lifecycle4 = PlayerLifecycle.new()
PlayerLifecycle.activate(lifecycle4, mockPlayer)
PlayerLifecycle.claimCharacter(lifecycle4, mockPlayer, mockCharacter)
check("deactivate returns true", PlayerLifecycle.deactivate(lifecycle4, mockPlayer))
check("isActive after deactivate", not PlayerLifecycle.isActive(lifecycle4, mockPlayer))
check(
	"isCurrentCharacter after deactivate",
	not PlayerLifecycle.isCurrentCharacter(lifecycle4, mockPlayer, mockCharacter)
)
check("deactivate twice returns false", not PlayerLifecycle.deactivate(lifecycle4, mockPlayer))

print(`{total - failures}/{total} checks passed`)
if failures > 0 then
	error("unit tests failed")
end
