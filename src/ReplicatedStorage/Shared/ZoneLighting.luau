--!strict
-- Pure logic for the per-area look: which area the camera is in, which quality tier to use,
-- and whether a preset is in valid ranges. No Roblox APIs, unit-tested in tests/zone_lighting.luau.

export type Vec = { x: number, y: number, z: number }

export type ZoneSample = {
	area: string,
	-- Camera position in the zone part's object space (part.CFrame:PointToObjectSpace).
	localPos: Vec,
	size: Vec,
}

export type TierInput = {
	override: string?,
	touch: boolean,
	keyboard: boolean,
	savedQuality: number, -- UserGameSettings().SavedQualityLevel as a number, 0 = Automatic
}

local ZoneLighting = {}

local VALID_AREAS: { [string]: boolean } = {
	A = true,
	B = true,
	C = true,
	D = true,
	E = true,
	F = true,
	G = true,
	H = true,
	I = true,
	J = true,
	K = true,
	L = true,
	M = true,
	N = true,
}

-- Older saved maps use readable zone names. Generated maps use stable A-N IDs.
local LEGACY_AREAS: { [string]: string } = {
	Entrance = "A",
	Corridors = "B",
	Laboratory = "C",
	CommCenter = "D",
	Medical = "E",
	Archives = "F",
	Power = "G",
	Containment = "H",
	IndustrialReclamation = "I",
	Residential = "J",
	Clinical = "K",
	DeepResearch = "L",
	FailureSectors = "M",
	SignalCore = "N",
}

function ZoneLighting.normalizeArea(area: string): string?
	if VALID_AREAS[area] then
		return area
	end
	return LEGACY_AREAS[area]
end

local function inside(p: Vec, size: Vec): boolean
	return math.abs(p.x) <= size.x / 2
		and math.abs(p.y) <= size.y / 2
		and math.abs(p.z) <= size.z / 2
end

-- Returns the area of the smallest zone that contains the point, or nil.
-- Smallest wins so a small room volume inside a large wing volume takes priority.
function ZoneLighting.areaAt(samples: { ZoneSample }): string?
	local best: string? = nil
	local bestVolume = math.huge
	for _, s in samples do
		local area = ZoneLighting.normalizeArea(s.area)
		if area and inside(s.localPos, s.size) then
			local volume = s.size.x * s.size.y * s.size.z
			if volume < bestVolume then
				bestVolume = volume
				best = area
			end
		end
	end
	return best
end

function ZoneLighting.pickTier(input: TierInput): string
	local o = input.override
	if o == "Low" or o == "Medium" or o == "High" then
		return o
	end
	if input.touch and not input.keyboard then
		return "Low"
	end
	local q = input.savedQuality
	if q == 0 then
		return "Medium"
	elseif q <= 3 then
		return "Low"
	elseif q <= 7 then
		return "Medium"
	end
	return "High"
end

local ranges: { [string]: { number } } = {
	brightness = { 0, 10 },
	exposure = { -3, 3 },
	fogDensity = { 0, 1 },
	fogOffset = { 0, 1 },
	fogHaze = { 0, 10 },
	ccBrightness = { -1, 1 },
	ccContrast = { -1, 1 },
	ccSaturation = { -1, 1 },
	bloomIntensity = { 0, 5 },
	bloomSize = { 0, 56 },
	bloomThreshold = { 0, 4 },
	dofFar = { 0, 1 },
	dofFocus = { 0, 200 },
	dofRadius = { 0, 500 },
}
local colours = { "ambient", "fogColor", "fogDecay", "ccTint" }

-- Returns a list of human-readable problems; empty when the preset is valid.
function ZoneLighting.validate(name: string, preset: { [string]: any }): { string }
	local problems = {}
	for key, r in ranges do
		local v = preset[key]
		if type(v) ~= "number" then
			table.insert(problems, `{name}.{key} missing`)
		elseif v < r[1] or v > r[2] then
			table.insert(problems, `{name}.{key}={v} outside {r[1]}..{r[2]}`)
		end
	end
	for _, key in colours do
		local c = preset[key]
		if type(c) ~= "table" or #c ~= 3 then
			table.insert(problems, `{name}.{key} must be 3 numbers`)
		else
			for _, v in c do
				if type(v) ~= "number" or v < 0 or v > 255 then
					table.insert(problems, `{name}.{key} has value outside 0..255`)
					break
				end
			end
		end
	end
	table.sort(problems)
	return problems
end

return ZoneLighting
