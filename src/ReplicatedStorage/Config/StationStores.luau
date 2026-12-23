--!strict
-- The same inventory marks move from storage to the listening vault.
local Art = {}
function Art.Stock(p: any)
	for _, x in { -3.29, 3.29 } do
		p.box("Upright", x, 3.78, 0.81, 0.19, 7.53, 1.58, "Iron")
	end
	for level = 0, 2 do
		local y = 0.4 + level * 2.35
		p.box("Plank", 0, y, 0.84, 6.65, 0.18, 1.65, "Steel")
		for i = -1, 1 do
			if i == 0 and level == 2 then
				continue
			end
			local x = i * 2.11
			local h = if i == 0 or level == 2 then 1.28 else 1.85
			p.box(
				"Case",
				x,
				y + 0.09 + h / 2,
				0.84,
				2,
				h,
				1.39,
				if i == 1 then "Green" else "Wood",
				"Wood"
			)
			for _, dx in { -0.74, 0.74 } do
				p.box("Buckle", x + dx, y + 0.09 + h / 2, 0.84, 0.14, h + 0.04, 1.43, "Iron")
			end
			p.box("Waybill", x, y + h * 0.57, 1.56, 0.94, 0.46, 0.046, "Paper").text = if level
					== 1
				then "09"
				else "↑"
		end
	end
	p.box("Top", 0, 7.52, 0.84, 6.9, 0.18, 1.65, "Iron")
	p.plate(0, 7.28, 1.71, 3.89, 0.51)
end

function Art.Lockers(p: any)
	p.box("Frame", 0, 3.79, 0.72, 5.92, 7.56, 1.42, "Iron")
	for i = -1, 1 do
		local x = i * 1.93
		p.box("Door", x, 3.91, 1.48, 1.84, 7.11, 0.14, if i == -1 then "Green" else "Steel")
		for row = 1, 4 do
			p.box("Louvers", x, 6.24 - 0.19 * row, 1.566, 1.13, 0.089, 0.057, "Dark")
		end
		p.box("Card", x, 6.78, 1.58, 1.1, 0.42, 0.061, "Paper").text = "0" .. tostring(i + 8)
		p.box("Grip", x + 0.54, 3.52, 1.65, 0.13, 0.69, 0.19, "Iron")
		if i == 1 then
			p.line("Ribbon", x + 0.56, 3.51, x + 0.42, 2.4, 1.735, 0.081, "Red", "Fabric")
		else
			p.disc("Lock", x + 0.54, 3.05, 1.61, 0.212, 0.12, "Brass")
		end
	end
	p.plate(0, 0.52, 1.63, 3.74, 0.49)
end

function Art.Tools(p: any)
	p.box("Board", 0, 4.52, 0.22, 5.94, 5.52, 0.42, "Iron")
	p.box("Back", 0, 4.41, 0.46, 5.64, 4.91, 0.068, "Wood", "Wood")
	p.plate(0, 6.45, 0.54, 4.32, 0.56)
	p.stripe(0, 6.03, 0.54, 5.53)
	for i = -2, 0 do
		local x = i * 1.08
		p.disc("Peg", x, 5.52, 0.63, 0.156, 0.23, "Dark")
		p.disc("BoxEnd", x, 5.32, 0.68, 0.44, 0.12, "Silver")
		p.disc("Socket", x, 5.32, 0.753, 0.21, 0.046, "Black")
		local y = 2.74 - i * 0.39
		p.line("Wrench", x, 5.24, x, y, 0.68, 0.21, "Steel")
		for _, sign in { -1, 1 } do
			p.line("Jaw", x, y, x + sign * 0.25, y - 0.37, 0.68, 0.2, "Silver")
		end
	end
	p.line("Handle", 1.24, 2.53, 1.53, 5.04, 0.71, 0.22, "Yellow")
	p.box("Hammer", 1.53, 5.1, 0.72, 1.53, 0.54, 0.52, "Steel", "Metal", -0.11)
	p.box("Tray", 0, 1.94, 0.76, 5.93, 0.18, 1.5, "Rust")
end

function Art.Files(p: any)
	p.box("Shelf", 0, 3.86, 0.68, 6.87, 7.69, 1.36, "Iron")
	local colors = { "Green", "Stain", "Blue", "Maroon", "Trim" }
	for i = 0, 2 do
		local y = 0.48 + i * 2.19
		p.box("Recess", 0, y + 0.97, 0.91, 6.53, 2.03, 1.03, "Dark")
		p.box("ShelfLip", 0, y - 0.06, 0.82, 6.74, 0.17, 1.62, "Steel")
		for j = -4, 4 do
			if (j == 2 or j == 3) and i == 1 then
				continue
			end
			local x = 0.704 * j
			p.box("Volume", x, y + 0.87, 1.39, 0.65, 1.73, 0.42, colors[1 + (j + i) % 5], "Fabric")
			p.box("Index", x, y + 1.24, 1.62, 0.49, 0.45, 0.04, "Paper")
			p.disc("Ring", x, y + 0.42, 1.62, 0.16, 0.07, "Black")
		end
	end
	p.plate(0, 7.19, 1.41, 4.5, 0.62)
	p.stripe(0, 6.8, 1.42, 6.27)
end

function Art.Coil(p: any)
	p.box("Plinth", 0, 0.66, 0.85, 6.87, 1.31, 1.69, "Iron")
	p.plate(0, 0.72, 1.73, 3.23, 0.57)
	for i = -1, 1 do
		local x = 2.51 * i
		local y = if i == 0 then 7.21 else 6.24
		p.rod("Core", x, (y + 1.15) / 2, 0.89, 0.73, y - 1.15, "Ivory")
		for k = 0, 9 do
			p.rod(
				"Winding",
				x,
				1.8 + k * (y - 2.36) / 9,
				0.89,
				1.51,
				0.27,
				if k % 2 == 0 then "Rust" else "Brass"
			)
		end
		p.rod("Crown", x, y, 0.89, 1.33, 0.37, "Steel")
		p.rod("Terminal", x, y + 0.37, 0.89, 0.38, 0.43, "Cyan")
		if i ~= 0 then
			p.line("Link", x, y + 0.42, 0, 7.61, 0.89, 0.086, "Brass")
		end
	end
end

function Art.Choir(p: any)
	p.box("Baffle", 0, 4.21, 0.24, 8.64, 8.29, 0.43, "Black")
	for i = -5, 5 do
		local x = i * 0.76
		local h = 7.43 - math.abs(i) * 0.67
		p.rod("Resonator", x, 4.24, 0.74, 0.48, h, if i % 2 == 0 then "Iron" else "Steel")
		p.rod("Sleeve", x, 4.24 + h * 0.48, 0.74, 0.58, 0.23, "Brass")
		p.rod("Sleeve", x, 4.24 - h * 0.48, 0.74, 0.58, 0.23, "Rust")
	end
	for i, color in { "Iron", "Dark", "Rust", "Black", "Steel", "Black", "Maroon" } do
		p.disc("Cone", 0, 4.28, 1 + i * 0.086, 5.03 - 0.64 * i, 0.142, color)
	end
	p.disc("Pilot", 0, 4.28, 1.72, 0.192, 0.075, "Red", "Neon")
	p.plate(0, 0.56, 1.14, 4.49, 0.62)
end
return Art
