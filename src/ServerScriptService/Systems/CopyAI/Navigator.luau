--!strict
-- Shared navigator implementation: uses PathfindingService with configurable agent
-- parameters. All monster AIs (Copy, Warden, Listener, Crawler) use this via their
-- own wrapper modules that provide agent parameters matching their physical dimensions.

local PathfindingService = game:GetService("PathfindingService")

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("Navigator")
local Config = require(ReplicatedStorage.Config.HuntConfig)
local RoomNavigation = require(script.Parent.Parent.Parent.Services.RoomNavigationService)
local nextWarning = 0

export type AgentParams = {
	AgentRadius: number,
	AgentHeight: number,
	AgentCanJump: boolean,
	WaypointSpacing: number,
}

export type Navigator = {
	-- Current position (feet)
	position: Vector3,
	-- Current facing direction (unit vector, horizontal)
	facing: Vector3,
	-- Current path
	path: Path?,
	points: { PathWaypoint },
	nextPlan: number,
	request: number,
	planning: boolean,
	-- Current waypoint index
	waypointIndex: number,
	-- True when a path computation failed
	failed: boolean,
	-- True when following a path
	hasRoute: boolean,
	-- Sensor height for ground detection
	sensorHeight: number,
	-- Agent parameters used for pathfinding
	agentParams: AgentParams,
}

-- Creates a new navigator at the given position.
local function new(position: Vector3, agentParams: AgentParams, sensorHeight: number): Navigator
	return {
		position = position,
		facing = Vector3.new(0, 0, -1),
		path = nil,
		points = {},
		nextPlan = 0,
		request = 0,
		planning = false,
		waypointIndex = 0,
		failed = false,
		hasRoute = false,
		sensorHeight = sensorHeight,
		agentParams = agentParams,
	}
end

-- Computes the ground position at or near the given point using a downward raycast.
-- Returns the hit position if found, otherwise returns the original point.
local function ground(position: Vector3, sensorHeight: number): Vector3
	local origin = position + Vector3.new(0, math.min(2, sensorHeight), 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- We don't have a model to exclude here; the ground check is for static geometry.
	params.RespectCanCollide = true
	local ignore: { Instance } = {}
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local result = Workspace:Raycast(origin, Vector3.new(0, -sensorHeight - 5, 0), params)
	if result then
		return result.Position
	end
	return position
end

-- Requests a path to the target position. Returns true if a path was found.
local function straight(nav: Navigator, goal: Vector3): boolean
	-- A small raised sill can split the navigation mesh. Cross it only with
	-- headroom, a continuous floor and a clear sweep the width of the agent.
	local delta = goal - nav.position
	local span = delta.Magnitude
	if span < 0.3 or span > Config.DirectRange or math.abs(delta.Y) > 0.6 then
		return false
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	local actors: { Instance } = {}
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.Character then
			table.insert(actors, p.Character)
		end
	end
	params.FilterDescendantsInstances = actors
	local width = nav.agentParams.AgentRadius * 2
	local height = math.min(nav.agentParams.AgentHeight, Config.CrouchHeight)
	local center = CFrame.new(nav.position + Vector3.new(0, height / 2 + 0.24, 0))
	if Workspace:Raycast(center.Position, delta, params) then
		return false
	end
	if Workspace:Blockcast(center, Vector3.new(width, height, width), delta, params) then
		return false
	end
	local steps = math.ceil(span / 1.5)
	for i = 1, steps do
		local at = nav.position + delta * (i / steps)
		local floor =
			Workspace:Raycast(at + Vector3.new(0, 0.65, 0), Vector3.new(0, -1.35, 0), params)
		if not floor or floor.Normal.Y < 0.8 then
			return false
		end
	end
	if nav.path then
		nav.path:Destroy()
		nav.path = nil
	end
	nav.points = { PathWaypoint.new(goal, Enum.PathWaypointAction.Walk) }
	nav.waypointIndex = 1
	nav.hasRoute = true
	nav.failed = false
	return true
end
local function goTo(nav: Navigator, target: Vector3, _ignoreModels: { Model }?): boolean
	if nav.planning or os.clock() < nav.nextPlan then
		return nav.hasRoute
	end
	nav.nextPlan = os.clock() + Config.Repath
	local start = nav.position
	local offset = Vector3.new(0, 2, 0)
	local plan = RoomNavigation.plan(start + offset, target + offset)
	if plan and not plan.reachable then
		nav.failed = true
		nav.hasRoute = false
		nav.nextPlan = os.clock() + Config.Retry
		return false
	end
	local goal = target
	if plan and #plan.portals > 0 then
		for _, point in plan.portals do
			if ((point - start) * Vector3.new(1, 0, 1)).Magnitude > 4 then
				goal = Vector3.new(point.X, start.Y, point.Z)
				break
			end
		end
	end
	if plan and plan.reachable and straight(nav, goal) then
		return true
	end
	nav.planning = true
	nav.request += 1
	local request = nav.request
	local parms = nav.agentParams
	local path = PathfindingService:CreatePath({
		AgentRadius = parms.AgentRadius,
		AgentHeight = math.min(parms.AgentHeight, Config.CrouchHeight),
		AgentCanJump = parms.AgentCanJump,
		WaypointSpacing = parms.WaypointSpacing,
		Costs = { Water = 10, Danger = math.huge },
	})
	local ok, err = pcall(function()
		path:ComputeAsync(start + offset, goal + offset)
		return true
	end)
	if request ~= nav.request then
		path:Destroy()
		return false
	end
	nav.planning = false
	if not ok or path.Status ~= Enum.PathStatus.Success then
		nav.failed = true
		nav.hasRoute = false
		nav.nextPlan = os.clock() + Config.Retry
		if os.clock() >= nextWarning then
			nextWarning = os.clock() + Config.WarningInterval
			log:warn(
				`Route {start} to {goal} failed: {if ok
					then tostring(path.Status)
					else tostring(err)}. Backing off.`
			)
		end
		path:Destroy()
		return false
	end
	if nav.path then
		nav.path:Destroy()
	end
	nav.path = path
	nav.points = path:GetWaypoints()
	nav.waypointIndex = 1
	nav.failed = false
	nav.hasRoute = #nav.points > 0
	return nav.hasRoute
end

-- Stops the current path.
local function stop(nav: Navigator)
	nav.request += 1
	nav.nextPlan = 0
	nav.planning = false
	if nav.path then
		nav.path:Destroy()
	end
	table.clear(nav.points)
	nav.path = nil
	nav.waypointIndex = 0
	nav.failed = false
	nav.hasRoute = false
end

-- Returns true if the navigator has arrived at the target (no path or at final waypoint).
local function hasArrived(nav: Navigator): boolean
	if not nav.hasRoute then
		return true
	end
	local waypoints = nav.points
	return nav.waypointIndex > #waypoints
end

-- Rotates the navigator to face a target position (horizontal only).
local function face(nav: Navigator, target: Vector3)
	local direction = (target - nav.position)
	if Vector3.new(direction.X, 0, direction.Z).Magnitude > 0.01 then
		nav.facing = Vector3.new(direction.X, 0, direction.Z).Unit
	end
end

-- Advances the navigator along its path by dt seconds at the given speed.
-- Returns the new position.
local function step(nav: Navigator, dt: number, speed: number): Vector3
	if not nav.hasRoute then
		return nav.position
	end

	local waypoints = nav.points
	if nav.waypointIndex > #waypoints then
		nav.hasRoute = false
		return nav.position
	end

	local targetWaypoint = waypoints[nav.waypointIndex]
	local targetPosition = targetWaypoint.Position

	-- Move toward the current waypoint
	local toTarget = targetPosition - nav.position
	local horizontalDistance = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude

	-- If close enough to waypoint, advance to next
	if horizontalDistance < Config.WaypointTolerance then
		nav.waypointIndex += 1
		if nav.waypointIndex > #waypoints then
			nav.hasRoute = false
			return nav.position
		end
		targetWaypoint = waypoints[nav.waypointIndex]
		targetPosition = targetWaypoint.Position
		toTarget = targetPosition - nav.position
		horizontalDistance = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
	end

	-- Calculate movement
	local moveDistance = speed * dt
	if moveDistance >= horizontalDistance then
		-- We'll reach or pass the waypoint this frame
		nav.position = Vector3.new(targetPosition.X, nav.position.Y, targetPosition.Z)
		nav.waypointIndex += 1
		if nav.waypointIndex > #waypoints then
			nav.hasRoute = false
		end
	else
		-- Move partway toward waypoint
		local direction = Vector3.new(toTarget.X, 0, toTarget.Z).Unit
		nav.position += direction * moveDistance
	end

	-- Update facing to movement direction
	local moveDirection = Vector3.new(toTarget.X, 0, toTarget.Z)
	if moveDirection.Magnitude > 0.01 then
		nav.facing = moveDirection.Unit
	end

	-- Ground check: raycast down from sensor height to keep on floor
	local grounded = ground(nav.position, nav.sensorHeight)
	nav.position = grounded

	return nav.position
end

local NavigatorModule = {}

NavigatorModule.new = new
NavigatorModule.ground = ground
NavigatorModule.goTo = goTo
NavigatorModule.stop = stop
NavigatorModule.hasArrived = hasArrived
NavigatorModule.face = face
NavigatorModule.step = step

return NavigatorModule
