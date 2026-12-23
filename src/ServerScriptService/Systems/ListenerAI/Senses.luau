--!strict
-- What THE LISTENER can perceive, and where it is allowed to appear. Everything here is a
-- read-only query of the world. Driven by SOUND.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ListenerConfig = require(ReplicatedStorage.Config.ListenerConfig)
local PlayerService = require(script.Parent.Parent.Parent.Services.PlayerService)
local WorldService = require(script.Parent.Parent.Parent.Services.WorldService)
local NoiseService = require(script.Parent.Parent.Parent.Services.NoiseService)

export type Heard = {
	player: Player?,
	root: BasePart?,
	position: Vector3,
	distance: number,
	level: number,
}

local VANTAGE_TAG = "TLS_CopyVantage" -- Reuses Copy vantage points for now

-- Listener's sensor/ear height for ground detection
local SENSOR_HEIGHT = 5.8

local Senses = {}

-- Living players and their root parts.
function Senses.livingPlayers(): { { player: Player, root: BasePart } }
	local living = {}
	for _, player in Players:GetPlayers() do
		local root = if require(script.Parent.Parent.ThreatRules).protected(player)
			then nil
			else PlayerService.getAliveRoot(player)
		if root then
			table.insert(living, { player = player, root = root })
		end
	end
	return living
end

local function characters(): { Instance }
	local list: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- True when nothing solid stands between the two points. Characters never block.
function Senses.clearLine(from: Vector3, to: Vector3, alsoIgnore: Instance?): boolean
	local ignore = characters()
	if alsoIgnore then
		table.insert(ignore, alsoIgnore)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return Workspace:Raycast(from, to - from, params) == nil
end

-- The point on the floor under (or near) a position.
function Senses.ground(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters()
	local hit = Workspace:Raycast(
		position + Vector3.new(0, SENSOR_HEIGHT, 0),
		Vector3.new(0, -30, 0),
		params
	)
	return if hit then hit.Position else position
end

-- Players it can HEAR from `ear`: within hearing range (further when they make noise),
-- and with a clear-ish line (sound travels around corners but not through thick walls).
function Senses.heardPlayers(ear: Vector3, _body: Instance, scale: number): { Heard }
	local heard: { Heard } = {}
	local range = ListenerConfig.HearingDistance * scale
	for _, entry in Senses.livingPlayers() do
		local distance = (entry.root.Position - ear).Magnitude
		-- Sound bends around corners: use a relaxed raycast (thicker, shorter range)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = characters()
		local direction = (entry.root.Position - ear).Unit
		local hit = Workspace:Raycast(
			ear + Vector3.new(0, 1, 0),
			direction * math.min(distance, range * 1.5),
			params
		)
		local blocked = hit
			and hit.Instance
			and hit.Instance:IsA("BasePart")
			and hit.Instance.Transparency < 0.5
		if distance <= range and not blocked then
			table.insert(heard, {
				player = entry.player,
				root = entry.root,
				position = entry.root.Position,
				distance = distance,
				level = 1,
			})
		end
	end
	-- Also check NoiseService events
	local recentNoises = NoiseService.getRecentNoises(ear, range)
	for _, noise in recentNoises do
		table.insert(heard, {
			player = nil,
			root = nil,
			position = noise.position,
			distance = (noise.position - ear).Magnitude,
			level = noise.radius / 50,
		})
	end
	return heard
end

-- Floor positions of the map's observation markers.
function Senses.vantagePoints(): { Vector3 }
	local points: { Vector3 } = {}
	for _, marker in WorldService.getTagged(VANTAGE_TAG) do
		table.insert(points, Senses.ground(marker.Position))
	end
	return points
end

-- The observation point closest to `interest` at which it may appear: far enough from
-- every player and out of every player's sight. Nil when there is none.
function Senses.pickAppearPoint(interest: Vector3): Vector3?
	local living = Senses.livingPlayers()
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, point in Senses.vantagePoints() do
		local allowed = true
		local chest = point + Vector3.new(0, 4, 0)
		for _, entry in living do
			local head = entry.root.Position + Vector3.new(0, 1.5, 0)
			if
				(entry.root.Position - point).Magnitude < ListenerConfig.MinAppearDistance
				or Senses.clearLine(head, chest, nil)
			then
				allowed = false
				break
			end
		end
		local distance = (point - interest).Magnitude
		if allowed and distance < bestDistance then
			best = point
			bestDistance = distance
		end
	end
	return best
end

return Senses
