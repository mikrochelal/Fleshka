--!strict
-- Builds a lightweight route graph from tagged room volumes and real open passages.
-- The station's 150-room layout exceeds Roblox's navmesh budget in this place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Logger = require(ReplicatedStorage.Shared.Logger)
local RoomGraph = require(ReplicatedStorage.Shared.RoomGraph)
local WorldService = require(script.Parent.WorldService)

local log = Logger.new("RoomNavigation")
local ZONE_TAG = "TLS_Zone"
local DOOR_TAG = "TLS_Door"
local PASSAGE_SAMPLE_STEP = 1.5
local PASSAGE_RAY_HALF_LENGTH = 1.25
local PASSAGE_HEIGHTS = { 1.5, 3.5, 6 }

type Boundary = {
	axis: "X" | "Z",
	position: number,
	minimum: number,
	maximum: number,
	direction: number,
	floorY: number,
}

export type RoutePlan = {
	startRoom: string,
	targetRoom: string,
	reachable: boolean,
	portals: { Vector3 },
}

local RoomNavigationService = {}

local graphEdges: { RoomGraph.Edge } = {}
local graphPortals: { [string]: Vector3 } = {}
local doorStateConnections: { RBXScriptConnection } = {}
local graphBuilt = false
local graphBuilding = false
local graphDirty = true

local rebuildGraph: () -> ()

local function roomPairKey(roomA: string, roomB: string): string
	if roomA < roomB then
		return roomA .. "|" .. roomB
	end
	return roomB .. "|" .. roomA
end

local function bounds(zone: BasePart): (number, number, number, number, number)
	local half = zone.Size / 2
	return zone.Position.X - half.X,
		zone.Position.X + half.X,
		zone.Position.Z - half.Z,
		zone.Position.Z + half.Z,
		zone.Position.Y - half.Y
end

local function sharedBoundary(zoneA: BasePart, zoneB: BasePart): Boundary?
	local ax0, ax1, az0, az1, floorA = bounds(zoneA)
	local bx0, bx1, bz0, bz1, floorB = bounds(zoneB)
	if math.abs(floorA - floorB) > 1 then
		return nil
	end

	local overlapX = math.min(ax1, bx1) - math.max(ax0, bx0)
	local overlapZ = math.min(az1, bz1) - math.max(az0, bz0)
	local floorY = math.max(floorA, floorB)

	if math.abs(ax1 - bx0) < 0.05 and overlapZ >= 4 then
		return {
			axis = "X",
			position = (ax1 + bx0) / 2,
			minimum = math.max(az0, bz0),
			maximum = math.min(az1, bz1),
			direction = 1,
			floorY = floorY,
		}
	elseif math.abs(bx1 - ax0) < 0.05 and overlapZ >= 4 then
		return {
			axis = "X",
			position = (bx1 + ax0) / 2,
			minimum = math.max(az0, bz0),
			maximum = math.min(az1, bz1),
			direction = -1,
			floorY = floorY,
		}
	elseif math.abs(az1 - bz0) < 0.05 and overlapX >= 4 then
		return {
			axis = "Z",
			position = (az1 + bz0) / 2,
			minimum = math.max(ax0, bx0),
			maximum = math.min(ax1, bx1),
			direction = 1,
			floorY = floorY,
		}
	elseif math.abs(bz1 - az0) < 0.05 and overlapX >= 4 then
		return {
			axis = "Z",
			position = (bz1 + az0) / 2,
			minimum = math.max(ax0, bx0),
			maximum = math.min(ax1, bx1),
			direction = -1,
			floorY = floorY,
		}
	end
	return nil
end

local function clearPortalRay(
	boundary: Boundary,
	along: number,
	height: number,
	params: RaycastParams
): boolean
	local origin: Vector3
	local direction: Vector3
	if boundary.axis == "X" then
		origin = Vector3.new(
			boundary.position - boundary.direction * PASSAGE_RAY_HALF_LENGTH,
			boundary.floorY + height,
			along
		)
		direction = Vector3.new(boundary.direction * PASSAGE_RAY_HALF_LENGTH * 2, 0, 0)
	else
		origin = Vector3.new(
			along,
			boundary.floorY + height,
			boundary.position - boundary.direction * PASSAGE_RAY_HALF_LENGTH
		)
		direction = Vector3.new(0, 0, boundary.direction * PASSAGE_RAY_HALF_LENGTH * 2)
	end
	return Workspace:Raycast(origin, direction, params) == nil
end

local function findArchwayPortal(boundary: Boundary, params: RaycastParams): Vector3?
	local firstSample = boundary.minimum + 1
	local lastSample = boundary.maximum - 1
	if lastSample < firstSample then
		return nil
	end

	for along = firstSample, lastSample, PASSAGE_SAMPLE_STEP do
		local clear = true
		for _, height in PASSAGE_HEIGHTS do
			if not clearPortalRay(boundary, along, height, params) then
				clear = false
				break
			end
		end
		if clear then
			if boundary.axis == "X" then
				return Vector3.new(boundary.position, boundary.floorY, along)
			end
			return Vector3.new(along, boundary.floorY, boundary.position)
		end
	end
	return nil
end

local function addDoorStateListeners(doors: { Model })
	for _, connection in doorStateConnections do
		connection:Disconnect()
	end
	table.clear(doorStateConnections)

	for _, door in doors do
		table.insert(
			doorStateConnections,
			door:GetAttributeChangedSignal("DoorOpen"):Connect(function()
				graphDirty = true
				if not graphBuilding then
					task.defer(rebuildGraph)
				end
			end)
		)
	end
end

rebuildGraph = function()
	if graphBuilding or not WorldService.isReady() then
		return
	end
	if graphBuilt and not graphDirty then
		return
	end

	graphBuilding = true
	graphDirty = false
	local zones = WorldService.getTagged(ZONE_TAG)
	local doors: { Model } = {}
	local doorByPair: { [string]: Model } = {}
	for _, instance in WorldService.getTaggedInstances(DOOR_TAG) do
		if instance:IsA("Model") then
			local roomA = instance:GetAttribute("RoomA")
			local roomB = instance:GetAttribute("RoomB")
			if type(roomA) == "string" and type(roomB) == "string" then
				table.insert(doors, instance)
				doorByPair[roomPairKey(roomA, roomB)] = instance
			end
		end
	end
	addDoorStateListeners(doors)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { WorldService.runtimeFolder() }
	params.RespectCanCollide = true

	local nextEdges: { RoomGraph.Edge } = {}
	local nextPortals: { [string]: Vector3 } = {}
	local blockedDoors = 0
	for index, zoneA in zones do
		local roomA = zoneA:GetAttribute("ZoneId")
		if type(roomA) == "string" then
			for otherIndex = index + 1, #zones do
				local zoneB = zones[otherIndex]
				local roomB = zoneB:GetAttribute("ZoneId")
				if type(roomB) == "string" then
					local boundary = sharedBoundary(zoneA, zoneB)
					if boundary then
						local id = roomPairKey(roomA, roomB)
						local door = doorByPair[id]
						local portal: Vector3? = nil
						if door then
							if door:GetAttribute("DoorOpen") == true then
								local panel = door.PrimaryPart
								portal = if panel then panel.Position else door:GetPivot().Position
							else
								blockedDoors += 1
							end
						else
							portal = findArchwayPortal(boundary, params)
						end

						if portal then
							table.insert(nextEdges, { id = id, roomA = roomA, roomB = roomB })
							nextPortals[id] = portal
						end
					end
				end
			end
		end
		if index % 12 == 0 then
			task.wait()
		end
	end

	table.sort(nextEdges, function(a, b)
		return a.id < b.id
	end)
	graphEdges = nextEdges
	graphPortals = nextPortals
	graphBuilt = true
	graphBuilding = false
	log:info(
		`Route graph ready: {#zones} rooms, {#graphEdges} open passages, {blockedDoors} closed door(s)`
	)
	if graphDirty then
		task.defer(rebuildGraph)
	end
end

local function ensureGraph()
	if not graphBuilt or graphDirty then
		if not graphBuilding then
			rebuildGraph()
		end
		while graphBuilding do
			task.wait()
		end
		if graphDirty and not graphBuilding then
			rebuildGraph()
			while graphBuilding do
				task.wait()
			end
		end
	end
end

function RoomNavigationService.plan(start: Vector3, target: Vector3): RoutePlan?
	if not WorldService.isReady() then
		return nil
	end

	local startRoom = WorldService.zoneAt(start)
	local targetRoom = WorldService.zoneAt(target)
	if not startRoom or not targetRoom then
		return nil
	end
	if startRoom == targetRoom then
		return { startRoom = startRoom, targetRoom = targetRoom, reachable = true, portals = {} }
	end

	ensureGraph()
	local steps = RoomGraph.shortestRoute(startRoom, targetRoom, graphEdges)
	if not steps then
		return { startRoom = startRoom, targetRoom = targetRoom, reachable = false, portals = {} }
	end

	local portals: { Vector3 } = {}
	for _, step in steps do
		local portal = graphPortals[step.edgeId]
		if not portal then
			return {
				startRoom = startRoom,
				targetRoom = targetRoom,
				reachable = false,
				portals = {},
			}
		end
		table.insert(portals, portal)
	end
	return { startRoom = startRoom, targetRoom = targetRoom, reachable = true, portals = portals }
end

function RoomNavigationService.Start(_self: any)
	WorldService.onReady(function()
		rebuildGraph()
	end)
end

return RoomNavigationService
