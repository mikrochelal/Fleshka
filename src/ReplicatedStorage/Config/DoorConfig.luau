--!strict
-- Working doors (Systems/DoorSystem). The doors themselves are built by the map generator
-- (tag `TLS_Door`, attributes `DoorId`, `RequiresPower`, `Locked`).

return table.freeze({
	-- Seconds the panel takes to slide up (open) or down (close).
	OpenSeconds = 0.55,
	CloseSeconds = 0.45,
	-- A door that needs power but has none is forced open by hand: slow and loud.
	ManualOpenSeconds = 3.2,
	-- Fraction of ManualOpenSeconds after which a forced door can be walked through.
	ManualPassableAt = 0.7,

	-- How far each action can be heard by THE COPY, in studs. A forced door (60) is audible
	-- to a creature that is already awake but stays below CopyConfig.WakeNoiseRadius (80),
	-- so forcing the very first bulkhead cannot wake it by itself.
	OpenNoiseRadius = 8,
	CloseNoiseRadius = 14,
	ManualNoiseRadius = 60,

	-- Extra studs around the doorway in which a player blocks the door from closing.
	ClearancePadding = 1.5,

	-- Panel colours: the generator paints locked doors red; they are repainted when unlocked.
	LockedColor = Color3.fromRGB(140, 44, 44),
	UnlockedColor = Color3.fromRGB(96, 102, 108),

	-- Doors (by `DoorId`) that unlock when an objective is completed. Temporary: it keeps the
	-- mission passable until the security-code puzzle exists and unlocks them itself.
	UnlockedByObjective = table.freeze({
		TraceSignal = table.freeze({ "Door_D_Antechamber_D_CommCenter" }),
	} :: { [string]: { string } }),
})
