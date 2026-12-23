--!strict
-- Power distribution, manual lifting gear and the flooded levels.
local Art = {}
function Art.Bus(p: any)
	p.box("Cabinet", 0, 3.8, 0.33, 6.72, 7.56, 0.64, "Iron")
	p.box("Bay", 0, 4, 0.68, 6.33, 5.27, 0.1, "Dark")
	for i = -1, 1 do
		local x = i * 2
		for _, y in { 2.15, 5.94 } do
			p.disc("Ceramic", x, y, 0.85, 0.82, 0.4, "Ivory", "SmoothPlastic")
			p.disc("Shoulder", x, y, 1.1, 0.64, 0.14, "Trim")
			p.disc("CeramicCap", x, y, 1.2, 0.53, 0.14, "Ivory")
			p.disc("Lug", x, y, 1.46, 0.24, 0.14, "Steel")
		end
		p.box("CopperBus", x, 4.07, 1.29, 0.43, 4.8, 0.17, "Brass")
		p.box("Fuse", x, 4.1, 1.32, 0.68, 1.66, 0.35, if i == 0 then "Maroon" else "Ivory")
		for _, y in { 3.32, 4.88 } do
			p.box("EndCap", x, y, 1.36, 0.74, 0.28, 0.43, "Steel")
		end
		p.disc("Phase", x, 7.05, 0.72, 0.24, 0.15, if i == 0 then "Black" else "Amber", "Neon")
	end
	p.plate(0, 0.76, 0.69, 4.24, 0.68)
	p.stripe(0, 0.28, 0.69, 6.4)
end

function Art.Valve(p: any)
	for _, x in { -3, 0, 3 } do
		p.rod("Feed", x, 4.1, 0.61, 0.87, 8.2, if x == 0 then "Steel" else "Iron")
		for _, y in { 0.38, 2.52, 5.68, 7.83 } do
			p.rod("Flange", x, y, 0.61, 1.16, 0.25, "Rust")
		end
		p.rod("Band", x, 6.96, 0.61, 0.91, 0.26, "Sector")
	end
	p.line("Header", -3.03, 4, 3.03, 4, 0.63, 0.77, "Iron")
	p.disc("Housing", 0, 4, 1.12, 1.24, 0.58, "Rust")
	for i = 0, 11 do
		local a = i * math.pi / 6
		local x, y = 1.48 * math.cos(a), 4 + 1.48 * math.sin(a)
		p.line(
			"Rim",
			x,
			y,
			1.48 * math.cos(a + math.pi / 6),
			4 + 1.48 * math.sin(a + math.pi / 6),
			1.52,
			0.17,
			"Red"
		)
		if i % 3 == 0 then
			p.line("Spoke", 0, 4, x, y, 1.52, 0.14, "Maroon")
		end
	end
	p.disc("Nut", 0, 4, 1.62, 0.49, 0.21, "Brass")
	p.gauge(-3, 4, 1.16, 1.24, 0.9)
	p.gauge(3, 4, 1.16, 1.24, 2.65)
	p.plate(0, 6.38, 1.11, 3.31, 0.55)
end

function Art.Hoist(p: any)
	for _, x in { -3.87, 3.87 } do
		p.box("Gantry", x, 4, 0.34, 0.45, 8, 0.64, "Iron")
		p.line("Knee", x, 5.55, x * 0.49, 7.47, 0.38, 0.32, "Steel")
		p.box("Foot", x, 0.24, 0.55, 1.22, 0.47, 1.1, "Rust")
	end
	p.box("Beam", 0, 7.67, 0.57, 9.33, 0.81, 1.09, "Yellow")
	p.plate(2.49, 7.67, 1.15, 3.23, 0.54)
	p.box("Trolley", -1.02, 6.82, 0.81, 3.04, 0.91, 1.57, "Dark")
	p.disc("Pulley", -1.02, 6.22, 0.89, 2.07, 0.72, "Steel")
	p.disc("Drum", -1.02, 6.22, 1.27, 1.62, 0.17, "Iron")
	p.disc("Axle", -1.02, 6.22, 1.45, 0.64, 0.23, "Brass")
	for _, x in { -1.85, -0.19 } do
		p.rod("Chain", x, 4.74, 0.94, 0.13, 3.25, "Steel")
	end
	p.box("Block", -1.02, 3.08, 0.96, 2.01, 0.71, 0.9, "Yellow")
	p.line("Shank", -1.02, 2.94, -1.02, 2.37, 1, 0.29, "Steel")
	p.line("Hook", -1.02, 2.4, -1.6, 1.91, 1, 0.28, "Steel")
	p.line("Hook", -1.6, 1.91, -1.19, 1.28, 1, 0.27, "Steel")
	p.line("Hook", -1.2, 1.28, -0.48, 1.43, 1, 0.25, "Steel")
	p.line("Hook", -0.48, 1.43, -0.26, 1.94, 1, 0.18, "Steel")
	for i = 0, 4 do
		p.box("Hazard", 1.3 + 0.56 * i, 0.91, 0.12, 0.32, 1.3, 0.19, "Sector", "Metal", -0.29)
	end
end

function Art.Filter(p: any)
	p.box("Plenum", 0, 4.22, 0.46, 5.88, 6.88, 0.9, "Steel")
	p.disc("Duct", 0, 4.76, 0.95, 5.37, 0.19, "Iron")
	p.disc("Throat", 0, 4.76, 1.07, 4.98, 0.11, "Black")
	for i = 0, 5 do
		local a = i * math.pi / 3
		p.box(
			"Blade",
			math.cos(a) * 1.32,
			4.76 + math.sin(a) * 1.32,
			1.19,
			1.99,
			0.78,
			0.08,
			"Steel",
			"Metal",
			a - 0.28
		)
	end
	p.disc("FanMotor", 0, 4.76, 1.28, 1.24, 0.25, "Dark")
	for i = -4, 4 do
		local y = i * 0.52
		local half = math.sqrt(2.6 ^ 2 - y * y)
		p.line("Guard", -half, 4.76 + y, half, 4.76 + y, 1.47, 0.086, "Iron")
	end
	p.plate(0, 1.49, 0.95, 4.28, 0.6)
	p.stripe(0, 1, 0.95, 5.5)
end

function Art.Breach(p: any)
	p.box("Bulkhead", 0, 4.1, 0.13, 9.4, 8.18, 0.26, "Iron")
	for i = -2, 2 do
		p.box(
			"Sheet",
			i * 1.82,
			4,
			0.31,
			1.79,
			7.85,
			0.13,
			if i == 1 then "Steel" else "Trim",
			"Concrete"
		)
		p.box("Tide", i * 1.82, 1.12, 0.41, 1.78, 2.17, 0.08, "Stain", "Concrete")
	end
	local points = {
		{ -1, 7.98 },
		{ 0.23, 6.21 },
		{ -0.13, 5.11 },
		{ 1.15, 4.37 },
		{ 0.37, 3.62 },
		{ 0.86, 2.21 },
		{
			0.42,
			0.19,
		},
	}
	for j = 2, #points do
		local a, b = points[j - 1], points[j]
		p.line("Fracture", a[1], a[2], b[1], b[2], 0.54, 0.12, "Black")
	end
	p.line("Split", -0.13, 5.11, -1.63, 4.55, 0.54, 0.08, "Black")
	p.line("Split", 1.15, 4.37, 2.35, 5.04, 0.54, 0.08, "Black")
	for _, sign in { -1, 1 } do
		p.line("Brace", sign * 3.1, 0.28, -sign * 3.1, 7.7, 0.98 + 0.21 * sign, 0.38, "Rust")
		p.disc("Rivet", sign * 3.06, 7.69, 1.39, 0.24, 0.11, "Steel")
	end
	p.box("DepthScale", 3.9, 3.67, 0.56, 0.63, 7.18, 0.14, "Ivory")
	for i = 1, 13 do
		p.box(
			"Graduation",
			3.76,
			i * 0.51,
			0.66,
			if i % 2 == 0 then 0.34 else 0.16,
			0.1,
			0.06,
			"Maroon"
		)
	end
	p.plate(-2.01, 6.04, 1.51, 3.58, 0.65)
	p.stripe(-2.01, 5.6, 1.51, 3.58)
end
return Art
