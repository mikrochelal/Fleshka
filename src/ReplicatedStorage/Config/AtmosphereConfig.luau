--!strict
-- Lighting the game applies while it runs. The station is underground, so daylight and sky
-- light are removed and the rooms are lit only by their own lamps and by flashlights; a
-- light haze and a restrained colour grade give the cold, low-saturation look.
--
-- Applied by the server at runtime (Systems/AtmosphereSystem): the place's saved Lighting
-- settings are not modified, and stopping the game restores them. Everything here is a
-- starting value that has not been judged on screen yet - adjust freely.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Base lighting properties (global underground defaults)
local baseProperties = table.freeze({
	Ambient = rgb(24, 27, 30),
	OutdoorAmbient = rgb(28, 31, 35),
	Brightness = 0.7,
	EnvironmentDiffuseScale = 0.15,
	EnvironmentSpecularScale = 0.1,
	ExposureCompensation = -0.1,
	GlobalShadows = true,
	ShadowSoftness = 0.25,
	PrioritizeLightingQuality = true,
	ClockTime = 0, -- Midnight for complete darkness
	GeographicLatitude = 0,
})

-- Per-area lighting profiles - each area has its own atmospheric identity
-- Applied when player enters a zone in that area
local AreaProfiles = table.freeze({
	A = { -- Entrance / Security: Warm safe lighting, backup circuit
		properties = table.freeze({
			Ambient = rgb(46, 49, 45),
			OutdoorAmbient = rgb(46, 49, 45),
			Brightness = 0.9,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = 0.05,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.18,
			Offset = 0,
			Color = rgb(32, 34, 32),
			Decay = rgb(18, 20, 18),
			Glare = 0,
			Haze = 1.0,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.12,
			Contrast = 0.1,
			Brightness = 0.02,
			TintColor = rgb(235, 238, 235),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.15,
			Size = 24,
			Threshold = 0.95,
		}),
	},

	B = { -- Corridors: Cold industrial flicker
		properties = table.freeze({
			Ambient = rgb(20, 23, 26),
			OutdoorAmbient = rgb(20, 23, 26),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = -0.05,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.24,
			Offset = 0,
			Color = rgb(24, 28, 32),
			Decay = rgb(12, 14, 16),
			Glare = 0,
			Haze = 1.3,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.2,
			Contrast = 0.12,
			Brightness = -0.02,
			TintColor = rgb(216, 226, 236),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.1,
			Size = 20,
			Threshold = 0.98,
		}),
	},

	C = { -- Laboratory / airlock: cold emergency lighting without the blown-out white flare
		properties = table.freeze({
			Ambient = rgb(24, 27, 28),
			OutdoorAmbient = rgb(24, 27, 28),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = -0.08,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.15,
			Offset = 0,
			Color = rgb(28, 32, 34),
			Decay = rgb(14, 16, 18),
			Glare = 0,
			Haze = 0.8,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.1,
			Contrast = 0.15,
			Brightness = -0.03,
			TintColor = rgb(230, 240, 244),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.06,
			Size = 18,
			Threshold = 0.98,
		}),
	},

	D = { -- CommCenter: Dim blue/green server glow
		properties = table.freeze({
			Ambient = rgb(18, 22, 26),
			OutdoorAmbient = rgb(18, 22, 26),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = -0.08,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.28,
			Offset = 0,
			Color = rgb(22, 28, 34),
			Decay = rgb(10, 14, 18),
			Glare = 0,
			Haze = 1.5,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.25,
			Contrast = 0.08,
			Brightness = -0.03,
			TintColor = rgb(200, 220, 236),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.25,
			Size = 32,
			Threshold = 0.85,
		}),
	},

	E = { -- Medical: Harsh clinical white, emergency red accents
		properties = table.freeze({
			Ambient = rgb(26, 28, 28),
			OutdoorAmbient = rgb(26, 28, 28),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = 0.05,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.12,
			Offset = 0,
			Color = rgb(30, 34, 34),
			Decay = rgb(16, 18, 18),
			Glare = 0,
			Haze = 0.6,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.15,
			Contrast = 0.18,
			Brightness = 0.01,
			TintColor = rgb(240, 244, 244),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.18,
			Size = 24,
			Threshold = 0.92,
		}),
	},

	F = { -- Archives: Dim amber, document-focused
		properties = table.freeze({
			Ambient = rgb(28, 26, 22),
			OutdoorAmbient = rgb(28, 26, 22),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = -0.05,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.3,
			Offset = 0,
			Color = rgb(34, 30, 24),
			Decay = rgb(18, 16, 12),
			Glare = 0,
			Haze = 1.8,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.1,
			Contrast = 0.05,
			Brightness = -0.02,
			TintColor = rgb(244, 236, 220),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.08,
			Size = 16,
			Threshold = 0.98,
		}),
	},

	G = { -- Power: High contrast, warning orange
		properties = table.freeze({
			Ambient = rgb(24, 22, 18),
			OutdoorAmbient = rgb(24, 22, 18),
			Brightness = 0.65,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = 0.0,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.2,
			Offset = 0,
			Color = rgb(32, 28, 22),
			Decay = rgb(18, 16, 12),
			Glare = 0.1,
			Haze = 1.0,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.05,
			Contrast = 0.2,
			Brightness = 0.0,
			TintColor = rgb(244, 220, 200),
		}),
		bloom = table.freeze({
			Enabled = true,
			Intensity = 0.3,
			Size = 36,
			Threshold = 0.8,
		}),
	},

	H = { -- Containment: Oppressive dim red, security lighting
		properties = table.freeze({
			Ambient = rgb(18, 16, 18),
			OutdoorAmbient = rgb(18, 16, 18),
			Brightness = 0.55,
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0,
			ExposureCompensation = -0.1,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.35,
			Offset = 0,
			Color = rgb(28, 20, 24),
			Decay = rgb(12, 8, 12),
			Glare = 0,
			Haze = 2.0,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.3,
			Contrast = 0.05,
			Brightness = -0.05,
			TintColor = rgb(220, 200, 210),
		}),
		bloom = table.freeze({
			Enabled = false,
		}),
	},

	Shell = { -- Exterior: Exterior ambient, skybox
		properties = table.freeze({
			Ambient = rgb(14, 16, 20),
			OutdoorAmbient = rgb(14, 16, 20),
			Brightness = 0.55,
			EnvironmentDiffuseScale = 0.1,
			EnvironmentSpecularScale = 0.1,
			ExposureCompensation = -0.2,
			ClockTime = 0,
		}),
		atmosphere = table.freeze({
			Density = 0.4,
			Offset = 0,
			Color = rgb(18, 20, 26),
			Decay = rgb(8, 10, 14),
			Glare = 0,
			Haze = 3.0,
		}),
		colorCorrection = table.freeze({
			Saturation = -0.4,
			Contrast = 0.0,
			Brightness = -0.1,
			TintColor = rgb(180, 190, 210),
		}),
		bloom = table.freeze({
			Enabled = false,
		}),
	},
})

return table.freeze({
	-- Set to false to keep whatever Lighting the place has.
	Enabled = true,

	-- Global base properties (fallback)
	Properties = baseProperties,

	-- Thin dark haze: distant ends of corridors fade instead of ending in a hard edge.
	-- Kept light so a figure at the far end of the main corridor is still visible.
	Atmosphere = table.freeze({
		Enabled = true,
		Properties = table.freeze({
			Density = 0.18,
			Offset = 0,
			Color = rgb(26, 30, 34),
			Decay = rgb(14, 16, 18),
			Glare = 0,
			Haze = 1.2,
		} :: { [string]: any }),
	}),

	-- Slight desaturation and contrast with a cold tint.
	ColorCorrection = table.freeze({
		Enabled = true,
		Properties = table.freeze({
			Saturation = -0.18,
			Contrast = 0.08,
			Brightness = 0,
			TintColor = rgb(226, 236, 240),
		} :: { [string]: any }),
	}),

	-- Effects from the default Studio template that fight a dark interior. They are
	-- switched off for the play session only.
	DisableEffects = table.freeze({ "DepthOfFieldEffect", "SunRaysEffect" }),

	-- Per-area profiles (indexed by area id: A, B, C, D, E, F, G, H, Shell)
	AreaProfiles = AreaProfiles,

	-- Transition time between area profiles (seconds)
	TransitionTime = 2.0,

	-- Environmental effect settings
	Effects = table.freeze({
		-- Dust particles in vents/corridors
		Dust = table.freeze({
			Enabled = true,
			Rate = 5, -- particles per second
			Lifetime = 8,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 0.5),
			}),
			Color = ColorSequence.new(rgb(80, 84, 90)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.8),
				NumberSequenceKeypoint.new(0.5, 0.4),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Speed = 0.5,
			SpreadAngle = Vector2.new(180, 180),
		}),

		-- Electrical sparks near generators/transformers
		Sparks = table.freeze({
			Enabled = true,
			Rate = 2,
			Lifetime = 0.5,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Color = ColorSequence.new(rgb(255, 200, 100)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Speed = 5,
			SpreadAngle = Vector2.new(90, 90),
			Acceleration = Vector3.new(0, -10, 0),
		}),

		-- Fog in deep areas (H_Containment, F_Archives)
		Fog = table.freeze({
			Enabled = true,
			Density = 0.15,
			Color = rgb(20, 18, 22),
			Start = 20,
			End = 100,
		}),

		-- Light flicker on emergency circuits
		Flicker = table.freeze({
			Enabled = true,
			MinInterval = 3,
			MaxInterval = 12,
			Duration = 0.15,
			IntensityMultiplier = 0.5,
		}),

		-- Machinery movement (fans, pumps, generators) - subtle screen shake/audio only
		Machinery = table.freeze({
			Enabled = true,
			VibrationIntensity = 0.02,
			AudioVolume = 0.15,
		}),

		-- Steam/pipe effects in G_PipeTunnel
		Steam = table.freeze({
			Enabled = true,
			Rate = 10,
			Lifetime = 3,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 4),
			}),
			Color = ColorSequence.new(rgb(180, 185, 190)),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Speed = 2,
			SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, 5, 0),
		}),
	}),
})
