--!strict
-- Orthographic elevations. X runs left to right as seen from the aisle, Y from
-- the floor, D towards the viewer. Cylinder dimensions describe the final axes.
export type Piece = {
	name: string,
	shape: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: string,
	material: string,
	angle: number,
	text: string?,
}
local Sketch = {}
function Sketch.new(title: string)
	local list: { Piece } = {}
	local function box(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: string,
		material: string?,
		angle: number?
	): Piece
		local p: Piece = {
			name = name,
			shape = "Box",
			x = x,
			y = y,
			z = z,
			w = w,
			h = h,
			d = d,
			color = color,
			material = material or "Metal",
			angle = angle or 0,
		}
		table.insert(list, p)
		return p
	end
	local function disc(
		name: string,
		x: number,
		y: number,
		z: number,
		diameter: number,
		d: number,
		color: string,
		material: string?
	)
		box(name, x, y, z, diameter, diameter, d, color, material).shape = "Dial"
	end
	local function rod(
		name: string,
		x: number,
		y: number,
		z: number,
		diameter: number,
		height: number,
		color: string
	)
		box(name, x, y, z, diameter, height, diameter, color).shape = "Upright"
	end
	local function line(
		name: string,
		x: number,
		y: number,
		x2: number,
		y2: number,
		z: number,
		width: number,
		color: string,
		material: string?
	)
		local dx, dy = x2 - x, y2 - y
		box(
			name,
			(x + x2) / 2,
			(y + y2) / 2,
			z,
			math.sqrt(dx * dx + dy * dy) + width * 0.4,
			width,
			width,
			color,
			material,
			math.atan2(dy, dx)
		)
	end
	local function plate(x: number, y: number, z: number, w: number, h: number, caption: string?)
		box("EnamelTag", x, y, z, w, h, 0.065, "Dark").text = caption or title
	end
	local function gauge(x: number, y: number, z: number, size: number, angle: number)
		disc("Rim", x, y, z, size, 0.14, "Iron")
		disc("Gauge", x, y, z + 0.08, size * 0.85, 0.045, "Ivory", "SmoothPlastic")
		line(
			"Needle",
			x,
			y,
			x + math.cos(angle) * size * 0.35,
			y + math.sin(angle) * size * 0.35,
			z + 0.13,
			0.045,
			"Red"
		)
		disc("Pin", x, y, z + 0.16, 0.1, 0.04, "Dark")
	end
	local function stripe(x: number, y: number, z: number, width: number)
		box("SectorStripe", x, y, z, width, 0.115, 0.045, "Sector")
	end
	return {
		pieces = list,
		box = box,
		disc = disc,
		rod = rod,
		line = line,
		plate = plate,
		gauge = gauge,
		stripe = stripe,
	}
end
return Sketch
