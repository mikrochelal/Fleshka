--!strict

return table.freeze({
	WalkSpeed = 12,
	SprintSpeed = 20,

	StaminaMax = 100,
	-- A full bar lasts about seven seconds of sprinting.
	StaminaDrainPerSecond = 14,
	StaminaRegenPerSecond = 11,
	-- Seconds after sprinting stops before stamina starts to return.
	StaminaRegenDelay = 1.2,
	-- After running dry, sprinting is locked until stamina is back to this value.
	ExhaustedRecoverAt = 25,
	-- Horizontal studs per second below which the character counts as standing still.
	MovingSpeedThreshold = 2,

	-- Studs above the floor at which characters are placed when spawning.
	SpawnDropHeight = 4,
	SpawnRoom = "A_Elevator",
	SpawnStreamSeconds = 7,
	SpawnClearance = 0.09,
	SpawnR6Height = 3,
	SpawnRootTimeout = 15,
	ArrivalTolerance = 2,
	-- Horizontal offsets from the spawn marker, one per player slot.
	SpawnSlots = table.freeze({
		Vector3.new(1, 0, -2.45),
		Vector3.new(1, 0, 2.45),
		Vector3.new(-2.7, 0, -2.45),
		Vector3.new(-2.7, 0, 2.45),
	}),
	-- Characters are turned to face this room when they spawn.
	SpawnFacingRoom = "A_Lobby",
})
