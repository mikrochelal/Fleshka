--!strict
-- The missing night watch, a live trace on an idle rack and the last tape.
local Art = {}
function Art.Roster(p: any)
	p.box("Back", 0, 4.87, 0.14, 5.23, 4.6, 0.27, "Iron")
	p.box("Felt", 0, 4.86, 0.305, 4.92, 4.22, 0.09, "Green", "Fabric")
	p.plate(-0.58, 6.45, 0.42, 3.35, 0.61)
	p.stripe(-0.58, 6.00, 0.38, 3.35)
	p.disc("Clock", 1.58, 6.13, 0.46, 1.42, 0.22, "Dark")
	p.disc("ClockFace", 1.58, 6.13, 0.59, 1.21, 0.06, "Ivory", "SmoothPlastic")
	p.line("Hour", 1.58, 6.13, 1.92, 6.10, 0.66, 0.062, "Iron")
	p.line("Minute", 1.58, 6.13, 2.06, 6.29, 0.68, 0.045, "Red")
	for row = 1, 2 do
		local y = 6.5 - 1.42 * row
		p.box("Rail", 0, y + 0.34, 0.4, 4.7, 0.1, 0.11, "Trim")
		for i = 0, 4 do
			local x = (i - 2) * 0.91
			p.disc("Peg", x, y + 0.32, 0.53, 0.105, 0.17, "Brass")
			if row == 2 and i == 3 then
				p.box("Vacancy", x, y - 0.1, 0.377, 0.65, 0.82, 0.04, "Dark")
				p.box("LostTag", x, y - 0.1, 0.42, 0.49, 0.33, 0.06, "Red").text = "09"
				continue
			end
			p.box(
				"Pass",
				x,
				y - 0.09,
				0.52,
				0.62,
				0.85,
				0.075,
				"Paper",
				"SmoothPlastic",
				if i == 0 then 0.09 else 0
			)
			p.box("Portrait", x - 0.1, y, 0.57, 0.27, 0.32, 0.04, "Steel")
			p.box(
				"Punch",
				x,
				y - 0.33,
				0.57,
				0.48,
				0.085,
				0.035,
				if i == 2 then "Rust" else "Sector"
			)
		end
	end
	p.box("Catch", 0, 2.53, 0.39, 5.22, 0.13, 0.78, "Steel")
end

function Art.Schematic(p: any)
	p.box("RailMap", 0, 5, 0.16, 9.33, 4.9, 0.31, "Iron")
	p.box("Slate", 0, 5, 0.33, 9.05, 4.54, 0.06, "Dark")
	p.plate(-2.44, 6.75, 0.41, 3.68, 0.64)
	p.stripe(2.4, 6.76, 0.412, 3.7)
	p.line("Main", -3.94, 4.82, 3.88, 4.82, 0.425, 0.089, "Ivory")
	for i = -3, 3 do
		local x = i * 1.16
		local y = if i % 2 == 0 then 5.96 else 3.76
		p.line("Spur", x, 4.82, x, y, 0.445, 0.07, "Sector")
		p.disc("Station", x, 4.82, 0.50, 0.29, 0.12, "Steel")
		p.disc(
			"Lamp",
			x,
			4.82,
			0.58,
			0.175,
			0.05,
			if i == 1 then "Red" else "Amber",
			if i <= 1 then "Neon" else "Metal"
		)
		p.box("Block", x, y, 0.46, 0.54, 0.24, 0.14, if i == 1 then "Rust" else "Silver")
	end
	p.box("Key", -2.8, 3.14, 0.42, 2.7, 0.28, 0.05, "Trim").text = "A    B    C    D"
	for _, x in { -3.87, 3.87 } do
		p.rod("Duct", x, 1.29, 0.2, 0.26, 2.58, "Steel")
		p.rod("Collar", x, 0.68, 0.2, 0.37, 0.22, "Iron")
	end
end

function Art.Scope(p: any)
	p.box("Rack", 0, 3.6, 0.4, 6.37, 7.2, 0.8, "Iron")
	p.box("CRT", -0.68, 4.82, 0.91, 4.38, 3.85, 0.29, "Steel")
	p.box("Glass", -0.68, 4.83, 1.075, 4, 3.44, 0.08, "Dark", "SmoothPlastic")
	for i = 1, 5 do
		p.box("SweepGrid", -2.68 + i * 0.66, 4.83, 1.13, 0.033, 3.38, 0.025, "Lens")
	end
	for i = 1, 4 do
		p.box("Axis", -0.68, 3.1 + i * 0.686, 1.13, 3.98, 0.034, 0.025, "Lens")
	end
	local points = { 0, -0.12, 0.09, 0.13, -0.28, 1.28, -1.03, 0.22, 0.11, 0.21, 0.03, 0.02, 0.08 }
	for i = 1, #points - 1 do
		local x = -2.51 + (i - 1) * 0.307
		p.line(
			"Trace",
			x,
			4.78 + points[i],
			x + 0.307,
			4.78 + points[i + 1],
			1.195,
			0.052,
			"Cyan",
			"Neon"
		)
	end
	p.gauge(2.16, 5.8, 1, 1.2, 1.14)
	for i = 0, 3 do
		p.disc(
			"Tuner",
			1.9 + (i % 2) * 0.59,
			4.5 - math.floor(i / 2) * 0.73,
			1.01,
			0.44,
			0.44,
			"Black"
		)
	end
	p.box("Shelf", 0, 2.66, 0.84, 6.74, 0.19, 1.68, "Trim")
	for i = 1, 6 do
		p.box("Vent", -1.27, 0.41 + i * 0.28, 0.832, 2.82, 0.12, 0.08, "Black")
	end
	p.plate(1.63, 1.54, 0.85, 2.75, 0.5)
	p.stripe(1.65, 1.09, 0.86, 2.65)
end

function Art.Radio(p: any)
	p.box("Receiver", -0.55, 4.65, 0.53, 5.35, 3.8, 1.05, "Iron")
	p.box("Bezel", -0.55, 4.65, 1.09, 5.08, 3.49, 0.12, "Green")
	p.box("Band", -0.55, 5.57, 1.17, 4.58, 0.85, 0.07, "Dark")
	for i = -7, 7 do
		p.box(
			"Tick",
			-0.55 + i * 0.28,
			5.7,
			1.23,
			0.035,
			if i % 3 == 0 then 0.41 else 0.21,
			0.03,
			"Ivory"
		)
	end
	p.box("Pointer", 0.61, 5.55, 1.27, 0.065, 0.69, 0.055, "Amber", "Neon")
	for i = 0, 5 do
		p.box("Slit", -1.74, 3.4 + i * 0.245, 1.19, 1.96, 0.11, 0.11, "Black")
	end
	p.disc("Tune", 0.74, 4, 1.32, 1.37, 0.38, "Black")
	p.disc("Cap", 0.74, 4, 1.54, 1.08, 0.1, "Steel")
	p.line("Notch", 0.74, 4, 1.12, 4.29, 1.63, 0.068, "Ivory")
	p.plate(-0.55, 6.96, 0.15, 4.3, 0.62)
	p.box("Bracket", 2.69, 5.2, 0.44, 0.59, 2.82, 0.84, "Steel")
	p.box("Handset", 2.68, 5.1, 0.99, 0.43, 2.33, 0.47, "Rubber")
	for _, y in { 4.08, 6.12 } do
		p.box("Ear", 2.68, y, 1.14, 0.71, 0.61, 0.8, "Dark")
	end
	p.line("Flex", 2.65, 3.85, 2.46, 1.83, 0.93, 0.1, "Rubber")
	p.line("Flex", 2.46, 1.83, 1.63, 1.36, 0.93, 0.1, "Rubber")
	p.line("Flex", 1.63, 1.36, 0.68, 2.82, 0.93, 0.1, "Rubber")
end

function Art.Tape(p: any)
	p.box("Stand", 0, 1.27, 0.62, 5.62, 2.54, 1.24, "Wood", "Wood")
	p.box("Deck", 0, 4.64, 0.52, 6.45, 4.34, 1.04, "Iron")
	p.box("Face", 0, 4.64, 1.095, 6.23, 4.12, 0.13, "Trim")
	for _, s in { -1, 1 } do
		local x, y = 1.48 * s, 5.24
		p.disc("Flange", x, y, 1.21, 2.55, 0.12, "Dark")
		p.disc("Tape", x, y, 1.30, if s == 1 then 2.13 else 1.49, 0.12, "Maroon")
		for a = 0, 2 do
			local angle = a * 2 * math.pi / 3 + s * 0.42
			p.line(
				"Spoke",
				x,
				y,
				x + 1.12 * math.cos(angle),
				y + 1.12 * math.sin(angle),
				1.49,
				0.19,
				"Silver"
			)
		end
		p.disc("Hub", x, y, 1.5, 0.57, 0.26, "Steel")
		p.disc("Lock", x, y, 1.67, 0.22, 0.12, "Black")
		p.disc("Guide", s * 0.96, 3.79, 1.33, 0.22, 0.3, "Black")
		p.line("Leader", x + s * 0.74, y - 0.38, s * 0.96, 3.7, 1.375, 0.049, "Black")
	end
	p.line("Leader", -0.96, 3.7, 0.96, 3.7, 1.37, 0.045, "Black")
	p.box("Head", 0, 3.46, 1.37, 1.38, 0.55, 0.44, "Dark")
	p.plate(-1.08, 1.96, 1.29, 3.04, 0.45)
	p.gauge(1.53, 1.54, 1.36, 1.24, 0.54)
	p.stripe(-1.08, 1.41, 1.3, 3)
end
function Art.Relay(p: any)
	p.box("Back", 0, 4, 0.21, 2.06, 5.27, 0.41, "Iron")
	p.plate(0, 6.17, 0.46, 1.94, 0.49)
	for i = 0, 2 do
		local y = 2.36 + 1.23 * i
		p.box("Socket", 0, y, 0.49, 1.67, 1.02, 0.16, "Black")
		p.box("Ceramic", -0.36, y, 0.65, 0.64, 0.85, 0.23, "Ivory")
		p.box("Relay", 0.35, y, 0.69, 0.52, 0.62, 0.34, "Brass")
		p.disc(
			"Pilot",
			-0.36,
			y,
			0.79,
			0.22,
			0.07,
			if i == 2 then "Amber" else "Red",
			if i == 2 then "Neon" else "Metal"
		)
	end
	p.stripe(0, 1.57, 0.48, 1.84)
end
return Art
