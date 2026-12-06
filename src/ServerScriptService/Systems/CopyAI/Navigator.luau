--!strict
-- Shared navigator implementation: uses PathfindingService with configurable agent
-- parameters. All monster AIs (Copy, Warden, Listener, Crawler) use this via their
-- own wrapper modules that provide agent parameters matching their physical dimensions.

local PathfindingService = game:GetService("PathfindingService")
local _RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)

local log = Logger.new("Navigator")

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
	local origin = position + Vector3.new(0, sensorHeight, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- We don't have a model to exclude here; the ground check is for static geometry.
	local result = Workspace:Raycast(origin, Vector3.new(0, -sensorHeight - 5, 0), params)
	if result then
		return result.Position
	end
	return position
end

-- Requests a path to the target position. Returns true if a path was found.
local function goTo(nav: Navigator, target: Vector3, ignoreModels: { Model }?): boolean
	local start = nav.position
	local agentParams = nav.agentParams

	local path = PathfindingService:CreatePath({
		AgentRadius = agentParams.AgentRadius,
		AgentHeight = agentParams.AgentHeight,
		AgentCanJump = agentParams.AgentCanJump,
		WaypointSpacing = agentParams.WaypointSpacing,
		Costs = {
			Water = 10,
			Danger = math.huge,
		},
	})

	-- Build ignore list for pathfinding
	local ignoreList = { Workspace.TLS_Runtime }
	if ignoreModels then
		for _, model in ignoreModels do
			table.insert(ignoreList, model)
		end
	end

	local success, errorMessage = pcall(function()
		path:ComputeAsync(start, target, ignoreList)
	end)

	if not success or path.Status ~= Enum.PathStatus.Success then
		nav.failed = true
		nav.path = nil
		nav.waypointIndex = 0
		nav.hasRoute = false
		if errorMessage then
			log:warn(`Pathfinding failed: {errorMessage}`)
		else
			log:warn(`Pathfinding status: {path.Status}`)
		end
		return false
	end

	nav.path = path
	nav.waypointIndex = 1
	nav.failed = false
	nav.hasRoute = true
	return true
end

-- Stops the current path.
local function stop(nav: Navigator)
	nav.path = nil
	nav.waypointIndex = 0
	nav.failed = false
	nav.hasRoute = false
end

-- Returns true if the navigator has arrived at the target (no path or at final waypoint).
local function hasArrived(nav: Navigator): boolean
	if not nav.path or not nav.hasRoute then
		return true
	end
	local waypoints = nav.path:GetWaypoints()
	return nav.waypointIndex >= #waypoints
end

-- Rotates the navigator to face a target position (horizontal only).
local function face(nav: Navigator, target: Vector3)
	local direction = (target - nav.position)
	if direction.Magnitude > 0.01 then
		nav.facing = Vector3.new(direction.X, 0, direction.Z).Unit
	end
end

-- Advances the navigator along its path by dt seconds at the given speed.
-- Returns the new position.
local function step(nav: Navigator, dt: number, speed: number): Vector3
	if not nav.path or not nav.hasRoute then
		return nav.position
	end

	local waypoints = nav.path:GetWaypoints()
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
	if horizontalDistance < 1.5 then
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
