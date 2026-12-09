--!strict
-- Shared clue board for all monsters. Pure logic (no Roblox APIs), tested in
-- tests/monster_director.luau. A clue fades with time; nearby clues of one kind merge.

export type Vec = { x: number, y: number, z: number }
export type Clue = {
	kind: string, -- "Noise" | "Heard" | "Sighting"
	pos: Vec,
	strength: number, -- 0..1+ at the moment it was posted
	time: number,
	source: string, -- what made it: "sprint", "Listener", "Warden", ...
	playerId: number?,
}
export type Board = {
	clues: { Clue },
	halfLife: number,
	minStrength: number,
	mergeRadius: number,
	maxClues: number,
}

local Blackboard = {}

function Blackboard.distance(a: Vec, b: Vec): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Blackboard.new(
	halfLife: number,
	minStrength: number,
	mergeRadius: number,
	maxClues: number
): Board
	return {
		clues = {},
		halfLife = halfLife,
		minStrength = minStrength,
		mergeRadius = mergeRadius,
		maxClues = maxClues,
	}
end

function Blackboard.strength(board: Board, clue: Clue, now: number): number
	local age = math.max(0, now - clue.time)
	return clue.strength * 0.5 ^ (age / board.halfLife)
end

function Blackboard.prune(board: Board, now: number)
	local kept = {}
	for _, c in board.clues do
		if Blackboard.strength(board, c, now) >= board.minStrength then
			table.insert(kept, c)
		end
	end
	board.clues = kept
end

function Blackboard.post(board: Board, clue: Clue)
	Blackboard.prune(board, clue.time)
	for _, c in board.clues do
		if c.kind == clue.kind and Blackboard.distance(c.pos, clue.pos) <= board.mergeRadius then
			-- Refresh: newest position and time, the stronger of the two strengths.
			c.strength = math.max(Blackboard.strength(board, c, clue.time), clue.strength)
			c.pos = clue.pos
			c.time = clue.time
			c.source = clue.source
			c.playerId = clue.playerId or c.playerId
			return
		end
	end
	table.insert(board.clues, clue)
	if #board.clues > board.maxClues then
		-- Drop the weakest.
		table.sort(board.clues, function(a, b)
			return Blackboard.strength(board, a, clue.time)
				> Blackboard.strength(board, b, clue.time)
		end)
		board.clues[#board.clues] = nil
	end
end

-- The strongest clue right now (optionally only of the given kinds), and its strength.
function Blackboard.best(board: Board, now: number, kinds: { string }?): (Clue?, number)
	local best: Clue? = nil
	local bestStrength = 0
	for _, c in board.clues do
		local allowed = kinds == nil or table.find(kinds, c.kind) ~= nil
		if allowed then
			local s = Blackboard.strength(board, c, now)
			if s > bestStrength then
				best = c
				bestStrength = s
			end
		end
	end
	return best, bestStrength
end

return Blackboard
