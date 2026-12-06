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

	-- Milestone A: Stronger beam, useful distance, peripheral lighting
	Range = 80,
	Angle = 70,
	Brightness = 5,
	Color = Color3.fromRGB(226, 232, 236),
	-- Soft glow around the player holding the light (peripheral fill).
	FillRange = 15,
	FillBrightness = 0.6,
})
