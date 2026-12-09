--!strict
-- THE ONE MIND: a shared clue board for THE COPY, THE LISTENER, THE CRAWLER and THE WARDEN.
-- What one monster hears or sees, the others can act on:
--   Listener hears  -> Warden checks strong clues in range, Crawler waits at a vent ahead,
--   THE COPY watches the way to the next objective, and herds the group back when it
--   walks away (it wants the signal sent; GAME_DESIGN_DOCUMENT.md section 2).
-- The director only suggests targets through each AI's adapter.order(); the AIs keep every
-- fairness rule (warning before pursuit, never spawn in sight, cooldowns, speed < sprint).
-- Logs use the [TLS:Director] prefix.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Config.MonsterDirectorConfig)
local Blackboard = require(script.Blackboard)
local Planner = require(script.Planner)

export type Adapter = {
	-- Where the monster is, or nil when it is not in the world.
	getPosition: () -> Vector3?,
	-- True while pursuing or catching; the director never interrupts that.
	isBusy: () -> boolean,
	-- Carry out a suggestion. kind: "Investigate" | "Ambush" | "Watch" | "Herd".
	-- The AI may ignore it (cooldown, tension budget, no valid path).
	order: (kind: string, target: Vector3, reason: string) -> (),
}

local MonsterDirector = {}

local board = Blackboard.new(
	Config.ClueHalfLife,
	Config.ClueMinStrength,
	Config.ClueMergeRadius,
	Config.MaxClues
)
local trend = Planner.newTrend(Config.TrendWindow)
local adapters: { [string]: Adapter } = {}
local lastOrderAt: { [string]: number } = {}
local lastOrder: { [string]: string } = {}
local objective: Vector3? = nil
local copyStage: string? = nil

local function vec(v: Vector3): Blackboard.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function v3(v: Blackboard.Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function fmt(v: Vector3): string
	return string.format("(%d, %d, %d)", v.X, v.Y, v.Z)
end

local function post(kind: string, pos: Vector3, strength: number, source: string, player: Player?)
	Blackboard.post(board, {
		kind = kind,
		pos = vec(pos),
		strength = strength,
		time = os.clock(),
		source = source,
		playerId = if player then player.UserId else nil,
	})
end

-- Each monster AI registers once in its Start(). Re-registering replaces the adapter.
function MonsterDirector.register(name: string, adapter: Adapter)
	adapters[name] = adapter
	lastOrderAt[name] = -math.huge
	print(`[TLS:Director] {name} joined the board`)
end

-- Call from NoiseService for every noise event (sprint, puzzle error, console...).
function MonsterDirector.reportNoise(
	pos: Vector3,
	strength: number,
	source: string,
	player: Player?
)
	post("Noise", pos, strength, source, player)
end

-- Call from ListenerAI when it hears something: worth more than a raw noise.
function MonsterDirector.reportHeard(pos: Vector3, strength: number)
	post("Heard", pos, strength * Config.ListenerBoost, "Listener", nil)
end

-- Call from any AI's senses when it sees a player.
function MonsterDirector.reportSighting(monster: string, player: Player, pos: Vector3)
	post("Sighting", pos, 1, monster, player)
end

-- Call from SliceDirector whenever the current objective changes (nil = none).
function MonsterDirector.setObjective(pos: Vector3?)
	objective = pos
	Planner.resetTrend(trend)
end

-- Call next to CopyAI.setStage with the same stage name.
function MonsterDirector.setCopyStage(stage: string)
	copyStage = stage
end

-- Last order per monster, for Systems/MonsterDebug.
function MonsterDirector.lastOrderFor(name: string): string?
	return lastOrder[name]
end

local function playerPositions(): { Blackboard.Vec }
	local out = {}
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(out, vec(root.Position))
		end
	end
	return out
end

local function taggedPositions(tag: string): { Blackboard.Vec }
	local out = {}
	for _, inst in CollectionService:GetTagged(tag) do
		if inst:IsDescendantOf(Workspace) then
			if inst:IsA("BasePart") then
				table.insert(out, vec(inst.Position))
			elseif inst:IsA("Attachment") then
				table.insert(out, vec(inst.WorldPosition))
			elseif inst:IsA("Model") then
				table.insert(out, vec(inst:GetPivot().Position))
			end
		end
	end
	return out
end

-- THE COPY uses authored vantage points: snap its target to the nearest TLS_CopyVantage.
local function nearestVantage(target: Vector3): Vector3
	local best = target
	local bestD = math.huge
	for _, v in taggedPositions("TLS_CopyVantage") do
		local p = v3(v)
		local d = (p - target).Magnitude
		if d < bestD then
			bestD = d
			best = p
		end
	end
	return best
end

local function tick()
	local now = os.clock()
	Blackboard.prune(board, now)
	local monsters: { [string]: Planner.MonsterView } = {}
	for name, a in adapters do
		local pos = a.getPosition()
		monsters[name] = {
			pos = if pos then vec(pos) else nil,
			busy = a.isBusy(),
			lastOrderAt = lastOrderAt[name] or -math.huge,
		}
	end
	local clue, strength = Blackboard.best(board, now)
	local orders = Planner.plan({
		now = now,
		clues = board.clues,
		clue = clue,
		strength = strength,
		monsters = monsters,
		players = playerPositions(),
		objective = if objective then vec(objective) else nil,
		trend = trend,
		copyStage = copyStage,
		vents = taggedPositions(Config.VentTag),
		config = Config,
	})
	for _, o in orders do
		local adapter = adapters[o.monster]
		if adapter then
			local target = v3(o.target)
			if o.monster == "Copy" then
				target = nearestVantage(target)
			end
			lastOrderAt[o.monster] = now
			lastOrder[o.monster] = `{o.kind} {fmt(target)}: {o.reason}`
			print(`[TLS:Director] {o.monster} -> {lastOrder[o.monster]}`)
			task.spawn(adapter.order, o.kind, target, o.reason)
		end
	end
end

function MonsterDirector.Init() end

function MonsterDirector.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(function()
				tick()
				return true
			end)
			if not ok then
				warn(`[TLS:Director] tick failed: {err}`)
			end
			task.wait(Config.TickSeconds)
		end
	end)
end

return MonsterDirector
