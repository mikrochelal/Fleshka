--!strict
-- Unit tests for Systems/MonsterDirector/Blackboard and Planner (standalone Luau CLI).
-- NOTE for integration: match the require style used by the existing tests in this folder.
local Blackboard = require("../src/ServerScriptService/Systems/MonsterDirector/Blackboard")
local Planner = require("../src/ServerScriptService/Systems/MonsterDirector/Planner")
local Config = require("../src/ReplicatedStorage/Config/MonsterDirectorConfig")

local passed, failed = 0, 0
local function check(name: string, cond: boolean)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end
local function v(x: number, y: number, z: number)
	return { x = x, y = y, z = z }
end
local function clue(kind: string, pos: any, strength: number, time: number): any
	return { kind = kind, pos = pos, strength = strength, time = time, source = "test" }
end

-- Blackboard ---------------------------------------------------------------
do
	local b = Blackboard.new(10, 0.05, 12, 4)
	Blackboard.post(b, clue("Noise", v(0, 0, 0), 1, 0))
	check("decay half-life", near(Blackboard.strength(b, b.clues[1], 10), 0.5))
	Blackboard.post(b, clue("Noise", v(5, 0, 0), 0.3, 1))
	check("same kind nearby merges", #b.clues == 1)
	check("merge moves to newest position", b.clues[1].pos.x == 5)
	check("merge keeps stronger strength", b.clues[1].strength > 0.9)
	Blackboard.post(b, clue("Sighting", v(5, 0, 0), 0.2, 1))
	check("other kind does not merge", #b.clues == 2)
	local best, s = Blackboard.best(b, 1)
	check("best is the strongest", best ~= nil and (best :: any).kind == "Noise" and s > 0.9)
	local onlySight = Blackboard.best(b, 1, { "Sighting" })
	check("best filters kinds", onlySight ~= nil and (onlySight :: any).kind == "Sighting")
	Blackboard.prune(b, 200)
	check("old clues are forgotten", #b.clues == 0)
	for i = 1, 6 do
		Blackboard.post(b, clue("Noise", v(i * 100, 0, 0), i / 10, 300))
	end
	check("board is capped", #b.clues == 4)
	local _, top = Blackboard.best(b, 300)
	check("cap drops the weakest", near(top, 0.6))
end

-- Planner ------------------------------------------------------------------
local function baseInput(now: number): any
	return {
		now = now,
		clues = {},
		clue = nil,
		strength = 0,
		monsters = {},
		players = {},
		objective = nil,
		trend = Planner.newTrend(Config.TrendWindow),
		copyStage = nil,
		vents = {},
		config = Config,
	}
end
local function find(orders: { any }, monster: string): any
	for _, o in orders do
		if o.monster == monster then
			return o
		end
	end
	return nil
end
local idle = function(pos: any): any
	return { pos = pos, busy = false, lastOrderAt = -math.huge }
end

do -- Listener hears a medium clue; Warden ignores it.
	local input = baseInput(100)
	input.clue = clue("Noise", v(0, 0, 0), 0.5, 100)
	input.strength = 0.5
	input.monsters = { Listener = idle(v(80, 0, 0)), Warden = idle(v(50, 0, 0)) }
	local orders = Planner.plan(input)
	check("listener investigates", find(orders, "Listener") ~= nil)
	check("warden ignores weak clue", find(orders, "Warden") == nil)
end

do -- Strong clue: Warden checks it only when in range.
	local input = baseInput(100)
	input.clue = clue("Heard", v(0, 0, 0), 0.8, 100)
	input.strength = 0.8
	input.monsters = { Warden = idle(v(50, 0, 0)) }
	check("warden checks strong clue in range", find(Planner.plan(input), "Warden") ~= nil)
	input.monsters = { Warden = idle(v(500, 0, 0)) }
	check("warden stays in territory", find(Planner.plan(input), "Warden") == nil)
end

do -- Busy and cooling-down monsters get no orders.
	local input = baseInput(100)
	input.clue = clue("Noise", v(0, 0, 0), 0.9, 100)
	input.strength = 0.9
	input.monsters = { Listener = { pos = v(1, 0, 0), busy = true, lastOrderAt = -math.huge } }
	check("pursuit is never interrupted", #Planner.plan(input) == 0)
	input.monsters = { Listener = { pos = v(1, 0, 0), busy = false, lastOrderAt = 98 } }
	check("order cooldown respected", #Planner.plan(input) == 0)
end

do -- Crawler waits at the vent ahead, never one too close to a player.
	local input = baseInput(3)
	input.clues = { clue("Sighting", v(0, 0, 0), 1, 1), clue("Sighting", v(10, 0, 0), 1, 2) }
	input.players = { v(10, 0, 0) }
	input.vents = { v(15, 0, 0), v(-30, 0, 0), v(50, 0, 0) }
	input.monsters = { Crawler = idle(nil) }
	local o = find(Planner.plan(input), "Crawler")
	check("crawler ambushes ahead", o ~= nil and o.kind == "Ambush" and o.target.x == 50)
	input.vents = { v(15, 0, 0) }
	check(
		"crawler never picks a vent next to a player",
		find(Planner.plan(input), "Crawler") == nil
	)
end

do -- THE COPY herds the group back when it walks away from the objective.
	local trend = Planner.newTrend(Config.TrendWindow)
	local herd: any = nil
	local herdAt = -1
	for t = 0, 15 do
		local input = baseInput(t)
		input.trend = trend
		input.copyStage = "Hunting"
		input.objective = v(0, 0, 0)
		input.players = { v(10 + 2 * t, 0, 0) }
		input.monsters = { Copy = idle(nil) }
		local o = find(Planner.plan(input), "Copy")
		if o and o.kind == "Herd" then
			herd = o
			herdAt = t
			break
		end
	end
	check("copy herds after AwaySeconds", herd ~= nil and herdAt >= Config.AwaySeconds)
	check("copy appears on the far side", herd ~= nil and herd.target.x > 10 + 2 * herdAt)
end

do -- THE COPY waits on the way when the group heads to the objective.
	local trend = Planner.newTrend(Config.TrendWindow)
	local watch: any = nil
	for t = 0, 3 do
		local input = baseInput(t)
		input.trend = trend
		input.copyStage = "Aware"
		input.objective = v(0, 0, 0)
		input.players = { v(100 - 3 * t, 0, 0) }
		input.monsters = { Copy = idle(nil) }
		local o = find(Planner.plan(input), "Copy")
		if o then
			watch = o
			break
		end
	end
	check("copy watches ahead", watch ~= nil and watch.kind == "Watch")
	check(
		"watch point is between group and objective",
		watch ~= nil and watch.target.x > 0 and watch.target.x < 100
	)
end

do -- No shepherding before Aware or during the final pursuit.
	for _, stage in { "Dormant", "FinalPursuit" } do
		local trend = Planner.newTrend(Config.TrendWindow)
		local any = false
		for t = 0, 15 do
			local input = baseInput(t)
			input.trend = trend
			input.copyStage = stage
			input.objective = v(0, 0, 0)
			input.players = { v(10 + 2 * t, 0, 0) }
			input.monsters = { Copy = idle(nil) }
			if find(Planner.plan(input), "Copy") then
				any = true
			end
		end
		check("no shepherding at stage " .. stage, not any)
	end
end

print(`monster_director: {passed} passed, {failed} failed`)
if failed > 0 then
	error("monster_director tests failed")
end
