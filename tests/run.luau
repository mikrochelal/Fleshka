--!strict
-- Unit tests for pure-logic modules, run with the standalone Luau CLI: `luau tests/run.luau`
-- Only modules without Roblox API calls can be tested here.

local GameState = require("../src/ReplicatedStorage/Shared/GameState")
local RateLimiter = require("../src/ReplicatedStorage/Shared/RateLimiter")
local PlayerLifecycle = require("../src/ReplicatedStorage/Shared/PlayerLifecycle")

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
