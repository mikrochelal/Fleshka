--!strict
-- Per-area look for STATION-09 (areas A-N, see GAME_DESIGN_DOCUMENT.md section 4 and 10).
-- Applied on each client by Controllers/ZoneLightingController, for the local camera only.
-- Colours are {r, g, b} in 0-255 so the pure module Shared/ZoneLighting stays testable
-- outside Roblox. All values are session-only; nothing here is saved to the place.

export type RGB = { number }

export type Preset = {
	ambient: RGB,
	brightness: number,
	exposure: number,
	fogDensity: number, -- Atmosphere.Density
	fogOffset: number, -- Atmosphere.Offset
	fogColor: RGB, -- Atmosphere.Color
	fogDecay: RGB, -- Atmosphere.Decay
	fogHaze: number, -- Atmosphere.Haze
	ccBrightness: number, -- ColorCorrection
	ccContrast: number,
	ccSaturation: number,
	ccTint: RGB,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
	dofFar: number, -- DepthOfField.FarIntensity (High tier only)
	dofFocus: number, -- DepthOfField.FocusDistance
	dofRadius: number, -- DepthOfField.InFocusRadius
}

export type Tier = "Low" | "Medium" | "High"

local ZoneLightingConfig = {}

-- Seconds to blend from one area look to the next.
ZoneLightingConfig.BlendSeconds = 2.5
-- How often the client checks which area the camera is in.
ZoneLightingConfig.PollSeconds = 0.25
-- Player attribute that, when set by the settings menu to "Low"/"Medium"/"High", overrides
-- automatic detection. Leave unset to auto-detect.
ZoneLightingConfig.QualityAttribute = "TLS_GraphicsQuality"

-- What each tier is allowed to use. Low = phones and weak PCs.
ZoneLightingConfig.Tiers = {
	Low = { bloom = false, depthOfField = false, fogScale = 0.8 },
	Medium = { bloom = true, depthOfField = false, fogScale = 1.0 },
	High = { bloom = true, depthOfField = true, fogScale = 1.0 },
}

-- Used before the first zone is found and in rooms with no TLS_Zone volume.
ZoneLightingConfig.Default = "B"

local presets: { [string]: Preset } = {
	-- A. Entrance / Security: cold, restrained fluorescent light; emergency red stays local.
	A = {
		ambient = { 36, 40, 44 },
		brightness = 0.92,
		exposure = -0.08,
		fogDensity = 0.08,
		fogOffset = 0.05,
		fogColor = { 42, 47, 52 },
		fogDecay = { 24, 29, 34 },
		fogHaze = 0.8,
		ccBrightness = 0,
		ccContrast = 0.16,
		ccSaturation = -0.22,
		ccTint = { 238, 243, 247 },
		bloomIntensity = 0.08,
		bloomSize = 20,
		bloomThreshold = 1.6,
		dofFar = 0.12,
		dofFocus = 22,
		dofRadius = 28,
	},
	-- B. Research Corridors: long sightlines, muted cyan monitors, deeper fog so the end of
	-- the main corridor is hidden (scripted silhouette, GDD event 1).
	B = {
		ambient = { 30, 36, 42 },
		brightness = 0.85,
		exposure = -0.12,
		fogDensity = 0.12,
		fogOffset = 0.05,
		fogColor = { 39, 46, 53 },
		fogDecay = { 22, 28, 34 },
		fogHaze = 1.2,
		ccBrightness = 0,
		ccContrast = 0.18,
		ccSaturation = -0.25,
		ccTint = { 232, 240, 246 },
		bloomIntensity = 0.08,
		bloomSize = 18,
		bloomThreshold = 1.6,
		dofFar = 0.16,
		dofFocus = 30,
		dofRadius = 40,
	},
	-- C. Laboratory: dirty cold light, low exposure and muted whites; no clinical glare.
	C = {
		ambient = { 36, 39, 43 },
		brightness = 0.88,
		exposure = -0.1,
		fogDensity = 0.1,
		fogOffset = 0.0,
		fogColor = { 58, 66, 72 },
		fogDecay = { 30, 37, 43 },
		fogHaze = 0.9,
		ccBrightness = -0.01,
		ccContrast = 0.18,
		ccSaturation = -0.38,
		ccTint = { 225, 233, 238 },
		bloomIntensity = 0.1,
		bloomSize = 20,
		bloomThreshold = 1.5,
		dofFar = 0.08,
		dofFocus = 25,
		dofRadius = 35,
	},
	-- D. Communication Center: dark room lit by consoles, strong cyan bloom.
	D = {
		ambient = { 28, 34, 38 },
		brightness = 0.82,
		exposure = -0.12,
		fogDensity = 0.12,
		fogOffset = 0.05,
		fogColor = { 35, 57, 65 },
		fogDecay = { 17, 36, 43 },
		fogHaze = 1.0,
		ccBrightness = 0,
		ccContrast = 0.2,
		ccSaturation = -0.18,
		ccTint = { 226, 244, 250 },
		bloomIntensity = 0.16,
		bloomSize = 24,
		bloomThreshold = 1.4,
		dofFar = 0.14,
		dofFocus = 24,
		dofRadius = 30,
	},
	-- E. Medical / Quarantine: sick green-white fluorescent tint.
	E = {
		ambient = { 32, 38, 32 },
		brightness = 0.86,
		exposure = -0.1,
		fogDensity = 0.11,
		fogOffset = 0.05,
		fogColor = { 65, 78, 59 },
		fogDecay = { 34, 45, 29 },
		fogHaze = 1.1,
		ccBrightness = 0,
		ccContrast = 0.16,
		ccSaturation = -0.3,
		ccTint = { 240, 255, 235 },
		bloomIntensity = 0.1,
		bloomSize = 20,
		bloomThreshold = 1.5,
		dofFar = 0.12,
		dofFocus = 20,
		dofRadius = 26,
	},
	-- F. Archives: warm sodium light on brick and paper, the only warm area.
	F = {
		ambient = { 35, 30, 24 },
		brightness = 0.84,
		exposure = -0.12,
		fogDensity = 0.13,
		fogOffset = 0.1,
		fogColor = { 78, 59, 39 },
		fogDecay = { 48, 34, 18 },
		fogHaze = 1.4,
		ccBrightness = 0,
		ccContrast = 0.16,
		ccSaturation = -0.08,
		ccTint = { 255, 243, 224 },
		bloomIntensity = 0.08,
		bloomSize = 18,
		bloomThreshold = 1.6,
		dofFar = 0.16,
		dofFocus = 18,
		dofRadius = 22,
	},
	-- G. Power / Maintenance: steam and orange machinery light, thickest fog.
	G = {
		ambient = { 30, 24, 18 },
		brightness = 0.86,
		exposure = -0.12,
		fogDensity = 0.16,
		fogOffset = 0.15,
		fogColor = { 84, 60, 37 },
		fogDecay = { 52, 34, 16 },
		fogHaze = 1.8,
		ccBrightness = 0,
		ccContrast = 0.19,
		ccSaturation = -0.05,
		ccTint = { 255, 238, 215 },
		bloomIntensity = 0.16,
		bloomSize = 22,
		bloomThreshold = 1.5,
		dofFar = 0.18,
		dofFocus = 20,
		dofRadius = 26,
	},
	-- H. Freight / Containment: near-black with a violet-cyan signal glow. The ending.
	H = {
		ambient = { 15, 12, 22 },
		brightness = 0.68,
		exposure = -0.25,
		fogDensity = 0.19,
		fogOffset = 0.1,
		fogColor = { 38, 28, 65 },
		fogDecay = { 22, 44, 74 },
		fogHaze = 1.6,
		ccBrightness = -0.02,
		ccContrast = 0.27,
		ccSaturation = -0.28,
		ccTint = { 232, 228, 255 },
		bloomIntensity = 0.22,
		bloomSize = 26,
		bloomThreshold = 1.3,
		dofFar = 0.22,
		dofFocus = 22,
		dofRadius = 24,
	},
	-- I. Industrial reclamation: dirty amber task lights over cold steel.
	I = {
		ambient = { 28, 28, 26 },
		brightness = 0.78,
		exposure = -0.18,
		fogDensity = 0.15,
		fogOffset = 0.12,
		fogColor = { 64, 58, 47 },
		fogDecay = { 34, 30, 24 },
		fogHaze = 1.5,
		ccBrightness = -0.01,
		ccContrast = 0.2,
		ccSaturation = -0.22,
		ccTint = { 242, 232, 218 },
		bloomIntensity = 0.08,
		bloomSize = 18,
		bloomThreshold = 1.8,
		dofFar = 0.14,
		dofFocus = 22,
		dofRadius = 26,
	},
	-- J. Residential block: unpowered, low-contrast staff spaces.
	J = {
		ambient = { 26, 26, 24 },
		brightness = 0.68,
		exposure = -0.18,
		fogDensity = 0.1,
		fogOffset = 0.05,
		fogColor = { 53, 50, 45 },
		fogDecay = { 31, 29, 25 },
		fogHaze = 1.0,
		ccBrightness = -0.01,
		ccContrast = 0.18,
		ccSaturation = -0.25,
		ccTint = { 235, 230, 220 },
		bloomIntensity = 0.06,
		bloomSize = 18,
		bloomThreshold = 1.8,
		dofFar = 0.12,
		dofFocus = 18,
		dofRadius = 24,
	},
	-- K. Clinical wing: sickly green-grey, with muted whites.
	K = {
		ambient = { 28, 32, 28 },
		brightness = 0.76,
		exposure = -0.14,
		fogDensity = 0.11,
		fogOffset = 0.05,
		fogColor = { 55, 65, 54 },
		fogDecay = { 29, 38, 27 },
		fogHaze = 1.1,
		ccBrightness = -0.01,
		ccContrast = 0.19,
		ccSaturation = -0.34,
		ccTint = { 235, 246, 230 },
		bloomIntensity = 0.08,
		bloomSize = 18,
		bloomThreshold = 1.8,
		dofFar = 0.12,
		dofFocus = 20,
		dofRadius = 25,
	},
	-- L. Deep research: shielded blue-grey rooms with narrow sightlines.
	L = {
		ambient = { 22, 27, 32 },
		brightness = 0.72,
		exposure = -0.2,
		fogDensity = 0.15,
		fogOffset = 0.08,
		fogColor = { 34, 43, 50 },
		fogDecay = { 20, 29, 35 },
		fogHaze = 1.4,
		ccBrightness = -0.01,
		ccContrast = 0.21,
		ccSaturation = -0.28,
		ccTint = { 225, 238, 246 },
		bloomIntensity = 0.1,
		bloomSize = 20,
		bloomThreshold = 1.7,
		dofFar = 0.16,
		dofFocus = 22,
		dofRadius = 28,
	},
	-- M. Failure sectors: damp stone, broken circuits and weak visibility.
	M = {
		ambient = { 19, 22, 18 },
		brightness = 0.55,
		exposure = -0.25,
		fogDensity = 0.2,
		fogOffset = 0.08,
		fogColor = { 37, 41, 34 },
		fogDecay = { 20, 26, 21 },
		fogHaze = 1.6,
		ccBrightness = -0.02,
		ccContrast = 0.25,
		ccSaturation = -0.35,
		ccTint = { 226, 232, 219 },
		bloomIntensity = 0.06,
		bloomSize = 18,
		bloomThreshold = 1.9,
		dofFar = 0.2,
		dofFocus = 18,
		dofRadius = 22,
	},
	-- N. Signal core: near-black violet steel, reserved for the final descent.
	N = {
		ambient = { 14, 13, 22 },
		brightness = 0.48,
		exposure = -0.35,
		fogDensity = 0.22,
		fogOffset = 0.08,
		fogColor = { 30, 27, 47 },
		fogDecay = { 19, 25, 48 },
		fogHaze = 1.8,
		ccBrightness = -0.02,
		ccContrast = 0.3,
		ccSaturation = -0.3,
		ccTint = { 230, 224, 252 },
		bloomIntensity = 0.14,
		bloomSize = 22,
		bloomThreshold = 1.4,
		dofFar = 0.22,
		dofFocus = 20,
		dofRadius = 22,
	},
}
ZoneLightingConfig.Presets = presets

-- Temporary looks pushed by events (GDD section 8). They win over the area look while active.
local overrides: { [string]: Preset } = {
	-- Event 4: facility lighting shuts down.
	Blackout = {
		ambient = { 2, 2, 3 },
		brightness = 0.2,
		exposure = -0.8,
		fogDensity = 0.5,
		fogOffset = 0.0,
		fogColor = { 6, 6, 8 },
		fogDecay = { 2, 2, 4 },
		fogHaze = 1.0,
		ccBrightness = -0.05,
		ccContrast = 0.3,
		ccSaturation = -0.6,
		ccTint = { 220, 220, 235 },
		bloomIntensity = 0.4,
		bloomSize = 20,
		bloomThreshold = 1.6,
		dofFar = 0.3,
		dofFocus = 14,
		dofRadius = 16,
	},
	-- Radio and transmission moments: interference tint.
	SignalSurge = {
		ambient = { 14, 10, 24 },
		brightness = 1.0,
		exposure = -0.2,
		fogDensity = 0.4,
		fogOffset = 0.05,
		fogColor = { 50, 30, 90 },
		fogDecay = { 30, 60, 100 },
		fogHaze = 2.0,
		ccBrightness = 0.0,
		ccContrast = 0.35,
		ccSaturation = -0.5,
		ccTint = { 225, 215, 255 },
		bloomIntensity = 1.4,
		bloomSize = 40,
		bloomThreshold = 0.8,
		dofFar = 0.4,
		dofFocus = 16,
		dofRadius = 18,
	},
}
ZoneLightingConfig.Overrides = overrides

return ZoneLightingConfig
