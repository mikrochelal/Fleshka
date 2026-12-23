--!strict
-- What THE WARDEN can perceive, and where it is allowed to appear. Everything here is a
-- read-only query of the world. Driven by TERRITORIAL VISION (restricted zones).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WardenConfig = require(ReplicatedStorage.Config.WardenConfig)
local PlayerService = require(script.Parent.Parent.Parent.Services.PlayerService)
local WorldService = require(script.Parent.Parent.Parent.Services.WorldService)

export type Seen = { player: Player, root: BasePart, distance: number, inRestrictedZone: boolean }

local VANTAGE_TAG = "TLS_CopyVantage"
local RESTRICTED_TAG = WardenConfig.RestrictedZoneTag

-- Warden's sensor/eye height for ground detection
local SENSOR_HEIGHT = 7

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

-- Check if a position is in a restricted zone.
function Senses.inRestrictedZone(position: Vector3): boolean
	for _, zone in WorldService.getTagged(RESTRICTED_TAG) do
		if zone:IsA("BasePart") then
			local relative = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size / 2
			if math.abs(relative.X) <= half.X and math.abs(relative.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

-- Check if a player is in a restricted zone.
function Senses.playerInRestrictedZone(player: Player): boolean
	local root = PlayerService.getAliveRoot(player)
	if root then
		return Senses.inRestrictedZone(root.Position)
	end
	return false
end

-- Players it can SEE from `eye`: within patrol vision range (further with flashlight),
-- and with a clear line to them. Priority to players in restricted zones.
function Senses.visiblePlayers(eye: Vector3, body: Instance, scale: number): { Seen }
	local seen: { Seen } = {}
	for _, entry in Senses.livingPlayers() do
		local distance = (entry.root.Position - eye).Magnitude
		local range = WardenConfig.PatrolVisionDistance * scale
		local inRestricted = Senses.playerInRestrictedZone(entry.player)
		-- In restricted zones, vision range is extended
		if inRestricted then
			range = range * 1.5
		end
		if distance <= range and Senses.clearLine(eye, entry.root.Position, body) then
			table.insert(seen, {
				player = entry.player,
				root = entry.root,
				distance = distance,
				inRestrictedZone = inRestricted,
			})
		end
	end
	-- Sort: restricted zone intruders first, then by distance
	table.sort(seen, function(a, b)
		if a.inRestrictedZone ~= b.inRestrictedZone then
			return a.inRestrictedZone
		end
		return a.distance < b.distance
	end)
	return seen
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
-- every player and out of every player's sight. Prefers restricted zones.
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
				(entry.root.Position - point).Magnitude < WardenConfig.MinAppearDistance
				or Senses.clearLine(head, chest, nil)
			then
				allowed = false
				break
			end
		end
		local distance = (point - interest).Magnitude
		-- Prefer points in restricted zones
		local inRestricted = Senses.inRestrictedZone(point)
		local score = distance + (inRestricted and -20 or 0)
		if allowed and score < bestDistance then
			best = point
			bestDistance = score
		end
	end
	return best
end

return Senses
