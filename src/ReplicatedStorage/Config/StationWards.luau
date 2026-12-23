--!strict
-- The treatment floor and crew quarters share the same chipped enamel.
local Art = {}
function Art.Oxygen(p: any)
	p.box("Rack", 0, 3.8, 0.12, 5.84, 7.53, 0.21, "Iron")
	p.box("Tray", 0, 0.18, 0.87, 5.84, 0.34, 1.73, "Steel")
	for i = -1, 1 do
		local x = i * 1.74
		p.rod("Cylinder", x, 2.77, 0.91, 1.21, 4.84, if i == 0 then "Blue" else "Green")
		p.rod("Collar", x, 5.27, 0.91, 0.86, 0.27, "Trim")
		p.rod("Stem", x, 5.6, 0.91, 0.32, 0.49, "Brass")
		p.line("Supply", x, 5.86, x + 0.65, 5.86, 0.92, 0.13, "Brass")
		p.line("Hose", x + 0.65, 5.86, x + 0.69, 3.89, 0.92, 0.092, "Rubber")
		p.gauge(x, 5.89, 1.12, 0.8, 1 + i * 0.7)
		p.rod("Oxygen", x, 4.63, 0.91, 1.236, 0.52, "Ivory")
	end
	for _, y in { 1.45, 3.81 } do
		p.box("Retainer", 0, y, 1.61, 5.68, 0.22, 0.21, "Steel")
	end
	p.plate(0.62, 6.97, 0.28, 4.26, 0.62)
	p.box("Cross", -2.1, 6.97, 0.29, 0.26, 0.88, 0.12, "Ivory")
	p.box("Cross", -2.1, 6.97, 0.29, 0.88, 0.26, 0.13, "Ivory")
end

function Art.Films(p: any)
	p.box("LightBox", 0, 4.92, 0.31, 6.19, 5.15, 0.59, "Iron")
	for i = -1, 1, 2 do
		local x = 1.48 * i
		p.box("Glass", x, 4.93, 0.64, 2.81, 4.66, 0.08, "Aqua", "Neon")
		p.box("Negative", x, 4.96, 0.707, 2.61, 4.47, 0.045, "Lens", "SmoothPlastic")
		p.box("Clip", x, 7.11, 0.78, 0.86, 0.31, 0.16, "Trim")
		p.line("Spine", x, 3.22, x, 6.57, 0.76, 0.14, "Silver")
		for j = 0, 5 do
			local y = 6.11 - j * 0.421
			local width = 1.03 - math.abs(j - 2) * 0.105
			for _, side in { -1, 1 } do
				if i == 1 and side == 1 and j == 3 then
					continue
				end
				p.line("Rib", x, y, x + side * width, y - 0.25, 0.79, 0.084, "Cyan")
				p.line(
					"Return",
					x + side * width,
					y - 0.25,
					x + side * width * 0.77,
					y - 0.44,
					0.79,
					0.069,
					"Silver"
				)
			end
		end
		if i == 1 then
			p.disc("ForeignBody", x + 0.64, 4.66, 0.86, 0.23, 0.09, "Chalk", "Neon")
		end
	end
	p.plate(0, 2.07, 0.33, 4, 0.58)
end

local function bed(p: any, y: number)
	p.box("Frame", 0, y, 0.84, 7.77, 0.32, 1.53, "Steel")
	p.box("Mattress", 0, y + 0.34, 0.81, 7.56, 0.42, 1.44, "Linen", "Fabric")
	p.box("Pillow", -2.84, y + 0.73, 0.81, 1.51, 0.38, 1.31, "Chalk", "Fabric", -0.07)
	p.box("Cover", 0.96, y + 0.65, 0.83, 5.11, 0.21, 1.56, "Blue", "Fabric")
	p.box("Drop", 0.96, y + 0.28, 1.61, 5.11, 0.69, 0.11, "Blue", "Fabric")
	p.box("TurnDown", -1.38, y + 0.72, 0.87, 0.49, 0.21, 1.59, "Paper", "Fabric")
end

function Art.Bunk(p: any)
	for _, x in { -3.87, 3.87 } do
		for _, z in { 0.17, 1.58 } do
			p.rod("Post", x, 3.6, z, 0.186, 7.2, "Steel")
		end
		p.box("EndRail", x, 6.96, 0.86, 0.22, 0.23, 1.56, "Iron")
	end
	bed(p, 1.15)
	bed(p, 4.79)
	p.line("Guard", -3.87, 6.4, 1.74, 6.4, 1.62, 0.11, "Iron")
	for _, x in { 1.84, 3.68 } do
		p.rod("Ladder", x, 3.24, 1.68, 0.144, 6.47, "Iron")
	end
	for i = 1, 5 do
		p.box("Step", 2.76, i * 0.974, 1.68, 1.86, 0.14, 0.19, "Steel")
	end
	p.plate(-2.51, 6.4, 1.73, 2.7, 0.45)
end

function Art.Stretcher(p: any)
	for _, x in { -2.88, 2.88 } do
		p.disc("Caster", x, 0.38, 1.39, 0.74, 0.33, "Rubber")
		p.disc("Hub", x, 0.38, 1.59, 0.38, 0.085, "Silver")
		p.line("Strut", x, 0.7, -x, 2.92, 1 + 0.083 * x, 0.16, "Steel")
	end
	p.box("Base", 0, 0.83, 1.02, 6.24, 0.23, 1.19, "Iron")
	bed(p, 3)
	p.rod("Pole", -4, 3.87, 0.74, 0.128, 7.68, "Silver")
	p.line("Hanger", -4, 7.69, -2.62, 7.69, 0.74, 0.11, "Silver")
	p.line("Clip", -2.94, 7.66, -2.94, 7.28, 0.74, 0.076, "Iron")
	p.box("Saline", -2.94, 6.74, 0.74, 0.87, 1.21, 0.33, "Linen", "SmoothPlastic")
	p.box("Dose", -2.94, 6.46, 0.75, 0.9, 0.51, 0.34, "Aqua")
	p.line("Tube", -2.94, 6.07, -2.88, 4.63, 0.83, 0.048, "Ivory")
	p.line("Tube", -2.88, 4.63, -1.34, 3.76, 0.83, 0.048, "Ivory")
	p.plate(1.34, 2.93, 1.66, 3.5, 0.51)
end
return Art
