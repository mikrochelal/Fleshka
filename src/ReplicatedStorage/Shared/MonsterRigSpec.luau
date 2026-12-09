--!strict
-- Data for the part-built, jointed monster rigs made by DevTools/MonsterRigBuilder.
-- Each part hangs from a parent through a Motor6D placed at the joint, so the rig can be
-- animated in the Roblox Animation Editor. Part names keep the names that
-- Systems/AnimationController already detects (Root, Torso, Head, ArmLeft, EarLeft, LegFL,
-- MandibleL, Helm, Pauldrons, Plate1..3) so the procedural animation keeps working.
-- Pure data and functions, no Roblox APIs: unit-tested in tests/monster_rigs.luau.

export type V3 = { number }
export type PartSpec = {
	name: string,
	parent: string?, -- nil only for Root
	size: V3,
	pivot: V3, -- joint position in the parent's space
	offset: V3, -- this part's centre relative to the joint, in its own space
	rot: V3?, -- joint rest rotation in degrees (x, y, z)
	shape: string?, -- "Block" (default), "Ball", "Cylinder", "Wedge"
	material: string?, -- Enum.Material name
	color: V3?, -- 0-255
	transparency: number?,
}
export type LightSpec = { part: string, color: V3, range: number, brightness: number }
export type RigSpec = {
	name: string,
	scale: number, -- multiplies every size and position; tune overall height here
	rootHeight: number, -- Root centre above the feet (approximate; the builder measures the real value)
	eyeHeight: number,
	parts: { PartSpec },
	lights: { LightSpec },
	required: { string }, -- names AnimationController and the AI rely on
}

local MonsterRigSpec = {}

MonsterRigSpec.MaxParts = 60

local function mirror(parts: { PartSpec }, from: string, to: string)
	-- Copies every part whose name contains `from` (and its parent chain names) to `to`,
	-- flipping X positions and Y/Z rotations.
	local out = {}
	for _, p in parts do
		if string.find(p.name, from, 1, true) then
			local r = p.rot or { 0, 0, 0 }
			local parent = p.parent
			if parent and string.find(parent, from, 1, true) then
				parent = (string.gsub(parent, from, to))
			end
			table.insert(out, {
				name = (string.gsub(p.name, from, to)),
				parent = parent,
				size = p.size,
				pivot = { -p.pivot[1], p.pivot[2], p.pivot[3] },
				offset = { -p.offset[1], p.offset[2], p.offset[3] },
				rot = { r[1], -r[2], -r[3] },
				shape = p.shape,
				material = p.material,
				color = p.color,
				transparency = p.transparency,
			})
		end
	end
	for _, p in out do
		table.insert(parts, p)
	end
end

-- THE COPY: tall humanoid, never fully lit. Too-long arms that reach the knees, a head
-- cocked to one side and a glassy, smeared face plate where a learned face should be.
local function copy(): RigSpec
	local skin = { 196, 190, 182 }
	local dark = { 40, 38, 40 }
	local parts: { PartSpec } = {
		{
			name = "Root",
			size = { 1.4, 1, 0.8 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			transparency = 1,
		},
		{
			name = "Pelvis",
			parent = "Root",
			size = { 1.3, 0.7, 0.7 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			color = dark,
		},
		{
			name = "Torso",
			parent = "Pelvis",
			size = { 1.4, 2.0, 0.7 },
			pivot = { 0, 0.35, 0 },
			offset = { 0, 1.0, 0 },
			rot = { -10, 0, 0 },
			color = dark,
			material = "Fabric",
		},
		{
			name = "Ribs",
			parent = "Torso",
			size = { 1.1, 1.0, 0.2 },
			pivot = { 0, 0.3, -0.36 },
			offset = { 0, 0, 0 },
			color = skin,
			material = "Slate",
		},
		{
			name = "Neck",
			parent = "Torso",
			size = { 0.32, 0.7, 0.32 },
			pivot = { 0, 1.0, 0 },
			offset = { 0, 0.35, 0 },
			rot = { 15, 0, 0 },
			color = skin,
		},
		{
			name = "Head",
			parent = "Neck",
			size = { 0.85, 1.05, 0.9 },
			pivot = { 0, 0.35, 0 },
			offset = { 0, 0.5, 0 },
			rot = { 0, 0, 14 },
			color = skin,
			material = "SmoothPlastic",
		},
		{
			name = "FaceMask",
			parent = "Head",
			size = { 0.72, 0.9, 0.08 },
			pivot = { 0, 0.05, -0.46 },
			offset = { 0, 0, 0 },
			color = { 225, 228, 235 },
			material = "Glass",
			transparency = 0.25,
		},
		{
			name = "Jaw",
			parent = "Head",
			size = { 0.6, 0.3, 0.6 },
			pivot = { 0, -0.45, -0.05 },
			offset = { 0, -0.15, -0.1 },
			rot = { 18, 0, 0 },
			color = skin,
		},
		{
			name = "ArmLeft",
			parent = "Torso",
			size = { 0.42, 2.0, 0.42 },
			pivot = { -0.9, 0.85, 0 },
			offset = { 0, -1.0, 0 },
			rot = { 14, 0, -6 },
			color = dark,
			material = "Fabric",
		},
		{
			name = "ForearmLeft",
			parent = "ArmLeft",
			size = { 0.34, 2.1, 0.34 },
			pivot = { 0, -1.0, 0 },
			offset = { 0, -1.05, 0 },
			rot = { 6, 0, 0 },
			color = skin,
		},
		{
			name = "HandLeft",
			parent = "ForearmLeft",
			size = { 0.45, 0.8, 0.18 },
			pivot = { 0, -1.05, 0 },
			offset = { 0, -0.4, 0 },
			color = skin,
		},
		{
			name = "FingerLeft1",
			parent = "HandLeft",
			size = { 0.09, 0.9, 0.09 },
			pivot = { -0.15, -0.4, 0 },
			offset = { 0, -0.45, 0 },
			rot = { -12, 0, 0 },
			color = skin,
		},
		{
			name = "FingerLeft2",
			parent = "HandLeft",
			size = { 0.09, 1.05, 0.09 },
			pivot = { 0, -0.4, 0 },
			offset = { 0, -0.52, 0 },
			rot = { -15, 0, 0 },
			color = skin,
		},
		{
			name = "FingerLeft3",
			parent = "HandLeft",
			size = { 0.09, 0.95, 0.09 },
			pivot = { 0.15, -0.4, 0 },
			offset = { 0, -0.47, 0 },
			rot = { -10, 0, 0 },
			color = skin,
		},
		{
			name = "LegLeft",
			parent = "Pelvis",
			size = { 0.48, 1.9, 0.48 },
			pivot = { -0.38, -0.3, 0 },
			offset = { 0, -0.95, 0 },
			color = dark,
			material = "Fabric",
		},
		{
			name = "ShinLeft",
			parent = "LegLeft",
			size = { 0.4, 1.7, 0.4 },
			pivot = { 0, -0.95, 0 },
			offset = { 0, -0.85, 0 },
			color = dark,
			material = "Fabric",
		},
		{
			name = "FootLeft",
			parent = "ShinLeft",
			size = { 0.42, 0.2, 1.0 },
			pivot = { 0, -0.85, 0 },
			offset = { 0, -0.1, -0.25 },
			color = skin,
		},
	}
	mirror(parts, "Left", "Right")
	return {
		name = "Copy",
		scale = 0.87,
		rootHeight = 4.1,
		eyeHeight = 6.6,
		parts = parts,
		lights = { { part = "Ribs", color = { 190, 215, 255 }, range = 8, brightness = 0.6 } },
		required = { "Root", "Torso", "Head", "ArmLeft", "ArmRight", "LegLeft", "LegRight" },
	}
end

-- THE LISTENER: blind, hunched, thin. The head is a cluster of membrane "ears" that turn to
-- sound; hands are held up by the head, cupped. Digitigrade legs, so it stands on its toes.
local function listener(): RigSpec
	local skin = { 150, 140, 150 }
	local membrane = { 190, 120, 130 }
	local parts: { PartSpec } = {
		{
			name = "Root",
			size = { 1.2, 0.8, 0.8 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			transparency = 1,
		},
		{
			name = "Pelvis",
			parent = "Root",
			size = { 1.1, 0.6, 0.7 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			color = skin,
		},
		{
			name = "Torso",
			parent = "Pelvis",
			size = { 1.1, 1.9, 0.75 },
			pivot = { 0, 0.3, 0 },
			offset = { 0, 0.95, 0 },
			rot = { -28, 0, 0 },
			color = skin,
			material = "Slate",
		},
		{
			name = "Spine",
			parent = "Torso",
			size = { 0.25, 1.8, 0.25 },
			pivot = { 0, 0, 0.42 },
			offset = { 0, 0, 0 },
			color = { 110, 100, 110 },
			material = "Slate",
		},
		{
			name = "Neck",
			parent = "Torso",
			size = { 0.3, 0.8, 0.3 },
			pivot = { 0, 0.95, -0.1 },
			offset = { 0, 0.4, 0 },
			rot = { 40, 0, 0 },
			color = skin,
		},
		{
			name = "Head",
			parent = "Neck",
			size = { 0.7, 0.7, 1.1 },
			pivot = { 0, 0.4, 0 },
			offset = { 0, 0.2, -0.2 },
			color = skin,
		},
		{
			name = "ThroatSac",
			parent = "Neck",
			size = { 0.6, 0.6, 0.6 },
			pivot = { 0, 0, -0.25 },
			offset = { 0, 0, 0 },
			shape = "Ball",
			color = membrane,
			material = "Glass",
			transparency = 0.2,
		},
		{
			name = "EarLeft",
			parent = "Head",
			size = { 1.6, 1.3, 0.08 },
			pivot = { -0.35, 0.2, 0 },
			offset = { -0.8, 0.2, 0 },
			rot = { 0, -35, 15 },
			color = membrane,
			material = "Glass",
			transparency = 0.15,
		},
		{
			name = "EarInnerLeft",
			parent = "EarLeft",
			size = { 1.0, 0.8, 0.06 },
			pivot = { 0, 0, -0.05 },
			offset = { 0, 0, 0 },
			color = { 90, 40, 50 },
		},
		{
			name = "ArmLeft",
			parent = "Torso",
			size = { 0.3, 1.6, 0.3 },
			pivot = { -0.7, 0.8, 0 },
			offset = { 0, -0.8, 0 },
			rot = { -120, 0, -10 },
			color = skin,
		},
		{
			name = "ForearmLeft",
			parent = "ArmLeft",
			size = { 0.26, 1.5, 0.26 },
			pivot = { 0, -0.8, 0 },
			offset = { 0, -0.75, 0 },
			rot = { 90, 0, 0 },
			color = skin,
		},
		{
			name = "HandLeft",
			parent = "ForearmLeft",
			size = { 0.5, 0.6, 0.12 },
			pivot = { 0, -0.75, 0 },
			offset = { 0, -0.3, 0 },
			rot = { 0, 30, 0 },
			color = skin,
		},
		{
			name = "LegLeft",
			parent = "Pelvis",
			size = { 0.42, 1.5, 0.42 },
			pivot = { -0.32, -0.25, 0 },
			offset = { 0, -0.75, 0 },
			rot = { -25, 0, 0 },
			color = skin,
		},
		{
			name = "ShinLeft",
			parent = "LegLeft",
			size = { 0.34, 1.5, 0.34 },
			pivot = { 0, -0.75, 0 },
			offset = { 0, -0.75, 0 },
			rot = { 55, 0, 0 },
			color = skin,
		},
		{
			name = "HockLeft",
			parent = "ShinLeft",
			size = { 0.3, 1.0, 0.3 },
			pivot = { 0, -0.75, 0 },
			offset = { 0, -0.5, 0 },
			rot = { -40, 0, 0 },
			color = skin,
		},
		{
			name = "FootLeft",
			parent = "HockLeft",
			size = { 0.4, 0.18, 0.7 },
			pivot = { 0, -0.5, 0 },
			offset = { 0, -0.09, -0.2 },
			rot = { 10, 0, 0 },
			color = skin,
		},
	}
	mirror(parts, "Left", "Right")
	return {
		name = "Listener",
		scale = 0.82,
		rootHeight = 4.0,
		eyeHeight = 6.0,
		parts = parts,
		lights = { { part = "ThroatSac", color = { 120, 160, 255 }, range = 7, brightness = 0.8 } },
		required = {
			"Root",
			"Torso",
			"Head",
			"ArmLeft",
			"ArmRight",
			"LegLeft",
			"LegRight",
			"EarLeft",
			"EarRight",
		},
	}
end

-- THE CRAWLER: low and long. Six limbs that are clearly human arms bent the wrong way,
-- a segmented body and a head with mandibles. Fits vents (under 2.4 studs tall).
local function crawler(): RigSpec
	local skin = { 170, 160, 140 }
	local shell = { 70, 66, 58 }
	local parts: { PartSpec } = {
		{
			name = "Root",
			size = { 1.2, 0.6, 1.2 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			transparency = 1,
		},
		{
			name = "Body",
			parent = "Root",
			size = { 2.0, 0.9, 2.0 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, -0.4 },
			color = shell,
			material = "Slate",
		},
		{
			name = "Abdomen",
			parent = "Body",
			size = { 1.8, 0.8, 2.4 },
			pivot = { 0, 0, 1.0 },
			offset = { 0, 0.05, 1.2 },
			rot = { 6, 0, 0 },
			color = shell,
			material = "Slate",
		},
		{
			name = "Tail",
			parent = "Abdomen",
			size = { 0.9, 0.5, 1.6 },
			pivot = { 0, 0, 1.2 },
			offset = { 0, 0, 0.8 },
			rot = { 10, 0, 0 },
			color = skin,
		},
		{
			name = "Head",
			parent = "Body",
			size = { 1.1, 0.75, 1.1 },
			pivot = { 0, 0.1, -1.0 },
			offset = { 0, 0, -0.55 },
			rot = { -8, 0, 0 },
			color = skin,
		},
		{
			name = "MandibleL",
			parent = "Head",
			size = { 0.18, 0.18, 0.9 },
			pivot = { -0.35, -0.25, -0.5 },
			offset = { 0, 0, -0.45 },
			rot = { 0, 20, 0 },
			color = { 60, 50, 40 },
			material = "Slate",
		},
		{
			name = "MandibleR",
			parent = "Head",
			size = { 0.18, 0.18, 0.9 },
			pivot = { 0.35, -0.25, -0.5 },
			offset = { 0, 0, -0.45 },
			rot = { 0, -20, 0 },
			color = { 60, 50, 40 },
			material = "Slate",
		},
	}
	-- Three legs per side: front (F), middle (M), rear (R). Upper arm goes out and up,
	-- forearm comes down to a hand that rests flat on the floor.
	local rows: { { id: string, z: number, yaw: number } } = {
		{ id = "F", z = -0.7, yaw = -20 },
		{ id = "M", z = 0.3, yaw = 0 },
		{ id = "R", z = 1.4, yaw = 20 },
	}
	for _, row in rows do
		local id, z, yaw = row.id, row.z, row.yaw
		local parentPart = if id == "R" then "Abdomen" else "Body"
		local pz = if id == "R" then z - 1.6 else z + 0.4
		table.insert(parts, {
			name = `Leg{id}L`,
			parent = parentPart,
			size = { 1.6, 0.3, 0.3 },
			pivot = { -0.9, 0.1, pz },
			offset = { -0.8, 0, 0 },
			rot = { 0, yaw, -30 },
			color = skin,
		})
		table.insert(parts, {
			name = `Leg{id}LLow`,
			parent = `Leg{id}L`,
			size = { 0.26, 2.1, 0.26 },
			pivot = { -0.8, 0, 0 },
			offset = { 0, -1.05, 0 },
			rot = { 0, 0, 30 },
			color = skin,
		})
		table.insert(parts, {
			name = `Leg{id}LHand`,
			parent = `Leg{id}LLow`,
			size = { 0.45, 0.12, 0.5 },
			pivot = { 0, -1.05, 0 },
			offset = { 0, -0.06, 0 },
			color = skin,
		})
	end
	-- Right side mirrors the left; AnimationController expects LegFL/LegFR etc.
	local left = {}
	for _, p in parts do
		if string.match(p.name, "^Leg%uL") then
			table.insert(left, p)
		end
	end
	for _, p in left do
		local r = p.rot or { 0, 0, 0 }
		local function flip(n: string): string
			return (string.gsub(n, "^(Leg%u)L", "%1R"))
		end
		table.insert(parts, {
			name = flip(p.name),
			parent = if p.parent then flip(p.parent) else nil,
			size = p.size,
			pivot = { -p.pivot[1], p.pivot[2], p.pivot[3] },
			offset = { -p.offset[1], p.offset[2], p.offset[3] },
			rot = { r[1], -r[2], -r[3] },
			color = p.color,
		})
	end
	return {
		name = "Crawler",
		scale = 1,
		rootHeight = 1.3,
		eyeHeight = 1.8,
		parts = parts,
		lights = { { part = "Body", color = { 150, 255, 140 }, range = 6, brightness = 0.7 } },
		required = {
			"Root",
			"Body",
			"Head",
			"LegFL",
			"LegFR",
			"LegML",
			"LegMR",
			"LegRL",
			"LegRR",
			"MandibleL",
			"MandibleR",
		},
	}
end

-- THE WARDEN: large, heavy, armoured. A riveted helm with one red visor slit, shoulder
-- plates, chest plates over a body that was once a security officer.
local function warden(): RigSpec
	local metal = { 72, 74, 78 }
	local cloth = { 38, 40, 36 }
	local skin = { 120, 108, 100 }
	local parts: { PartSpec } = {
		{
			name = "Root",
			size = { 2, 1.2, 1.2 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			transparency = 1,
		},
		{
			name = "Pelvis",
			parent = "Root",
			size = { 2.2, 0.9, 1.3 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0, 0 },
			color = cloth,
			material = "Fabric",
		},
		{
			name = "Torso",
			parent = "Pelvis",
			size = { 2.6, 2.6, 1.5 },
			pivot = { 0, 0.45, 0 },
			offset = { 0, 1.3, 0 },
			rot = { -5, 0, 0 },
			color = cloth,
			material = "Fabric",
		},
		{
			name = "Plate1",
			parent = "Torso",
			size = { 2.3, 0.9, 0.2 },
			pivot = { 0, 0.7, -0.8 },
			offset = { 0, 0, 0 },
			color = metal,
			material = "DiamondPlate",
		},
		{
			name = "Plate2",
			parent = "Torso",
			size = { 2.1, 0.8, 0.2 },
			pivot = { 0, -0.1, -0.78 },
			offset = { 0, 0, 0 },
			color = metal,
			material = "DiamondPlate",
		},
		{
			name = "Plate3",
			parent = "Torso",
			size = { 1.9, 0.7, 0.2 },
			pivot = { 0, -0.85, -0.76 },
			offset = { 0, 0, 0 },
			color = metal,
			material = "DiamondPlate",
		},
		{
			name = "Pauldrons",
			parent = "Torso",
			size = { 4.0, 0.7, 1.9 },
			pivot = { 0, 1.3, 0 },
			offset = { 0, 0.1, 0 },
			color = metal,
			material = "CorrodedMetal",
		},
		{
			name = "Neck",
			parent = "Torso",
			size = { 0.8, 0.5, 0.8 },
			pivot = { 0, 1.3, 0 },
			offset = { 0, 0.25, 0 },
			color = skin,
		},
		{
			name = "Head",
			parent = "Neck",
			size = { 1.0, 1.1, 1.0 },
			pivot = { 0, 0.25, 0 },
			offset = { 0, 0.55, 0 },
			color = skin,
		},
		{
			name = "Helm",
			parent = "Head",
			size = { 1.4, 1.5, 1.4 },
			pivot = { 0, 0, 0 },
			offset = { 0, 0.05, 0 },
			color = metal,
			material = "CorrodedMetal",
		},
		{
			name = "Visor",
			parent = "Helm",
			size = { 1.0, 0.12, 0.06 },
			pivot = { 0, 0.1, -0.71 },
			offset = { 0, 0, 0 },
			color = { 255, 40, 30 },
			material = "Neon",
		},
		{
			name = "ArmLeft",
			parent = "Torso",
			size = { 0.9, 1.9, 0.9 },
			pivot = { -1.6, 1.0, 0 },
			offset = { 0, -0.95, 0 },
			rot = { 0, 0, -4 },
			color = cloth,
			material = "Fabric",
		},
		{
			name = "ForearmLeft",
			parent = "ArmLeft",
			size = { 0.8, 1.8, 0.8 },
			pivot = { 0, -0.95, 0 },
			offset = { 0, -0.9, 0 },
			rot = { -10, 0, 0 },
			color = metal,
			material = "CorrodedMetal",
		},
		{
			name = "HandLeft",
			parent = "ForearmLeft",
			size = { 0.8, 0.9, 0.5 },
			pivot = { 0, -0.9, 0 },
			offset = { 0, -0.45, 0 },
			color = skin,
		},
		{
			name = "LegLeft",
			parent = "Pelvis",
			size = { 0.95, 1.9, 0.95 },
			pivot = { -0.6, -0.4, 0 },
			offset = { 0, -0.95, 0 },
			color = cloth,
			material = "Fabric",
		},
		{
			name = "ShinLeft",
			parent = "LegLeft",
			size = { 0.9, 1.8, 0.9 },
			pivot = { 0, -0.95, 0 },
			offset = { 0, -0.9, 0 },
			color = metal,
			material = "CorrodedMetal",
		},
		{
			name = "BootLeft",
			parent = "ShinLeft",
			size = { 1.0, 0.45, 1.5 },
			pivot = { 0, -0.9, 0 },
			offset = { 0, -0.2, -0.2 },
			color = { 30, 30, 30 },
		},
	}
	mirror(parts, "Left", "Right")
	return {
		name = "Warden",
		scale = 0.84,
		rootHeight = 4.4,
		eyeHeight = 7.0,
		parts = parts,
		lights = { { part = "Visor", color = { 255, 40, 30 }, range = 10, brightness = 1.2 } },
		required = {
			"Root",
			"Torso",
			"Head",
			"ArmLeft",
			"ArmRight",
			"LegLeft",
			"LegRight",
			"Helm",
			"Pauldrons",
			"Plate1",
			"Plate2",
			"Plate3",
		},
	}
end

local builders: { [string]: () -> RigSpec } = {
	Copy = copy,
	Listener = listener,
	Crawler = crawler,
	Warden = warden,
}

MonsterRigSpec.Names = { "Copy", "Listener", "Crawler", "Warden" }

function MonsterRigSpec.get(name: string): RigSpec?
	local b = builders[name]
	return if b then b() else nil
end

-- Names from `spec.required` that are not in `present`.
function MonsterRigSpec.missingParts(name: string, present: { string }): { string }
	local spec = MonsterRigSpec.get(name)
	if not spec then
		return { "<unknown monster " .. name .. ">" }
	end
	local have: { [string]: boolean } = {}
	for _, n in present do
		have[n] = true
	end
	local missing = {}
	for _, n in spec.required do
		if not have[n] then
			table.insert(missing, n)
		end
	end
	return missing
end

-- Checks a spec is buildable: one Root, unique names, parents defined earlier, sizes > 0,
-- required parts present, part budget respected.
function MonsterRigSpec.validate(spec: RigSpec): { string }
	local problems = {}
	local seen: { [string]: boolean } = {}
	local roots = 0
	for i, p in spec.parts do
		if seen[p.name] then
			table.insert(problems, `duplicate part {p.name}`)
		end
		if p.parent == nil then
			roots += 1
			if p.name ~= "Root" then
				table.insert(problems, `part {p.name} has no parent`)
			end
		elseif not seen[p.parent] then
			table.insert(
				problems,
				`part {p.name} (#{i}) uses parent {p.parent} before it is defined`
			)
		end
		for _, s in p.size do
			if s <= 0 then
				table.insert(problems, `part {p.name} has a non-positive size`)
				break
			end
		end
		seen[p.name] = true
	end
	if spec.scale <= 0 then
		table.insert(problems, "scale must be positive")
	end
	if roots ~= 1 then
		table.insert(problems, `expected exactly one Root, found {roots}`)
	end
	if #spec.parts > MonsterRigSpec.MaxParts then
		table.insert(
			problems,
			`{#spec.parts} parts is over the budget of {MonsterRigSpec.MaxParts}`
		)
	end
	for _, n in spec.required do
		if not seen[n] then
			table.insert(problems, `required part {n} missing`)
		end
	end
	for _, l in spec.lights do
		if not seen[l.part] then
			table.insert(problems, `light on unknown part {l.part}`)
		end
	end
	return problems
end

return MonsterRigSpec
