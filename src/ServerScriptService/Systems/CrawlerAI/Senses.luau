--!strict
-- What THE CRAWLER can perceive, and where it is allowed to appear. Everything here is a
-- read-only query of the world. Driven by VENT SENSE (proximity through walls).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CrawlerConfig = require(ReplicatedStorage.Config.CrawlerConfig)
local PlayerService = require(script.Parent.Parent.Parent.Services.PlayerService)
local WorldService = require(script.Parent.Parent.Parent.Services.WorldService)

export type Sensed = { player: Player, root: BasePart, distance: number, throughWall: boolean }

local VANTAGE_TAG = "TLS_CopyVantage" -- Reuses Copy vantage points for now

-- Crawler's sensor height for ground detection (very low)
local SENSOR_HEIGHT = 1.8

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

-- Players it can SENSE through walls/vents: within vent sense range.
-- Uses a thick raycast that ignores thin walls (part thickness < 2 studs).
function Senses.sensedPlayers(sensor: Vector3, _body: Instance, scale: number): { Sensed }
	local sensed: { Sensed } = {}
	for _, entry in Senses.livingPlayers() do
		local distance = (entry.root.Position - sensor).Magnitude
		local range = CrawlerConfig.VentSenseDistance * scale
		if distance <= range then
			-- Check if line of sight is blocked by a THICK wall
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = characters()
			local direction = (entry.root.Position - sensor).Unit
			local hit =
				Workspace:Raycast(sensor + Vector3.new(0, 1, 0), direction * distance, params)
			local throughWall: boolean = false
			if hit and hit.Instance and hit.Instance:IsA("BasePart") then
				local part = hit.Instance :: BasePart
				-- If the part is thick (>2 studs in the hit direction), it blocks vent sense
				local thickness = math.max(part.Size.X, part.Size.Y, part.Size.Z)
				throughWall = thickness > 2
			end
			if not throughWall or distance <= range * 0.7 then
				table.insert(
					sensed,
					{
						player = entry.player,
						root = entry.root,
						distance = distance,
						throughWall = throughWall,
					} :: Sensed
				)
			end
		end
	end
	return sensed
end

-- Floor positions of the map's observation markers.
function Senses.vantagePoints(): { Vector3 }
	local points: { Vector3 } = {}
	for _, marker in WorldService.getTagged(VANTAGE_TAG) do
		table.insert(points, Senses.ground(marker.Position))
	end
	return points
end

-- Uses the same distance and line-of-sight rules for authored points and director vents.
function Senses.isFairAppearanceAt(point: Vector3): boolean
	for _, entry in Senses.livingPlayers() do
		local head = entry.root.Position + Vector3.new(0, 1.5, 0)
		local body = point + Vector3.new(0, 2, 0)
		if
			(entry.root.Position - point).Magnitude < CrawlerConfig.MinAppearDistance
			or Senses.clearLine(head, body, nil)
		then
			return false
		end
	end
	return true
end

-- The observation point closest to `interest` at which it may appear: far enough from
-- every player and out of every player's sight. Nil when there is none.
function Senses.pickAppearPoint(interest: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, point in Senses.vantagePoints() do
		local distance = (point - interest).Magnitude
		if Senses.isFairAppearanceAt(point) and distance < bestDistance then
			best = point
			bestDistance = distance
		end
	end
	return best
end

return Senses
