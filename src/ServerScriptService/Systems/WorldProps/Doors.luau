--!strict
-- Compatibility alias for the retired duplicate door controller. Doors are controlled
-- only by Systems/DoorSystem, which opens them automatically on story progression.
-- Keeping this module path prevents legacy requires from restoring manual door prompts.

return require(script.Parent.Parent.DoorSystem)
