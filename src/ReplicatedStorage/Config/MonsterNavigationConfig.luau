--!strict
-- Shared limits for monster path requests and collision-safe direct movement.

return table.freeze({
	-- Retry a failed destination slowly so a blocked doorway cannot flood Output or CPU.
	PathRetrySeconds = 3,
	PathFailureLogSeconds = 15,

	-- When Roblox has no navmesh route, permit a short, ray-tested route through clear space.
	DirectFallbackMaxDistance = 120,
})
