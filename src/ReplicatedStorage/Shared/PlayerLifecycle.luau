--!strict
-- Pure lifecycle deduplication for PlayerService. Keeping this separate from Roblox APIs
-- lets join/respawn race conditions be regression-tested with the standalone Luau CLI.

local PlayerLifecycle = {}

-- Keep the director's A-D formation, reusing vacated slots after a disconnect.
function PlayerLifecycle.pickSlot(
	mark: unknown,
	occupied: { [number]: boolean },
	count: number
): number?
	local preferred = if type(mark) == "string"
		then table.find({ "A", "B", "C", "D" }, mark)
		else nil
	if preferred and preferred <= count and not occupied[preferred] then
		return preferred
	end
	for index = 1, count do
		if not occupied[index] then
			return index
		end
	end
	return nil
end

export type Registry = {
	activePlayers: { [Player]: boolean },
	characters: { [Player]: Model },
}

function PlayerLifecycle.new(): Registry
	local registry: Registry = { activePlayers = {}, characters = {} }
	setmetatable(registry.activePlayers, { __mode = "k" })
	setmetatable(registry.characters, { __mode = "k" })
	return registry
end

-- Returns true only for the first activation of this Player instance.
function PlayerLifecycle.activate(registry: Registry, player: Player): boolean
	if registry.activePlayers[player] then
		return false
	end
	registry.activePlayers[player] = true
	return true
end

-- Claims each character once, and only while its Player instance is active.
function PlayerLifecycle.claimCharacter(
	registry: Registry,
	player: Player,
	character: Model
): boolean
	if not registry.activePlayers[player] or registry.characters[player] == character then
		return false
	end
	registry.characters[player] = character
	return true
end

function PlayerLifecycle.isActive(registry: Registry, player: Player): boolean
	return registry.activePlayers[player] == true
end

function PlayerLifecycle.isCurrentCharacter(
	registry: Registry,
	player: Player,
	character: Model
): boolean
	return PlayerLifecycle.isActive(registry, player) and registry.characters[player] == character
end

-- Invalidates both player and in-flight character initialization.
function PlayerLifecycle.deactivate(registry: Registry, player: Player): boolean
	if not registry.activePlayers[player] then
		return false
	end
	registry.activePlayers[player] = nil
	registry.characters[player] = nil
	return true
end

return PlayerLifecycle
