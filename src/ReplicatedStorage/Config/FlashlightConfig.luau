--!strict

return table.freeze({
	BatteryMax = 100,
	-- A full battery lasts about five minutes of light.
	DrainPerSecond = 100 / 300,
	-- While the light is off the battery slowly recovers, but only up to RechargeCap, so a
	-- player can never be left permanently in the dark.
	RechargePerSecond = 0.5,
	RechargeCap = 25,
	-- Below this charge the beam flickers.
	LowBattery = 15,
	-- Battery charge restored when picking up a battery pack.
	BatteryPickupAmount = 30,

	-- Eight times the previous beam output; the weak near fill remains restrained.
	Range = 70,
	Angle = 45,
	Brightness = 64,
	-- Restrained, forward-only fill softens the first few studs of the beam.
	NearFillRange = 10,
	NearFillAngle = 78,
	NearFillBrightness = 0.35,
	-- A very small status LED lives on the existing casing detail part.
	StatusLedRange = 3,
	StatusLedBrightness = 0.12,
	-- Procedural hand-grip motion; no external animation asset or geometry change.
	DrawDuration = 0.22,
	StowDuration = 0.18,
	GripDrop = 0.12,
	GripTiltDegrees = 18,
	Color = Color3.fromRGB(226, 232, 236),
})
