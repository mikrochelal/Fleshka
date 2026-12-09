--!strict
-- Decides which monster should do what, from the clue board and where the group is going.
-- Pure logic (no Roblox APIs), tested in tests/monster_director.luau. It returns suggested
-- orders only; each monster AI decides how to carry them out within its fairness rules.
-- No requires, so the standalone test runner can load it directly.

export type Vec = { x: number, y: number, z: number }
export type Clue = {
	kind: string,
	pos: Vec,
	strength: number,
	time: number,
	source: string,
	playerId: number?,
}

export type MonsterView = {
	pos: Vec?, -- nil when the monster is not in the world (Dormant)
	busy: boolean, -- true while pursuing or catching: never interrupted
	lastOrderAt: number,
}

export type Order = { monster: string, kind: string, target: Vec, reason: string }

export type Trend = { samples: { { t: number, d: number } }, window: number, awaySince: number? }

export type Input = {
	now: number,
	clues: { Clue }, -- every live clue (for the group's heading)
	clue: Clue?, -- the strongest clue right now
	strength: number, -- its current strength
	monsters: { [string]: MonsterView },
	players: { Vec },
	objective: Vec?,
	trend: Trend,
	copyStage: string?,
	vents: { Vec },
	config: any,
}

local Planner = {}

local function distance(a: Vec, b: Vec): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function add(a: Vec, b: Vec): Vec
	return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end
local function sub(a: Vec, b: Vec): Vec
	return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end
local function scale(a: Vec, s: number): Vec
	return { x = a.x * s, y = a.y * s, z = a.z * s }
end
local function flatUnit(a: Vec): Vec?
	local len = math.sqrt(a.x * a.x + a.z * a.z)
	if len < 1e-3 then
		return nil
	end
	return { x = a.x / len, y = 0, z = a.z / len }
end

function Planner.centroid(players: { Vec }): Vec?
	if #players == 0 then
		return nil
	end
	local s = { x = 0, y = 0, z = 0 }
	for _, p in players do
		s = add(s, p)
	end
	return scale(s, 1 / #players)
end

function Planner.newTrend(window: number): Trend
	return { samples = {}, window = window, awaySince = nil }
end

-- Records the group's distance to the objective and drops samples older than the window.
function Planner.pushTrend(trend: Trend, now: number, distance: number)
	table.insert(trend.samples, { t = now, d = distance })
	while #trend.samples > 0 and now - trend.samples[1].t > trend.window do
		table.remove(trend.samples, 1)
	end
end

function Planner.resetTrend(trend: Trend)
	trend.samples = {}
	trend.awaySince = nil
end

-- Studs per second; negative = getting closer to the objective. 0 with fewer than 2 samples.
function Planner.slope(trend: Trend): number
	local n = #trend.samples
	if n < 2 then
		return 0
	end
	local first, last = trend.samples[1], trend.samples[n]
	local dt = last.t - first.t
	if dt <= 0 then
		return 0
	end
	return (last.d - first.d) / dt
end

-- Direction the group is moving, from the two newest sightings of any player.
function Planner.heading(clues: { Clue }): Vec?
	local newest: Clue? = nil
	local previous: Clue? = nil
	for _, c in clues do
		if c.kind == "Sighting" or c.kind == "Noise" or c.kind == "Heard" then
			if newest == nil or c.time > newest.time then
				previous = newest
				newest = c
			elseif previous == nil or c.time > previous.time then
				previous = c
			end
		end
	end
	if newest and previous then
		return flatUnit(sub(newest.pos, previous.pos))
	end
	return nil
end

local function ready(input: Input, name: string): MonsterView?
	local m = input.monsters[name]
	if not m or m.busy then
		return nil
	end
	if input.now - m.lastOrderAt < input.config.OrderCooldown then
		return nil
	end
	return m
end

local function nearestVent(input: Input, point: Vec): Vec?
	local best: Vec? = nil
	local bestD = math.huge
	for _, v in input.vents do
		local tooClose = false
		for _, p in input.players do
			if distance(v, p) < input.config.CrawlerMinPlayerDistance then
				tooClose = true
				break
			end
		end
		if not tooClose then
			local d = distance(v, point)
			if d < bestD then
				bestD = d
				best = v
			end
		end
	end
	return best
end

-- Returns the orders for this tick. Mutates input.trend.awaySince only.
function Planner.plan(input: Input): { Order }
	local cfg = input.config
	local orders: { Order } = {}
	local clue, strength = input.clue, input.strength

	-- Listener: the ears. Goes to anything it can hear about.
	if clue and strength >= cfg.ListenerThreshold and ready(input, "Listener") then
		table.insert(orders, {
			monster = "Listener",
			kind = "Investigate",
			target = clue.pos,
			reason = `{clue.kind} from {clue.source} ({string.format("%.2f", strength)})`,
		})
	end

	-- Warden: only strong clues within its range, so it stays a territory hunter.
	local warden = ready(input, "Warden")
	if clue and warden and warden.pos and strength >= cfg.WardenThreshold then
		if distance(warden.pos, clue.pos) <= cfg.WardenRange then
			table.insert(orders, {
				monster = "Warden",
				kind = "Investigate",
				target = clue.pos,
				reason = `checks strong {clue.kind} from {clue.source}`,
			})
		end
	end

	-- Crawler: waits at a vent ahead of where the group is heading.
	local centre = Planner.centroid(input.players)
	local heading = Planner.heading(input.clues)
	if centre and heading and #input.vents > 0 and ready(input, "Crawler") then
		local ahead = add(centre, scale(heading, cfg.CrawlerLead))
		local vent = nearestVent(input, ahead)
		if vent then
			table.insert(orders, {
				monster = "Crawler",
				kind = "Ambush",
				target = vent,
				reason = "cuts off the group's route",
			})
		end
	end

	-- THE COPY: herds the group toward the next objective, because it wants the signal sent.
	local mode = input.copyStage and cfg.ShepherdStages[input.copyStage]
	if centre and input.objective and mode then
		local objective = input.objective :: Vec
		Planner.pushTrend(input.trend, input.now, distance(centre, objective))
		local s = Planner.slope(input.trend)
		if s > cfg.AwaySlope then
			input.trend.awaySince = input.trend.awaySince or input.now
		else
			input.trend.awaySince = nil
		end
		if ready(input, "Copy") then
			local awayFor = if input.trend.awaySince then input.now - input.trend.awaySince else 0
			if mode == "herd" and awayFor >= cfg.AwaySeconds then
				local wrongSide = flatUnit(sub(centre, objective))
				if wrongSide then
					table.insert(orders, {
						monster = "Copy",
						kind = "Herd",
						target = add(centre, scale(wrongSide, cfg.HerdOffset)),
						reason = `group walked away from the objective for {math.floor(awayFor)}s`,
					})
				end
			elseif s < cfg.ApproachSlope then
				local waitAt = add(centre, scale(sub(objective, centre), cfg.WatchFraction))
				table.insert(orders, {
					monster = "Copy",
					kind = "Watch",
					target = waitAt,
					reason = "waits on the way to the objective",
				})
			end
		end
	end

	return orders
end

return Planner
