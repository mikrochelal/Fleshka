--!strict
-- All positions are in the room floor frame. A mount faces into the room from an
-- unbroken wall. Shape tests are conservative, including the player's access gap.
export type Rect = { x: number, z: number, sx: number, sz: number }
export type Mount = {
	x: number,
	z: number,
	nx: number,
	nz: number,
	scale: number,
	face: string,
	bounds: Rect,
}
export type Spec = { kind: string, plate: string, face: string?, second: string? }
local Plan = {}
function Plan.clear(box: Rect, obstacles: { Rect }, gap: number): boolean
	for _, other in obstacles do
		if
			math.abs(other.x - box.x) < (other.sx + box.sx) / 2 + gap
			and math.abs(other.z - box.z) < (other.sz + box.sz) / 2 + gap
		then
			return false
		end
	end
	return true
end
function Plan.reserved(
	cfg: any,
	name: string,
	width: number,
	depth: number,
	trials: { string },
	props: { any },
	placement: any
): { Rect }
	local rects: { Rect } = {}
	local function add(x: number, z: number, sx: number, sz: number)
		table.insert(rects, { x = x, z = z, sx = sx, sz = sz })
	end
	for _, p in cfg.KeepClear[name] or {} do
		add(p[1], p[2], p[3], p[4])
	end
	local ix = table.find(trials, name)
	if ix then
		add(-width * 0.35, -depth * 0.35, 3, 2)
		if ix > 1 then
			add(width * 0.32, -depth * 0.34, 3, 0.4)
		end
		for _, sign in { -1, 1 } do
			add(sign * math.min(5, width * 0.28), depth * 0.28, 2.4, 2.4)
		end
	end
	for _, p in props do
		if p.room == name and not p.reuse then
			local q = placement.resolve(p, width, depth)
			for _, box in { q.item, q.stand } do
				add(box.ox, box.oz, box.sx, box.sz)
			end
		end
	end
	return rects
end

function Plan.pick(
	cfg: any,
	walls: { Rect },
	obstacles: { Rect },
	kind: string,
	preference: string?,
	first: Mount?
): Mount?
	local best: Mount? = nil
	local high = -math.huge
	local width = cfg.Widths[kind] or cfg.Width
	for _, wall in walls do
		local along = wall.sx > wall.sz
		local span = math.max(wall.sx, wall.sz)
		local nx = if along then 0 else -math.sign(wall.x)
		local nz = if along then -math.sign(wall.z) else 0
		local face = if nx == 1 then "W" elseif nx == -1 then "E" elseif nz == 1 then "N" else "S"
		if nx + nz == 0 or (first and first.face == face) then
			continue
		end
		local space = span - 2 * cfg.Margin
		local inward = math.min(wall.sx, wall.sz) * 0.5 + cfg.Inset
		-- Prefer full-size equipment, then face preference, then a short sightline from the centre.
		local full = math.min(space / width, 1)
		if full < cfg.MinimumScale then
			continue
		end
		for _, scale in { full, full * 0.78, cfg.MinimumScale } do
			if scale < cfg.MinimumScale then
				continue
			end
			local depth = cfg.Depth * scale
			local length = width * scale
			local play = math.max(0, (space - length) * 0.5)
			for _, bias in { 0, -0.55, 0.55, -1, 1 } do
				local x = wall.x + nx * inward + (if along then play * bias else 0)
				local z = wall.z + nz * inward + (if along then 0 else play * bias)
				local box = {
					x = x + nx * depth * 0.5,
					z = z + nz * depth * 0.5,
					sx = if along then length else depth,
					sz = if along then depth else length,
				}
				if not Plan.clear(box, obstacles, cfg.ServiceGap) then
					continue
				end
				if first and not Plan.clear(box, { first.bounds }, cfg.ServiceGap) then
					continue
				end
				local score = scale * 100
					+ (if face == preference then 17 else 0)
					+ math.min(space, 17) * 0.09
					- math.abs(bias) * 0.25
					- (x * x + z * z) * 0.002
				if
					score > high
					or (score == high and best and (x < best.x or (x == best.x and z < best.z)))
				then
					high = score
					best =
						{ x = x, z = z, nx = nx, nz = nz, scale = scale, face = face, bounds = box }
				end
			end
		end
	end
	return best
end
return Plan
