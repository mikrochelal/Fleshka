--!strict
local Rules = {}
export type Plan = { kind: string, room: string, sequence: { number } }
function Rules.plan(seed: number, size: number, rooms: { string }, pool: { string }): { Plan }
	local n = math.clamp(size, 1, 4)
	local state = seed % 2147483647
	local function roll(limit: number): number
		state = (state * 48271 + 1) % 2147483647
		return state % limit + 1
	end
	local tasks = table.clone(pool)
	for i = #tasks, 4, -1 do
		local j = roll(i - 2) + 2
		tasks[i], tasks[j] = tasks[j], tasks[i]
	end
	local plan: { Plan } = {}
	for i = 1, math.min(4 + n, #tasks, #rooms) do
		local kind = tasks[i]
		local sequence = {}
		local contacts = { 1, 2, 3, 4 }
		for _ = 1, (if kind == "Frequency" then 1 elseif kind == "Code" then 4 else math.min(4, n + 2)) do
			table.insert(sequence, assert(table.remove(contacts, roll(#contacts))))
		end
		table.insert(plan, { kind = kind, room = rooms[i], sequence = sequence })
	end
	return plan
end
function Rules.accept(
	kind: string,
	first: number?,
	nextId: number,
	living: number,
	age: number,
	window: number
): boolean
	if not first then
		return false
	end
	if kind == "Delivery" then
		return first == nextId
	end
	return age <= window and (living <= 1 or first ~= nextId)
end
function Rules.tension(
	elapsed: number,
	progress: number,
	missing: number,
	spread: number,
	scale: number
): number
	return math.clamp(
		math.floor((elapsed / 9 + progress * 1.7 + missing * 5 + spread * 6) * scale),
		0,
		100
	)
end
return Rules
