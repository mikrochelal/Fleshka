--!strict
-- Finds short fallback routes when Roblox's generated navmesh has no valid path.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NavigationConfig = require(ReplicatedStorage.Config.MonsterNavigationConfig)

type AgentParams = { AgentHeight: number }

local DirectRoute = {}

local function segmentIsClear(
	from: Vector3,
	to: Vector3,
	params: RaycastParams,
	height: number
): boolean
	if math.abs(from.Y - to.Y) > 2.5 then
		return false
	end
	local origin = from + Vector3.new(0, height, 0)
	local destination = to + Vector3.new(0, height, 0)
	local direction = destination - origin
	return direction.Magnitude < 0.1 or Workspace:Raycast(origin, direction, params) == nil
end

-- Tries a straight route, then both axis-aligned corner routes. Closed walls and story doors
-- remain solid because every route segment must pass a live raycast.
function DirectRoute.find(
	start: Vector3,
	target: Vector3,
	ignoreModels: { Model }?,
	agentParams: AgentParams
): { Vector3 }?
	if (target - start).Magnitude > NavigationConfig.DirectFallbackMaxDistance then
		return nil
	end
	local excluded: { Instance } = {}
	if ignoreModels then
		for _, model in ignoreModels do
			table.insert(excluded, model)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluded
	params.RespectCanCollide = true
	local height = math.min(math.max(agentParams.AgentHeight * 0.35, 1.25), 3)
	local candidates: { { Vector3 } } = {
		{ target },
		{ Vector3.new(target.X, start.Y, start.Z), target },
		{ Vector3.new(start.X, start.Y, target.Z), target },
	}
	for _, route in candidates do
		local previous = start
		local clear = true
		for _, waypoint in route do
			if
				(waypoint - previous).Magnitude > 0.1
				and not segmentIsClear(previous, waypoint, params, height)
			then
				clear = false
				break
			end
			previous = waypoint
		end
		if clear then
			return route
		end
	end
	return nil
end

return DirectRoute
