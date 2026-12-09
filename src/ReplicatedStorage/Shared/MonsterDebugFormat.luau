--!strict
-- Text shown above a monster by the Studio-only X-ray. Pure, tested in tests/monster_debug.luau.

export type Vec = { x: number, y: number, z: number }
export type View = {
	name: string?,
	state: string?,
	stage: string?,
	order: string?,
	why: string?,
	target: Vec?,
	lastKnown: Vec?,
	lastNoise: Vec?,
	self: Vec,
}

local MonsterDebugFormat = {}

local function dist(a: Vec, b: Vec): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function far(label: string, from: Vec, to: Vec?): string?
	if not to then
		return nil
	end
	return `{label}: {math.floor(dist(from, to) + 0.5)} studs`
end

function MonsterDebugFormat.lines(v: View): { string }
	local out = {}
	local head = (v.name or "?") .. " · " .. (v.state or "?")
	if v.stage then
		head ..= " · " .. v.stage
	end
	table.insert(out, head)
	for _, line in
		{
			far("target", v.self, v.target),
			far("last seen player", v.self, v.lastKnown),
			far("last noise", v.self, v.lastNoise),
		}
	do
		if line then
			table.insert(out, line)
		end
	end
	if v.order then
		table.insert(out, "order: " .. v.order)
	end
	if v.why then
		table.insert(out, "why: " .. v.why)
	end
	return out
end

function MonsterDebugFormat.text(v: View): string
	return table.concat(MonsterDebugFormat.lines(v), "\n")
end

return MonsterDebugFormat
