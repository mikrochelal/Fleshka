--!strict
-- Decouples things that make noise (sprinting, the power puzzle, the radio) from things
-- that listen (THE COPY, THE LISTENER, etc.). Emitters do not need to know who is listening.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Signal)
local MonsterDirector = require(script.Parent.Parent.Systems.MonsterDirector)

local NoiseService = {}

-- Fired with (position: Vector3, radius: number): the noise can be heard within `radius`.
NoiseService.heard = Signal.new()

-- Recent noises kept for a short time so listeners can query them.
type NoiseEvent = { position: Vector3, radius: number, time: number }
local recentNoises: { NoiseEvent } = {}
local NOISE_LIFETIME = 2 -- seconds

function NoiseService.emit(position: Vector3, radius: number, source: string?, player: Player?)
	NoiseService.heard:Fire(position, radius)
	table.insert(recentNoises, { position = position, radius = radius, time = os.clock() })
	local strength = math.clamp(radius / 100, 0, 1)
	MonsterDirector.reportNoise(position, strength, source or "Environment", player)
end

-- Returns recent noises near `position` within `maxRange`.
function NoiseService.getRecentNoises(position: Vector3, maxRange: number): { NoiseEvent }
	local now = os.clock()
	local result: { NoiseEvent } = {}
	-- Clean up old noises
	local i = 1
	while i <= #recentNoises do
		if now - recentNoises[i].time > NOISE_LIFETIME then
			table.remove(recentNoises, i)
		else
			i += 1
		end
	end
	for _, noise in recentNoises do
		if (noise.position - position).Magnitude <= maxRange then
			table.insert(result, noise)
		end
	end
	return result
end

return NoiseService
