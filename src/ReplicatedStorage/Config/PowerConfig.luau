--!strict
-- Power restoration puzzle and facility lighting circuits.

return table.freeze({
	-- The generated station walls are one stud thick. Breaker anchors mount just inside the room.
	BreakerWallThickness = 1,
	BreakerWallClearance = 0.04,
	BreakerCenterAboveFloor = 5.2,
	BreakerHousingDepth = 0.3,
	BreakerLocatorRange = 14,
	BreakerLocatorBrightness = 1.5,

	-- Run-local display labels. Their room assignment is shuffled every session.
	BreakerNames = table.freeze({
		[1] = "BREAKER A",
		[2] = "BREAKER B",
		[3] = "BREAKER C",
		[4] = "BREAKER D",
	} :: { [number]: string }),
	-- Each run randomly chooses four of these wall stations. Keep at least four stations in
	-- the original map so older Studio maps still get the complete four-breaker puzzle.
	BreakerSites = table.freeze({
		table.freeze({
			room = "A_SecurityBooth",
			face = "North",
			along = 0.32,
			location = "Security Booth",
		}),
		table.freeze({
			room = "B_PowerRoom",
			face = "South",
			along = 0.28,
			location = "Power Room",
		}),
		table.freeze({
			room = "B_PowerRoom",
			face = "North",
			along = 0.72,
			location = "Power Room",
		}),
		table.freeze({
			room = "B_Maintenance",
			face = "West",
			along = 0.68,
			location = "Maintenance",
		}),
		table.freeze({
			room = "G_ElectricalControl",
			face = "North",
			along = 0.72,
			location = "Electrical Control",
		}),
		table.freeze({
			room = "G_GeneratorHall",
			face = "East",
			along = 0.32,
			location = "Generator Hall",
		}),
		table.freeze({
			room = "G_Ventilation",
			face = "South",
			along = 0.68,
			location = "Ventilation",
		}),
		table.freeze({
			room = "G_FuelStorage",
			face = "West",
			along = 0.32,
			location = "Fuel Storage",
		}),
	}),

	-- Light circuits (the `Circuit` attribute on TLS_Light fixtures) that are dead until
	-- power is restored. Circuit "A" (entrance) runs on its own backup and stays lit.
	UnpoweredCircuits = table.freeze({ "B", "C", "D", "E", "F", "G", "H" }),
	-- Red emergency lamps: lit while the power is out, switched off once it returns.
	EmergencyCircuit = "Emergency",

	-- Seconds the lights surge before settling when the lever is thrown.
	SurgeSeconds = 1.6,
	-- How far the start-up can be heard by THE COPY, in studs. A clean start-up is quiet
	-- enough not to draw it out (see CopyConfig.WakeNoiseRadius); a failed one is not.
	SuccessNoiseRadius = 60,
	FailureNoiseRadius = 140,
})
